import 'package:app/trust.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('average stars and receipt text', () {
    expect(averageStars([]), 0);
    expect(averageStars([5, 4]), 4.5);
    final r = {'kind': 'listing', 'amount': 100, 'txn': 'MP123456', 'created': 0};
    expect(receiptText(r), contains('Waiting to be checked'));
    expect(receiptText({...r, 'status': 'approved'}), contains('RECEIVED'));
  });
}
