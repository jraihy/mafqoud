import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Parsed representation of a Sentry DSN, ready for Envelope HTTP submission.
class ParsedSentryDsn {
  const ParsedSentryDsn({
    required this.envelopeUri,
    required this.authHeader,
    required this.publicKey,
    required this.projectId,
  });

  final Uri envelopeUri;
  final String authHeader;
  final String publicKey;
  final String projectId;
}

/// Pure helper that parses a Sentry DSN string into its Envelope API URI and
/// `X-Sentry-Auth` header. Returns `null` for empty or malformed DSNs.
ParsedSentryDsn? parseSentryDsn(String dsn) {
  final trimmed = dsn.trim();
  if (trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  if (uri.scheme != 'https' && uri.scheme != 'http') return null;
  if (uri.host.isEmpty) return null;

  final publicKey = uri.userInfo.split(':').first.trim();
  if (publicKey.isEmpty) return null;

  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.isEmpty) return null;

  final projectId = segments.last.trim();
  if (projectId.isEmpty) return null;

  final prefixSegments = segments.sublist(0, segments.length - 1);
  final envelopePath =
      '/${[...prefixSegments, 'api', projectId, 'envelope'].join('/')}/';

  final envelopeUri = Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: envelopePath,
  );

  final authHeader =
      'Sentry sentry_version=7, sentry_client=mafqud-flutter/1.0, '
      'sentry_key=$publicKey';

  return ParsedSentryDsn(
    envelopeUri: envelopeUri,
    authHeader: authHeader,
    publicKey: publicKey,
    projectId: projectId,
  );
}

/// Lightweight, zero-native-dependency crash observability service.
///
/// Configure at build time with `--dart-define=SENTRY_DSN=https://...`.
/// When unconfigured (or in debug/profile builds), exceptions are logged locally
/// via `debugPrint` in debug mode and no network requests are sent.
class ErrorReportingService {
  ErrorReportingService._();

  static final ErrorReportingService instance = ErrorReportingService._();

  static const String _dsn = String.fromEnvironment('SENTRY_DSN');
  static const int _maxEventsPerMinute = 10;
  static const Duration _rateLimitWindow = Duration(minutes: 1);
  static const Duration _requestTimeout = Duration(seconds: 5);
  static const int _maxStackTraceLength = 8192;

  final List<DateTime> _recentEventTimestamps = <DateTime>[];
  final Random _random = Random();
  late final ParsedSentryDsn? _parsedDsn = parseSentryDsn(_dsn);

  bool _installed = false;

  /// Whether a valid `SENTRY_DSN` was supplied via `--dart-define`.
  bool get isConfigured => _parsedDsn != null;

  /// Hooks [FlutterError.onError] and [PlatformDispatcher.instance.onError],
  /// chaining safely with any previously registered handlers.
  void install() {
    if (_installed) return;
    _installed = true;

    final previousFlutterError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (kDebugMode) {
        debugPrint('FlutterError: ${details.exceptionAsString()}');
      }
      unawaited(
        captureException(
          details.exception,
          details.stack,
          context: details.context?.toDescription(),
        ),
      );
      if (previousFlutterError != null) {
        previousFlutterError(details);
      } else {
        FlutterError.presentError(details);
      }
    };

    final previousPlatformError = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      if (kDebugMode) {
        debugPrint('Unhandled platform error: $error');
        debugPrintStack(stackTrace: stack);
      }
      unawaited(
        captureException(
          error,
          stack,
          context: 'PlatformDispatcher.onError',
        ),
      );
      if (previousPlatformError != null) {
        return previousPlatformError(error, stack);
      }
      return true;
    };
  }

  /// Reports [error] and optional [stackTrace] to Sentry in release builds when
  /// `SENTRY_DSN` is configured. Fire-and-forget, rate-limited (max 10/min),
  /// and guaranteed never to throw.
  Future<void> captureException(
    Object error,
    StackTrace? stackTrace, {
    String? context,
  }) async {
    try {
      if (kDebugMode) {
        final ctxLabel = context != null && context.isNotEmpty
            ? ' [$context]'
            : '';
        debugPrint('ErrorReportingService$ctxLabel: $error');
        if (stackTrace != null) {
          debugPrintStack(stackTrace: stackTrace);
        }
      }

      final parsed = _parsedDsn;
      if (!kReleaseMode || parsed == null) return;
      if (!_allowEventNow()) return;

      final payload = _buildEnvelope(
        dsn: _dsn.trim(),
        error: error,
        stackTrace: stackTrace,
        context: context,
      );

      await http
          .post(
            parsed.envelopeUri,
            headers: <String, String>{
              'Content-Type': 'application/x-sentry-envelope',
              'X-Sentry-Auth': parsed.authHeader,
            },
            body: payload,
          )
          .timeout(_requestTimeout);
    } catch (_) {
      // Never allow observability reporting to crash the application.
    }
  }

  bool _allowEventNow() {
    final now = DateTime.now().toUtc();
    final cutoff = now.subtract(_rateLimitWindow);
    _recentEventTimestamps.removeWhere((ts) => ts.isBefore(cutoff));
    if (_recentEventTimestamps.length >= _maxEventsPerMinute) {
      return false;
    }
    _recentEventTimestamps.add(now);
    return true;
  }

  String _buildEnvelope({
    required String dsn,
    required Object error,
    required StackTrace? stackTrace,
    String? context,
  }) {
    final eventId = _generateEventId();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final envelopeHeader = jsonEncode(<String, Object?>{
      'event_id': eventId,
      'sent_at': nowIso,
      'dsn': dsn,
    });

    final itemHeader = jsonEncode(<String, Object?>{
      'type': 'event',
      'content_type': 'application/json',
    });

    final extra = <String, Object?>{};
    if (context != null && context.isNotEmpty) {
      extra['context'] = context;
    }
    if (stackTrace != null) {
      final rawStack = stackTrace.toString();
      extra['stacktrace'] = rawStack.length > _maxStackTraceLength
          ? rawStack.substring(0, _maxStackTraceLength)
          : rawStack;
    }

    final eventPayload = jsonEncode(<String, Object?>{
      'event_id': eventId,
      'timestamp': nowIso,
      'platform': 'other',
      'level': 'error',
      'logger': 'mafqud.flutter',
      'exception': <String, Object?>{
        'values': <Map<String, Object?>>[
          <String, Object?>{
            'type': error.runtimeType.toString(),
            'value': error.toString(),
          },
        ],
      },
      if (extra.isNotEmpty) 'extra': extra,
    });

    return '$envelopeHeader\n$itemHeader\n$eventPayload';
  }

  String _generateEventId() {
    final buffer = StringBuffer();
    for (var i = 0; i < 32; i++) {
      buffer.write(_random.nextInt(16).toRadixString(16));
    }
    return buffer.toString();
  }
}
