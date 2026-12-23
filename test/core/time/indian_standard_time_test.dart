import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/core/time/indian_standard_time.dart';

void main() {
  test('IST schedule conversion is independent of the device time zone', () {
    final departure = IndianStandardTime.at(
      DateTime(2026, 12, 23),
      hour: 6,
    );

    expect(departure.isUtc, isTrue);
    expect(IndianStandardTime.fromInstant(departure), DateTime.utc(2026, 12, 23, 6));
    expect(
      IndianStandardTime.fromInstant(DateTime.utc(2026, 12, 22, 18, 30)),
      DateTime.utc(2026, 12, 23),
    );
  });
}
