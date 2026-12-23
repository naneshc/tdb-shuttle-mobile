import '../entities/booking.dart';
import '../entities/shuttle_route.dart';
import '../entities/shuttle_trip.dart';

abstract interface class ShuttleRepository {
  Future<List<ShuttleRoute>> getRoutes();

  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date);

  Future<ShuttleTrip> getTrip(String tripId);

  Future<Booking> createBooking(BookingRequest request);

  Future<List<Booking>> getBookings(String phone);

  Future<Booking> cancelBooking(String bookingId);
}
