import 'app_exceptions.dart';

/// A type-safe wrapper for operations that can succeed or fail.
///
/// Usage:
/// ```dart
/// Result<User> result = await authService.login(email, password);
/// result.when(
///   success: (user) => navigateToHome(user),
///   failure: (error) => showError(error.message),
/// );
/// ```
sealed class Result<T> {
  const Result();

  /// Create a successful result with [data].
  factory Result.success(T data) = Success<T>;

  /// Create a failed result with an [AppException].
  factory Result.failure(AppException error) = Failure<T>;

  /// Whether this result represents a successful operation.
  bool get isSuccess => this is Success<T>;

  /// Whether this result represents a failed operation.
  bool get isFailure => this is Failure<T>;

  /// Get the data if success, otherwise null.
  T? get dataOrNull => switch (this) {
        Success<T>(data: final d) => d,
        Failure<T>() => null,
      };

  /// Get the error if failure, otherwise null.
  AppException? get errorOrNull => switch (this) {
        Success<T>() => null,
        Failure<T>(error: final e) => e,
      };

  /// Pattern-match on the result.
  R when<R>({
    required R Function(T data) success,
    required R Function(AppException error) failure,
  }) =>
      switch (this) {
        Success<T>(data: final d) => success(d),
        Failure<T>(error: final e) => failure(e),
      };

  /// Transform the success value.
  Result<R> map<R>(R Function(T data) transform) => switch (this) {
        Success<T>(data: final d) => Result.success(transform(d)),
        Failure<T>(error: final e) => Result.failure(e),
      };

  /// Chain another Result-returning operation.
  Future<Result<R>> flatMap<R>(
    Future<Result<R>> Function(T data) transform,
  ) async =>
      switch (this) {
        Success<T>(data: final d) => await transform(d),
        Failure<T>(error: final e) => Result.failure(e),
      };
}

/// Represents a successful operation with [data].
class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);

  @override
  String toString() => 'Success($data)';
}

/// Represents a failed operation with an [error].
class Failure<T> extends Result<T> {
  final AppException error;
  const Failure(this.error);

  @override
  String toString() => 'Failure(${error.message})';
}
