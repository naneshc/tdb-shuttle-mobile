import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ml.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen_l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ml'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Pilgrim Shuttle'**
  String get appTitle;

  /// No description provided for @pilgrimShuttle.
  ///
  /// In en, this message translates to:
  /// **'Pilgrim shuttle'**
  String get pilgrimShuttle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @malayalam.
  ///
  /// In en, this message translates to:
  /// **'Malayalam'**
  String get malayalam;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @myBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get myBookings;

  /// No description provided for @chooseRoute.
  ///
  /// In en, this message translates to:
  /// **'Choose your route'**
  String get chooseRoute;

  /// No description provided for @departureDate.
  ///
  /// In en, this message translates to:
  /// **'Departure date'**
  String get departureDate;

  /// No description provided for @availableTrips.
  ///
  /// In en, this message translates to:
  /// **'Available trips'**
  String get availableTrips;

  /// No description provided for @departuresCount.
  ///
  /// In en, this message translates to:
  /// **'{count} departures'**
  String departuresCount(int count);

  /// No description provided for @noDepartures.
  ///
  /// In en, this message translates to:
  /// **'No departures are scheduled for this date.'**
  String get noDepartures;

  /// No description provided for @findBookings.
  ///
  /// In en, this message translates to:
  /// **'Find your bookings'**
  String get findBookings;

  /// No description provided for @bookingPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the mobile number used when booking.'**
  String get bookingPhoneHelp;

  /// No description provided for @mobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get mobileNumber;

  /// No description provided for @enterValidMobile.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number'**
  String get enterValidMobile;

  /// No description provided for @findBookingsButton.
  ///
  /// In en, this message translates to:
  /// **'Find bookings'**
  String get findBookingsButton;

  /// No description provided for @noBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings were found for this mobile number.'**
  String get noBookings;

  /// No description provided for @yourBookings.
  ///
  /// In en, this message translates to:
  /// **'Your bookings'**
  String get yourBookings;

  /// No description provided for @cancelBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelBookingTitle;

  /// No description provided for @cancelBookingMessage.
  ///
  /// In en, this message translates to:
  /// **'Your seats will be released if the cancellation succeeds.'**
  String get cancelBookingMessage;

  /// No description provided for @keepBooking.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get keepBooking;

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @routeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Route unavailable'**
  String get routeUnavailable;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @bookingSeatsAndName.
  ///
  /// In en, this message translates to:
  /// **'{count} seat(s) · {name}'**
  String bookingSeatsAndName(int count, Object name);

  /// No description provided for @bookingReference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference: {id}'**
  String bookingReference(Object id);

  /// No description provided for @departedCancellationReason.
  ///
  /// In en, this message translates to:
  /// **'This trip has already departed and cannot be cancelled.'**
  String get departedCancellationReason;

  /// No description provided for @passengerDetails.
  ///
  /// In en, this message translates to:
  /// **'Passenger details'**
  String get passengerDetails;

  /// No description provided for @tripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This trip is no longer available.'**
  String get tripUnavailable;

  /// No description provided for @whoTravelling.
  ///
  /// In en, this message translates to:
  /// **'Who is travelling?'**
  String get whoTravelling;

  /// No description provided for @passengerName.
  ///
  /// In en, this message translates to:
  /// **'Passenger name'**
  String get passengerName;

  /// No description provided for @enterPassengerName.
  ///
  /// In en, this message translates to:
  /// **'Enter the passenger name'**
  String get enterPassengerName;

  /// No description provided for @numberOfSeats.
  ///
  /// In en, this message translates to:
  /// **'Number of seats'**
  String get numberOfSeats;

  /// No description provided for @removeOneSeat.
  ///
  /// In en, this message translates to:
  /// **'Remove one seat'**
  String get removeOneSeat;

  /// No description provided for @addOneSeat.
  ///
  /// In en, this message translates to:
  /// **'Add one seat'**
  String get addOneSeat;

  /// No description provided for @departed.
  ///
  /// In en, this message translates to:
  /// **'Departed'**
  String get departed;

  /// No description provided for @soldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get soldOut;

  /// No description provided for @confirmBookingFare.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking · ₹{amount}'**
  String confirmBookingFare(int amount);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your pilgrimage, made easier'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Book a seat on a festival shuttle'**
  String get welcomeBody;

  /// No description provided for @tripAvailability.
  ///
  /// In en, this message translates to:
  /// **'{duration} min · {available} of {total} seats left'**
  String tripAvailability(int duration, int available, int total);

  /// No description provided for @routeFallback.
  ///
  /// In en, this message translates to:
  /// **'Pilgrim route'**
  String get routeFallback;

  /// No description provided for @farePerSeat.
  ///
  /// In en, this message translates to:
  /// **'₹{fare} / seat'**
  String farePerSeat(int fare);

  /// No description provided for @seatsAndFare.
  ///
  /// In en, this message translates to:
  /// **'{available} seats left · ₹{fare} per seat'**
  String seatsAndFare(int available, int fare);

  /// No description provided for @seatsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} seat(s)'**
  String seatsCount(int count);

  /// No description provided for @bookingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get bookingConfirmed;

  /// No description provided for @bookingReferenceShort.
  ///
  /// In en, this message translates to:
  /// **'Reference: {id}'**
  String bookingReferenceShort(Object id);

  /// No description provided for @backToTrips.
  ///
  /// In en, this message translates to:
  /// **'Back to trips'**
  String get backToTrips;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @bookSeats.
  ///
  /// In en, this message translates to:
  /// **'Book seats'**
  String get bookSeats;

  /// No description provided for @seatsAvailable.
  ///
  /// In en, this message translates to:
  /// **'Seats available'**
  String get seatsAvailable;

  /// No description provided for @full.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get full;

  /// No description provided for @routeNilakkalPamba.
  ///
  /// In en, this message translates to:
  /// **'Nilakkal - Pamba'**
  String get routeNilakkalPamba;

  /// No description provided for @routePambaSannidhanam.
  ///
  /// In en, this message translates to:
  /// **'Pamba - Sannidhanam'**
  String get routePambaSannidhanam;

  /// No description provided for @routeSannidhanamPamba.
  ///
  /// In en, this message translates to:
  /// **'Sannidhanam - Pamba'**
  String get routeSannidhanamPamba;

  /// No description provided for @routeSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Route: {route}'**
  String routeSemanticLabel(Object route);

  /// No description provided for @dateSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Departure date: {date}'**
  String dateSemanticLabel(Object date);

  /// No description provided for @bookingSuccessAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed. Reference {id}.'**
  String bookingSuccessAnnouncement(Object id);

  /// No description provided for @bookingFailureAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Booking failed: {error}'**
  String bookingFailureAnnouncement(Object error);

  /// No description provided for @languagePreferenceError.
  ///
  /// In en, this message translates to:
  /// **'Could not save or load language preference: {error}'**
  String languagePreferenceError(Object error);

  /// No description provided for @unsupportedLanguagePreference.
  ///
  /// In en, this message translates to:
  /// **'The saved language preference is not supported.'**
  String get unsupportedLanguagePreference;

  /// No description provided for @timeInIst.
  ///
  /// In en, this message translates to:
  /// **'{time} IST'**
  String timeInIst(Object time);

  /// No description provided for @bookTripSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{action}: {route}, departure at {time}'**
  String bookTripSemanticLabel(Object action, Object route, Object time);

  /// No description provided for @splashHeadline.
  ///
  /// In en, this message translates to:
  /// **'Seamless Pilgrim\nShuttle Booking'**
  String get splashHeadline;

  /// No description provided for @splashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip the bus-stand queues and reserve your festival shuttle seat in seconds.'**
  String get splashSubtitle;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @shareOnWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Share on WhatsApp'**
  String get shareOnWhatsApp;

  /// No description provided for @shareTripLink.
  ///
  /// In en, this message translates to:
  /// **'Share trip link'**
  String get shareTripLink;

  /// No description provided for @whatsappShareReady.
  ///
  /// In en, this message translates to:
  /// **'Deep link copied for WhatsApp share'**
  String get whatsappShareReady;

  /// No description provided for @deepLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Deep link'**
  String get deepLinkLabel;

  /// No description provided for @copyDeepLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyDeepLink;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ml'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ml':
      return AppLocalizationsMl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
