class ShuttleRoute {
  const ShuttleRoute({
    required this.id,
    required this.origin,
    required this.destination,
    required this.durationMinutes,
    required this.fareRupees,
  });

  final String id;
  final String origin;
  final String destination;
  final int durationMinutes;
  final int fareRupees;

  String get name => '$origin - $destination';
}
