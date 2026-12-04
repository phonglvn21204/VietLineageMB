class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => message;
}


class EventVersionConflict extends AppFailure {
  const EventVersionConflict(super.message);
}
