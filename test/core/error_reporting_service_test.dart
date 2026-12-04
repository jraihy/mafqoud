import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/services/error_reporting_service.dart';

void main() {
  group('parseSentryDsn', () {
    test('parses standard Sentry DSN into envelope URI and auth header', () {
      final parsed = parseSentryDsn(
        'https://abc123def456@o98765.ingest.sentry.io/45001234',
      );

      expect(parsed, isNotNull);
      expect(
        parsed!.envelopeUri.toString(),
        'https://o98765.ingest.sentry.io/api/45001234/envelope/',
      );
      expect(parsed.publicKey, 'abc123def456');
      expect(parsed.projectId, '45001234');
      expect(parsed.authHeader, contains('Sentry sentry_version=7'));
      expect(parsed.authHeader, contains('sentry_key=abc123def456'));
    });

    test('preserves custom port and path prefix', () {
      final parsed = parseSentryDsn(
        'https://pubKey99:secretKey@sentry.example.com:8443/sub/path/77',
      );

      expect(parsed, isNotNull);
      expect(
        parsed!.envelopeUri.toString(),
        'https://sentry.example.com:8443/sub/path/api/77/envelope/',
      );
      expect(parsed.publicKey, 'pubKey99');
      expect(parsed.projectId, '77');
      expect(parsed.authHeader, contains('sentry_key=pubKey99'));
      expect(parsed.authHeader, isNot(contains('secretKey')));
    });

    test('returns null for empty, whitespace, or malformed DSNs', () {
      expect(parseSentryDsn(''), isNull);
      expect(parseSentryDsn('   '), isNull);
      expect(parseSentryDsn('not-a-valid-dsn'), isNull);
      expect(parseSentryDsn('ftp://key@sentry.io/123'), isNull);
      expect(parseSentryDsn('https://o123.ingest.sentry.io/123'), isNull);
      expect(parseSentryDsn('https://key@o123.ingest.sentry.io/'), isNull);
      expect(parseSentryDsn('https://key@o123.ingest.sentry.io'), isNull);
    });
  });

  group('ErrorReportingService', () {
    test('captureException is a safe no-op when unconfigured', () async {
      final service = ErrorReportingService.instance;
      expect(service.isConfigured, isFalse);

      await expectLater(
        service.captureException(
          StateError('test failure'),
          StackTrace.current,
          context: 'unit_test',
        ),
        completes,
      );

      await expectLater(
        service.captureException('plain error', null),
        completes,
      );
    });
  });
}
