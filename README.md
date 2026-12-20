# TYRIOS Field Sales Lite

Offline-first field-sales CRM for Android and iOS. Sales reps and managers can sign in, browse leads, and create or edit records with no network. Changes land in Hive immediately, queue in a durable outbox, and sync when the device is online.

This repository is the repalogic Flutter assignment submission.

## Architecture

The app is a Melos 8 + Dart workspace monorepo with Clean Architecture and a feature-first layout.

- `app/` is the composition root. It owns flavors, GetIt wiring, `MaterialApp`, auth gating, and sync lifecycle.
- Feature packages own UI, use cases, and feature repositories.
- Core packages own HTTP, storage, and the generic sync engine.
- Feature packages depend only on core packages. `feature_auth` and `feature_leads` do not import each other.
- `core_network` does not depend on `core_storage`. Token reads go through `TokenStore` in `core_common`.
- Presentation talks to use cases through Bloc. Widgets do not call repositories.
- Domain code has no Flutter, Dio, or Hive imports.

Dependency rule: presentation → domain ← data.

```text
UI (Bloc)
  → Use case
    → Repository
      → Hive (source of truth for reads)
      → Outbox (pending writes)
        → SyncService
          → Dio / mock API
```

GetIt lifetimes:

- Singleton: `AppConfig`, `HiveStorage`
- Lazy singleton: Dio, mock API, secure storage, token store, repositories, `SyncService`, `SyncCoordinator`
- Factory: use cases and Blocs
- Factory param: `LeadFormBloc`, `LeadDetailBloc`

## Packages

| Package | Role |
| --- | --- |
| `app` | Composition root, flavors, authenticated shell |
| `core_common` | `AppConfig`, `Result`, JWT payload, `TokenStore`, session-expiry contract |
| `core_network` | Dio client, interceptors, failure mapping, in-app mock API |
| `core_storage` | Hive boxes, typed adapters, lead cache, sync queue, secure tokens |
| `core_sync` | Generic outbox engine, queue flattening, LastWriteWin, connectivity, retry |
| `feature_auth` | Login, session restore, logout |
| `feature_leads` | Lead list, search, CRUD, role checks, lead sync adapter |

```text
tyrios_lite
├── feature_auth
│   ├── core_network ──► core_common
│   ├── core_storage ──► core_common
│   └── core_common
├── feature_leads
│   ├── core_network ──► core_common
│   ├── core_storage ──► core_common
│   ├── core_sync ──► core_storage
│   └── core_common
├── core_network ──► core_common
├── core_storage ──► core_common
├── core_sync ──► core_storage
└── core_common
```

## Folder Structure

```text
app/
├── lib/
│   ├── main.dart
│   ├── authenticated_shell.dart
│   └── di/injection.dart
├── android/                 product flavors: dev, prod
└── ios/                     schemes: dev, prod

packages/feature_<name>/
├── lib/
│   ├── feature_<name>.dart
│   └── src/
│       ├── presentation/
│       │   ├── bloc/
│       │   ├── pages/
│       │   └── widgets/
│       ├── domain/
│       │   ├── entities/
│       │   ├── repositories/
│       │   └── usecases/
│       └── data/
│           ├── datasources/
│           ├── models/
│           └── repositories/
└── test/

packages/core_sync/lib/src/
├── adapters/                SyncEntityAdapter
├── connectivity/
├── engine/                  SyncService, flattener, LastWriteWin, retry
└── outbox/

packages/core_storage/lib/src/
├── hive/                    boxes and type adapters
├── models/                  LeadRecord, SyncEntry, SyncRecord
├── repositories/
└── secure/
```

Hive boxes: `leads`, `sync_queue`, `sync_meta`. Tokens live in `flutter_secure_storage`.

## Offline Sync Flow

Reads always come from Hive. The list, search, and pagination never wait on the network.

Write path:

1. The use case validates input and reads the signed-in actor from the stored JWT. An expired access token still counts as signed in for this local write.
2. The repository writes the lead to Hive. The UI updates from the Hive watch stream.
3. The outbox stores a `SyncEntry` with a client UUID, operation, payload, and timestamp.
4. `SyncService.sync()` runs in the background. If the access token has expired, Dio refreshes it during upload.

Sync path:

1. Skip the run when the device is offline.
2. Flatten the outbox so one entity uploads once.
3. Upload create, update, or delete through the registered adapter.
4. On success, remove the queue row. On failure, increment `retryCount` and keep the row.
5. Pull server state and merge it into Hive through `updateItemSync`. Pulls never enqueue.
6. Persist `lastSyncedAt` in `sync_meta`.
7. If upload or pull failed, retry with exponential backoff: 400 ms, doubling, capped at 30 s.

Queue flattening:

- create + updates → one create with the latest payload
- updates → one update with the latest payload
- updates + delete → one delete
- create + delete → drop the group, because the server never saw the record
- create + delete + later create → keep the later create

Automatic sync runs only while a session is authenticated:

- after login or session restore
- after a local mutation
- when connectivity returns
- when the app resumes
- every 5 minutes while the process is alive

`SyncCoordinator` owns those triggers. `ConnectivityCubit` drives a global Offline banner. Pull-to-refresh on the lead list calls the same `SyncService`.

The mock API lives in process, so background work uses an in-app timer rather than WorkManager or BGTaskScheduler. A killed app syncs on the next launch after session restore.

## Token Refresh Flow

Access and refresh tokens are stored in `flutter_secure_storage`.

Login:

1. `POST /auth/token` returns both tokens.
2. The repository stores them and `AuthBloc` emits an authenticated session.
3. `SyncCoordinator` starts sync.

Authenticated requests:

1. `AuthInterceptor` attaches `Authorization: Bearer <accessToken>`.
2. Login and refresh paths skip the bearer header.
3. Dio interceptor order is Auth → Retry → Error mapping → Logging → Mock API.

On HTTP 401:

1. The first failed request starts one `POST /auth/refresh`.
2. Concurrent 401s wait on that same refresh.
3. A successful refresh rotates both tokens and retries the original request once.
4. A failed refresh clears tokens and notifies `SessionExpiryNotifier`.
5. `AuthBloc` logs out, clears Hive, and returns to login.

Session restore:

1. If both tokens exist and the access token is unexpired, restore the session locally.
2. If the access token is expired, refresh once.
3. An auth failure during restore clears the session and shows login.

Mock token lifetimes:

- Access tokens expire after 60 seconds.
- Refresh tokens expire after 3 minutes. The mock API stores each refresh token with an `expiresAt` timestamp and rejects it after that time.
- A successful refresh rotates both tokens and starts a new 3-minute refresh window.
- Access-token expiry does not sign the user out. The next protected request returns 401, Dio refreshes, and the original call is retried.
- Refresh-token expiry does sign the user out. The next protected request fails refresh, tokens and Hive are cleared, and `AuthGate` shows login.

To observe refresh, sign in, wait a little over 60 seconds, then pull to refresh or save a lead. Stay in the same app process. To observe auto logout, wait a little over 3 minutes without syncing, then pull to refresh. A successful refresh in that window resets the 3-minute clock.

## Conflict Resolution

Two layers handle conflicts.

**Pull merge (LastWriteWin).** `ConflictResolver` compares `updatedAt`. The newer timestamp wins. Equal timestamps keep the local copy. If a local write is still pending and the server copy is newer, the engine writes the server row and drops the pending outbox entries for that entity. If the local pending write is newer, Hive stays unchanged and the outbox remains.

**Upload version conflict.** The mock API returns HTTP 409 with the server lead when `version` is stale. `LeadSyncAdapter` then:

- accepts the server lead when the server `updatedAt` is newer
- retries the PATCH with the server `version` when the local `updatedAt` is newer or equal

Role checks are separate from conflict policy. Only a manager can change a lead to Won or Lost. The repository reads the role from the stored JWT. Hiding those statuses in the form is presentation only. A sales rep can still edit other fields on a lead that is already Won or Lost, but the status field is disabled in that case. Sync pulls write through the local data source so a server-side Won/Lost value can land on a rep device.

## How to Run

Requirements: Flutter 3.41+ and Dart 3.11+.

```bash
dart pub get
dart run melos bootstrap
```

If `melos` is not on `PATH`, keep the `dart run` prefix.

From `app/`:

```bash
cd app
flutter run --flavor dev
flutter run --flavor prod
```

`dev` is the default flavor. VS Code launch configs for both flavors live in `.vscode/launch.json`.

| Flavor | App name | Login title | Android applicationId | iOS bundle id | API URL |
| --- | --- | --- | --- | --- | --- |
| `dev` | TYRIOS Lite Dev | TYRIOS Dev Portal | `com.tyrios.tyrios_lite.dev` | `com.tyrios.tyriosLite.dev` | `https://dev-api.tyrios.lite` |
| `prod` | TYRIOS Field Sales Lite | TYRIOS Field Sales | `com.tyrios.tyrios_lite` | `com.tyrios.tyriosLite` | `https://api.tyrios.lite` |

The launcher name is `appName`. The login page uses `loginTitle`, which is different for each flavor.

Save, edit, delete, and sync write structured logs under `tyrios.leads` and `tyrios.sync`. Auth events use `tyrios.auth`. Dio traffic stays under `tyrios.dio` in the dev flavor, including status codes. Filter those names in DevTools or `adb logcat`.

A successful access-token refresh looks like:

```text
[tyrios.auth] 401 GET .../leads, refreshing access token
[tyrios.dio] --> POST .../auth/refresh
[tyrios.auth] refresh succeeded, tokens rotated
[tyrios.auth] retrying GET .../leads after refresh
[tyrios.dio] <-- 200 GET .../leads
```

An expired refresh token looks like:

```text
[tyrios.auth] 401 GET .../leads, refreshing access token
[tyrios.dio] --> POST .../auth/refresh
[tyrios.auth] session expired, clearing tokens
[tyrios.auth] session expired, signing out
[tyrios.auth] logout succeeded, showing login
```

Logs never include tokens or passwords.

Both flavors currently use the in-app mock API, so the assignment app stays runnable without a hosted backend.

The dev flavor prefills the login form with `rep1@tyrios.test` / `Pass@123`. Prod leaves both fields empty.

Demo accounts, password `Pass@123`:

- `rep1@tyrios.test` — sales rep
- `rep2@tyrios.test` — sales rep
- `manager@tyrios.test` — manager

The mock API seeds 30 leads, paginates at 20, injects a 10% transient 500 rate, expires access tokens after 60 seconds, expires refresh tokens after 3 minutes, and enforces manager-only Won/Lost on the server as well as in the repository.

To exercise offline mode, sign in, disable the network, create or edit a lead, then restore the network. The banner clears and the outbox uploads.

## How to Test

```bash
dart run melos analyze
dart run melos format
dart run melos test
```

`melos analyze` runs `dart analyze --fatal-infos`. `melos format` runs `dart format --set-exit-if-changed .`. Flutter tests run with concurrency 1.

Coverage includes:

- auth repository, login use case, AuthBloc, login page, auth gate
- Dio client, auth interceptor, retry interceptor, error mapping, mock API, access-token and refresh-token expiry
- Hive lead cache, sync queue, sync metadata, and SyncEntry persistence
- generic `SyncService`, queue flattening, LastWriteWin, retry policy, coordinator
- lead list Bloc and page, create/update/delete use cases, repository RBAC
- lead sync adapter 409 handling

GitHub Actions runs the same analyze, format, and test commands on pushes to `main` and `dev` and on pull requests. The workflow caches the Flutter SDK and `~/.pub-cache`.

## Tradeoffs

- **Hive over Drift.** Hive keeps the local cache and outbox simple for this assignment. Query power is weaker than SQLite, so list filtering and pagination happen in memory after reading the box.
- **`hive_ce` instead of `hive`.** The original Hive package does not support Dart 3.
- **In-app mock API.** The assignment can be reviewed without a server. Random 500s, 60-second access tokens, and 3-minute refresh tokens exercise retry, refresh, and auto logout. Process death also resets mock server state.
- **LastWriteWin on `updatedAt`.** The rule is small and explainable. Concurrent edits on two devices can lose a field-level change.
- **Client UUIDs.** Offline creates keep a stable id through upload. The server must accept client ids.
- **Local pagination.** The list pages Hive after a full pull. That keeps offline search consistent. A large production dataset would need server paging plus a local window.
- **In-process background timer.** Sync continues while the app is alive. OS background execution is left for a real backend.
- **Mock API on both flavors.** Flavor wiring is real: name, ids, and base URL change. Network still short-circuits to the mock so reviewers can run `prod` immediately.
- **Optimistic local writes.** The UI is instant. A later 403 or 409 is resolved during sync rather than by rolling the form back in place.

## AI Usage

AI assistance was used as a pair programmer while implementing this assignment. The engineer set the architecture constraints, reviewed each major step, and accepted or rejected the generated code. AI helped scaffold the Melos workspace, draft interceptors, write repetitive tests, and produce this README. Behavior that matters for the interview — local-first writes, outbox flattening, LastWriteWin, JWT refresh queueing, and repository-level Won/Lost checks — was specified, inspected, and covered by tests in this repo.

No production secrets were committed. Demo credentials are mock-only.

## Submission Notes

Implemented assignment scope:

- F1: login, secure token storage, session restore, logout
- F2: paginated, searchable lead list with loading, empty, error, and offline cache
- F3: offline create, edit, and delete with immediate UI and later sync
- F4: sales rep vs manager; only managers can mark Won or Lost, enforced in the repository and mock API

Also included: JWT refresh with a single-flight queue, mock refresh-token expiry with auto logout, connectivity banner, retry with backoff, flavors, GitHub Actions, and the extra sync/storage tests.

Git:

- `main` is the initialization branch
- `dev` contains the assignment work
- commits follow Conventional Commits

Reviewer path: install Flutter 3.41+, run `dart pub get`, then `flutter run --flavor dev` from `app/`, and sign in with `manager@tyrios.test` / `Pass@123` to see Won/Lost actions.
