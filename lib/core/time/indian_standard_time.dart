class IndianStandardTime {
  const IndianStandardTime._();

  static const Duration _offset = Duration(hours: 5, minutes: 30);

  static DateTime fromInstant(DateTime instant) =>
      instant.toUtc().add(_offset);

  static DateTime today(DateTime instant) {
    final india = fromInstant(instant);
    return DateTime(india.year, india.month, india.day);
  }

  static DateTime at(DateTime civilDate, {int hour = 0, int minute = 0}) =>
      DateTime.utc(
        civilDate.year,
        civilDate.month,
        civilDate.day,
        hour,
        minute,
      ).subtract(_offset);
}
