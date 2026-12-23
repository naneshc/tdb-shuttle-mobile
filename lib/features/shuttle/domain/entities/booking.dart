enum BookingStatus { active, cancelled }

class BookingRequest {
  const BookingRequest({
    required this.tripId,
    required this.passengerName,
    required this.phone,
    required this.seats,
    required this.idempotencyKey,
  });

  final String tripId;
  final String passengerName;
  final String phone;
  final int seats;
  final String idempotencyKey;
}

class Booking {
  const Booking({
    required this.id,
    required this.tripId,
    required this.passengerName,
    required this.phone,
    required this.seats,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String tripId;
  final String passengerName;
  final String phone;
  final int seats;
  final BookingStatus status;
  final DateTime createdAt;

  Booking copyWith({BookingStatus? status}) => Booking(
    id: id,
    tripId: tripId,
    passengerName: passengerName,
    phone: phone,
    seats: seats,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}
