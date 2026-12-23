import '../../domain/entities/booking.dart';
import '../../domain/entities/shuttle_route.dart';
import '../../domain/entities/shuttle_trip.dart';
import '../../domain/repositories/shuttle_repository.dart';
import '../datasources/mock_shuttle_api.dart';

class MockShuttleRepository implements ShuttleRepository {
  const MockShuttleRepository(this.api);

  final MockShuttleApi api;

  @override
  Future<List<ShuttleRoute>> getRoutes() => api.getRoutes();

  @override
  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) =>
      api.getTrips(routeId, date);

  @override
  Future<ShuttleTrip> getTrip(String tripId) => api.getTrip(tripId);

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      api.createBooking(request);

  @override
  Future<List<Booking>> getBookings(String phone) => api.getBookings(phone);

  @override
  Future<Booking> cancelBooking(String bookingId) =>
      api.cancelBooking(bookingId);
}
