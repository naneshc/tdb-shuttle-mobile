// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malayalam (`ml`).
class AppLocalizationsMl extends AppLocalizations {
  AppLocalizationsMl([String locale = 'ml']) : super(locale);

  @override
  String get appTitle => 'തീർത്ഥാടക ഷട്ടിൽ';

  @override
  String get pilgrimShuttle => 'തീർത്ഥാടക ഷട്ടിൽ';

  @override
  String get language => 'ഭാഷ';

  @override
  String get english => 'ഇംഗ്ലീഷ്';

  @override
  String get malayalam => 'മലയാളം';

  @override
  String get dismiss => 'അടയ്ക്കുക';

  @override
  String get myBookings => 'എന്റെ ബുക്കിങ്ങുകൾ';

  @override
  String get chooseRoute => 'യാത്രാമാർഗം തിരഞ്ഞെടുക്കുക';

  @override
  String get departureDate => 'പുറപ്പെടുന്ന തീയതി';

  @override
  String get availableTrips => 'ലഭ്യമായ യാത്രകൾ';

  @override
  String departuresCount(int count) {
    return '$count പുറപ്പെടലുകൾ';
  }

  @override
  String get noDepartures => 'ഈ തീയതിയിൽ യാത്രകൾ ഷെഡ്യൂൾ ചെയ്തിട്ടില്ല.';

  @override
  String get findBookings => 'ബുക്കിങ്ങുകൾ കണ്ടെത്തുക';

  @override
  String get bookingPhoneHelp => 'ബുക്ക് ചെയ്യാൻ ഉപയോഗിച്ച മൊബൈൽ നമ്പർ നൽകുക.';

  @override
  String get mobileNumber => 'മൊബൈൽ നമ്പർ';

  @override
  String get enterValidMobile => 'സാധുവായ മൊബൈൽ നമ്പർ നൽകുക';

  @override
  String get findBookingsButton => 'ബുക്കിങ്ങുകൾ തിരയുക';

  @override
  String get noBookings => 'ഈ മൊബൈൽ നമ്പറിൽ ബുക്കിങ്ങുകളൊന്നും കണ്ടെത്തിയില്ല.';

  @override
  String get yourBookings => 'നിങ്ങളുടെ ബുക്കിങ്ങുകൾ';

  @override
  String get cancelBookingTitle => 'ഈ ബുക്കിങ് റദ്ദാക്കണോ?';

  @override
  String get cancelBookingMessage =>
      'റദ്ദാക്കൽ വിജയിച്ചാൽ നിങ്ങളുടെ സീറ്റുകൾ ഒഴിവാക്കും.';

  @override
  String get keepBooking => 'ബുക്കിങ് നിലനിർത്തുക';

  @override
  String get cancelBooking => 'ബുക്കിങ് റദ്ദാക്കുക';

  @override
  String get routeUnavailable => 'യാത്രാമാർഗം ലഭ്യമല്ല';

  @override
  String get statusCancelled => 'റദ്ദാക്കി';

  @override
  String get statusActive => 'സജീവം';

  @override
  String bookingSeatsAndName(int count, Object name) {
    return '$count സീറ്റ് · $name';
  }

  @override
  String bookingReference(Object id) {
    return 'ബുക്കിങ് നമ്പർ: $id';
  }

  @override
  String get departedCancellationReason =>
      'ഈ യാത്ര പുറപ്പെട്ടുകഴിഞ്ഞു; ഇനി റദ്ദാക്കാനാവില്ല.';

  @override
  String get passengerDetails => 'യാത്രക്കാരന്റെ വിവരങ്ങൾ';

  @override
  String get tripUnavailable => 'ഈ യാത്ര ഇപ്പോൾ ലഭ്യമല്ല.';

  @override
  String get whoTravelling => 'ആരാണ് യാത്ര ചെയ്യുന്നത്?';

  @override
  String get passengerName => 'യാത്രക്കാരന്റെ പേര്';

  @override
  String get enterPassengerName => 'യാത്രക്കാരന്റെ പേര് നൽകുക';

  @override
  String get numberOfSeats => 'സീറ്റുകളുടെ എണ്ണം';

  @override
  String get removeOneSeat => 'ഒരു സീറ്റ് കുറയ്ക്കുക';

  @override
  String get addOneSeat => 'ഒരു സീറ്റ് കൂട്ടുക';

  @override
  String get departed => 'പുറപ്പെട്ടു';

  @override
  String get soldOut => 'സീറ്റുകളില്ല';

  @override
  String confirmBookingFare(int amount) {
    return 'ബുക്കിങ് ഉറപ്പാക്കുക · ₹$amount';
  }

  @override
  String get welcomeTitle => 'നിങ്ങളുടെ തീർത്ഥാടനം ഇനി എളുപ്പം';

  @override
  String get welcomeBody => 'ഉത്സവ ഷട്ടിലിൽ സീറ്റ് ബുക്ക് ചെയ്യുക';

  @override
  String tripAvailability(int duration, int available, int total) {
    return '$duration മിനിറ്റ് · $totalൽ $available സീറ്റുകൾ ലഭ്യം';
  }

  @override
  String get routeFallback => 'തീർത്ഥാടക യാത്രാമാർഗം';

  @override
  String farePerSeat(int fare) {
    return 'ഒരു സീറ്റിന് ₹$fare';
  }

  @override
  String seatsAndFare(int available, int fare) {
    return '$available സീറ്റുകൾ ലഭ്യം · ഓരോ സീറ്റിനും ₹$fare';
  }

  @override
  String seatsCount(int count) {
    return '$count സീറ്റ്';
  }

  @override
  String get bookingConfirmed => 'ബുക്കിങ് സ്ഥിരീകരിച്ചു';

  @override
  String bookingReferenceShort(Object id) {
    return 'ബുക്കിങ് നമ്പർ: $id';
  }

  @override
  String get backToTrips => 'യാത്രകളിലേക്ക് മടങ്ങുക';

  @override
  String get tryAgain => 'വീണ്ടും ശ്രമിക്കുക';

  @override
  String get bookSeats => 'സീറ്റുകൾ ബുക്ക് ചെയ്യുക';

  @override
  String get seatsAvailable => 'സീറ്റുകൾ ലഭ്യം';

  @override
  String get full => 'നിറഞ്ഞു';

  @override
  String get routeNilakkalPamba => 'നിലയ്ക്കലിൽ നിന്ന് പമ്പയിലേക്ക്';

  @override
  String get routePambaSannidhanam => 'പമ്പയിൽ നിന്ന് സന്നിധാനത്തേക്ക്';

  @override
  String get routeSannidhanamPamba => 'സന്നിധാനത്തിൽ നിന്ന് പമ്പയിലേക്ക്';

  @override
  String routeSemanticLabel(Object route) {
    return 'യാത്രാമാർഗം: $route';
  }

  @override
  String dateSemanticLabel(Object date) {
    return 'പുറപ്പെടുന്ന തീയതി: $date';
  }

  @override
  String bookingSuccessAnnouncement(Object id) {
    return 'ബുക്കിങ് സ്ഥിരീകരിച്ചു. നമ്പർ $id.';
  }

  @override
  String bookingFailureAnnouncement(Object error) {
    return 'ബുക്കിങ് പരാജയപ്പെട്ടു: $error';
  }

  @override
  String languagePreferenceError(Object error) {
    return 'ഭാഷാ ക്രമീകരണം സംരക്ഷിക്കാനോ ലഭ്യമാക്കാനോ കഴിഞ്ഞില്ല: $error';
  }

  @override
  String get unsupportedLanguagePreference =>
      'സംരക്ഷിച്ച ഭാഷാ ക്രമീകരണം പിന്തുണയ്ക്കുന്നില്ല.';

  @override
  String timeInIst(Object time) {
    return '$time IST';
  }

  @override
  String bookTripSemanticLabel(Object action, Object route, Object time) {
    return '$route: $time-ന് പുറപ്പെടുന്ന യാത്ര. $action';
  }

  @override
  String get splashHeadline => 'തീർത്ഥാടക ഷട്ടിൽ\nബുക്കിങ് എളുപ്പമാക്കാം';

  @override
  String get splashSubtitle =>
      'ബസ് സ്റ്റാൻഡിലെ നീണ്ട വരികൾ ഒഴിവാക്കി നിങ്ങളുടെ ഉത്സവ ഷട്ടിൽ സീറ്റ് നിമിഷങ്ങൾക്കുള്ളിൽ ഉറപ്പാക്കൂ.';

  @override
  String get getStarted => 'ആരംഭിക്കുക';

  @override
  String get shareOnWhatsApp => 'വാട്സ്ആപ്പിൽ പങ്കിടുക';

  @override
  String get shareTripLink => 'യാത്രാ ലിങ്ക് പങ്കിടുക';

  @override
  String get whatsappShareReady => 'വാട്സ്ആപ്പിൽ പങ്കിടാനുള്ള ലിങ്ക് പകർത്തി';

  @override
  String get deepLinkLabel => 'ഡീപ് ലിങ്ക്';

  @override
  String get copyDeepLink => 'ലിങ്ക് പകർത്തുക';

  @override
  String get close => 'അടയ്ക്കുക';
}
