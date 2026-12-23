// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pilgrim Shuttle';

  @override
  String get pilgrimShuttle => 'Pilgrim shuttle';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get malayalam => 'Malayalam';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get myBookings => 'My bookings';

  @override
  String get chooseRoute => 'Choose your route';

  @override
  String get departureDate => 'Departure date';

  @override
  String get availableTrips => 'Available trips';

  @override
  String departuresCount(int count) {
    return '$count departures';
  }

  @override
  String get noDepartures => 'No departures are scheduled for this date.';

  @override
  String get findBookings => 'Find your bookings';

  @override
  String get bookingPhoneHelp => 'Enter the mobile number used when booking.';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get enterValidMobile => 'Enter a valid mobile number';

  @override
  String get findBookingsButton => 'Find bookings';

  @override
  String get noBookings => 'No bookings were found for this mobile number.';

  @override
  String get yourBookings => 'Your bookings';

  @override
  String get cancelBookingTitle => 'Cancel this booking?';

  @override
  String get cancelBookingMessage =>
      'Your seats will be released if the cancellation succeeds.';

  @override
  String get keepBooking => 'Keep booking';

  @override
  String get cancelBooking => 'Cancel booking';

  @override
  String get routeUnavailable => 'Route unavailable';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusActive => 'Active';

  @override
  String bookingSeatsAndName(int count, Object name) {
    return '$count seat(s) · $name';
  }

  @override
  String bookingReference(Object id) {
    return 'Booking reference: $id';
  }

  @override
  String get departedCancellationReason =>
      'This trip has already departed and cannot be cancelled.';

  @override
  String get passengerDetails => 'Passenger details';

  @override
  String get tripUnavailable => 'This trip is no longer available.';

  @override
  String get whoTravelling => 'Who is travelling?';

  @override
  String get passengerName => 'Passenger name';

  @override
  String get enterPassengerName => 'Enter the passenger name';

  @override
  String get numberOfSeats => 'Number of seats';

  @override
  String get removeOneSeat => 'Remove one seat';

  @override
  String get addOneSeat => 'Add one seat';

  @override
  String get departed => 'Departed';

  @override
  String get soldOut => 'Sold out';

  @override
  String confirmBookingFare(int amount) {
    return 'Confirm booking · ₹$amount';
  }

  @override
  String get welcomeTitle => 'Your pilgrimage, made easier';

  @override
  String get welcomeBody => 'Book a seat on a festival shuttle';

  @override
  String tripAvailability(int duration, int available, int total) {
    return '$duration min · $available of $total seats left';
  }

  @override
  String get routeFallback => 'Pilgrim route';

  @override
  String farePerSeat(int fare) {
    return '₹$fare / seat';
  }

  @override
  String seatsAndFare(int available, int fare) {
    return '$available seats left · ₹$fare per seat';
  }

  @override
  String seatsCount(int count) {
    return '$count seat(s)';
  }

  @override
  String get bookingConfirmed => 'Booking confirmed';

  @override
  String bookingReferenceShort(Object id) {
    return 'Reference: $id';
  }

  @override
  String get backToTrips => 'Back to trips';

  @override
  String get tryAgain => 'Try again';

  @override
  String get bookSeats => 'Book seats';

  @override
  String get seatsAvailable => 'Seats available';

  @override
  String get full => 'Full';

  @override
  String get routeNilakkalPamba => 'Nilakkal - Pamba';

  @override
  String get routePambaSannidhanam => 'Pamba - Sannidhanam';

  @override
  String get routeSannidhanamPamba => 'Sannidhanam - Pamba';

  @override
  String routeSemanticLabel(Object route) {
    return 'Route: $route';
  }

  @override
  String dateSemanticLabel(Object date) {
    return 'Departure date: $date';
  }

  @override
  String bookingSuccessAnnouncement(Object id) {
    return 'Booking confirmed. Reference $id.';
  }

  @override
  String bookingFailureAnnouncement(Object error) {
    return 'Booking failed: $error';
  }

  @override
  String languagePreferenceError(Object error) {
    return 'Could not save or load language preference: $error';
  }

  @override
  String get unsupportedLanguagePreference =>
      'The saved language preference is not supported.';

  @override
  String timeInIst(Object time) {
    return '$time IST';
  }

  @override
  String bookTripSemanticLabel(Object action, Object route, Object time) {
    return '$action: $route, departure at $time';
  }

  @override
  String get splashHeadline => 'Seamless Pilgrim\nShuttle Booking';

  @override
  String get splashSubtitle =>
      'Skip the bus-stand queues and reserve your festival shuttle seat in seconds.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get shareOnWhatsApp => 'Share on WhatsApp';

  @override
  String get shareTripLink => 'Share trip link';

  @override
  String get whatsappShareReady => 'Deep link copied for WhatsApp share';

  @override
  String get deepLinkLabel => 'Deep link';

  @override
  String get copyDeepLink => 'Copy link';

  @override
  String get close => 'Close';
}
