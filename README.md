# TYRIOS Field Sales Lite

Offline-first CRM monorepo for the repalogic Flutter assignment.

## Workspace

Melos 8 + Dart pub workspaces. The app lives in `app/`. Shared and feature code lives in `packages/`.

```text
app/                      composition root
packages/core_common      shared contracts and primitives
packages/core_network     Dio client and interceptors
packages/core_storage     Hive, sync queue storage, secure tokens
packages/core_sync        generic local-first sync engine
packages/feature_auth     login and session
packages/feature_leads    leads, offline queue, role enforcement
```

Feature packages must not depend on each other. `core_network` must not depend on `core_storage`; token access goes through a contract in `core_common`.

## Feature folder structure

Each feature package follows Clean Architecture:

```text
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
    ├── presentation/
    ├── domain/
    └── data/
```

Dependency rule: presentation → domain ← data. Domain has no Flutter, Dio, or Hive imports. Widgets never call repositories or use cases directly.

## Dependency graph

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

## Setup

```bash
dart pub get
dart run melos bootstrap
```

If `melos` is not on your `PATH`, prefix commands with `dart run`.

Run a flavor from `app/`:

```bash
cd app
flutter run --flavor dev
flutter run --flavor prod
```

`dev` is the default flavor. VS Code launch configs for both flavors live in `.vscode/launch.json`.

## Melos scripts

```bash
dart run melos bootstrap
dart run melos analyze
dart run melos format
dart run melos test
```

Melos 8 stores scripts in the root `pubspec.yaml`. `melos.yaml` mirrors that config for the assignment checklist.
