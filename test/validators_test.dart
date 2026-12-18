import 'package:flutter_test/flutter_test.dart';
import 'package:tripnest/core/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty and malformed', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });
    test('accepts valid', () => expect(Validators.email('user@mail.com'), isNull));
  });

  group('Validators.password', () {
    test('min 6 chars', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });
    test('confirm must match', () {
      expect(Validators.confirmPassword('abc123', 'abc124'), isNotNull);
      expect(Validators.confirmPassword('abc123', 'abc123'), isNull);
    });
  });

  group('Validators.amount', () {
    test('rejects non numeric, zero and negative', () {
      expect(Validators.amount('abc'), isNotNull);
      expect(Validators.amount('0'), isNotNull);
      expect(Validators.amount('-5'), isNotNull);
    });
    test('allows zero only when permitted', () => expect(Validators.amount('0', allowZero: true), isNull));
    test('accepts decimals', () => expect(Validators.amount('1500.50'), isNull));
  });

  group('Validators.dateRange', () {
    test('end before start fails', () {
      expect(Validators.dateRange(DateTime(2027, 1, 10), DateTime(2027, 1, 5)), isNotNull);
    });
    test('same day ok', () {
      expect(Validators.dateRange(DateTime(2027, 1, 10), DateTime(2027, 1, 10)), isNull);
    });
    test('missing dates fail', () {
      expect(Validators.dateRange(null, DateTime(2027, 1, 1)), isNotNull);
      expect(Validators.dateRange(DateTime(2027, 1, 1), null), isNotNull);
    });
  });

  group('Validators.positiveInt', () {
    test('range check', () {
      expect(Validators.positiveInt('0', max: 5), isNotNull);
      expect(Validators.positiveInt('6', max: 5), isNotNull);
      expect(Validators.positiveInt('3', max: 5), isNull);
      expect(Validators.positiveInt('x', max: 5), isNotNull);
    });
  });
}
