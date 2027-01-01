import 'package:app/pay.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the same reference written differently is one reference', () {
    expect(txnKey('mp 2401.ab-77'), 'MP2401AB77');
    expect(txnKey('MP2401AB77'), 'MP2401AB77');
    expect(txnKey('a/b'), 'AB');
  });
}
