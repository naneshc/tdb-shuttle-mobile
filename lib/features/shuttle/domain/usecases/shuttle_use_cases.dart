import '../entities/booking.dart';
import '../entities/shuttle_route.dart';
import '../entities/shuttle_trip.dart';
import '../repositories/shuttle_repository.dart';

class GetRoutes {
  const GetRoutes(this.repository);

  final ShuttleRepository repository;

  Future<List<ShuttleRoute>> call() => repository.getRoutes();
}

class GetTrips {
  const GetTrips(this.repository);

  final ShuttleRepository repository;

  Future<List<ShuttleTrip>> call({
    required String routeId,
    required DateTime date,
  }) => repository.getTrips(routeId, date);
}

class GetTrip {
  const GetTrip(this.repository);

  final ShuttleRepository repository;

  Future<ShuttleTrip> call(String tripId) => repository.getTrip(tripId);
}

class CreateBooking {
  const CreateBooking(this.repository);

  final ShuttleRepository repository;

  Future<Booking> call(BookingRequest request) =>
      repository.createBooking(request);
}

class GetBookings {
  const GetBookings(this.repository);

  final ShuttleRepository repository;

  Future<List<Booking>> call(String phone) => repository.getBookings(phone);
}

class CancelBooking {
  const CancelBooking(this.repository);

  final ShuttleRepository repository;

  Future<Booking> call(String bookingId) =>
      repository.cancelBooking(bookingId);
}
