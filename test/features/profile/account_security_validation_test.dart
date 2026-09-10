import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Account Security Validation Tests', () {
    bool isStrongPassword(String pwd) {
      return pwd.length >= 6;
    }

    bool passwordsMatch(String p1, String p2) {
      return p1 == p2 && p1.isNotEmpty;
    }

    test('validates password length threshold >= 6', () {
      expect(isStrongPassword('12345'), isFalse);
      expect(isStrongPassword('123456'), isTrue);
      expect(isStrongPassword('Secret@2026'), isTrue);
      expect(isStrongPassword(''), isFalse);
    });

    test('validates matching confirmation password', () {
      expect(passwordsMatch('Password123', 'Password123'), isTrue);
      expect(passwordsMatch('Password123', 'Password456'), isFalse);
      expect(passwordsMatch('', ''), isFalse);
    });
  });
}
