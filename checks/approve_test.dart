import 'package:app/approve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2027, 1, 2);
  test('paid time starts today, or after the time that is left', () {
    expect(paidUntil(now, null, 30), DateTime(2027, 2, 1));
    expect(paidUntil(now, DateTime(2026, 12, 1), 30), DateTime(2027, 2, 1));
    expect(paidUntil(now, DateTime(2027, 1, 10), 7), DateTime(2027, 1, 17));
  });
}
