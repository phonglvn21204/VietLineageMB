class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

String displayError(Object error) => error is AppFailure
  ? error.message : 'Không thể xử lý dữ liệu. Vui lòng thử lại.';
