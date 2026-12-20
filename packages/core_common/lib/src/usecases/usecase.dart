/// Domain use case contract. Presentation depends on this, never on data.
abstract class UseCase<T, Params> {
  Future<T> call(Params params);
}

final class NoParams {
  const NoParams();
}
