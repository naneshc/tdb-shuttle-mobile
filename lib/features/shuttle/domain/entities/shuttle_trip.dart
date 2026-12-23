class ShuttleTrip {
  const ShuttleTrip({
    required this.id,
    required this.routeId,
    required this.departureAt,
    required this.seatCapacity,
    required this.availableSeats,
    required this.fareRupees,
  });

  final String id;
  final String routeId;
  final DateTime departureAt;
  final int seatCapacity;
  final int availableSeats;
  final int fareRupees;

  bool get isFull => availableSeats == 0;

  bool isDepartedAt(DateTime time) => !departureAt.isAfter(time);

  ShuttleTrip withAvailableSeats(int seats) => ShuttleTrip(
    id: id,
    routeId: routeId,
    departureAt: departureAt,
    seatCapacity: seatCapacity,
    availableSeats: seats,
    fareRupees: fareRupees,
  );
}
