import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prelude_flutter_auth_sdk/prelude_flutter_auth_sdk.dart';

/// Verifies the `PreludeSignals.dispatch` channel contract: the
/// method name, the payload the native plugins decode, the reply,
/// and error translation.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('prelude_so_flutter_auth_sdk');
  late List<MethodCall> calls;

  void reply(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
          calls.add(call);
          return handler(call);
        });
  }

  setUp(() => calls = []);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('returns the Dispatch ID from the native side', () async {
    reply((_) async => '123e4567-e89b-12d3-a456-426614174000');

    final id = await PreludeSignals.dispatch(signalsKeyOverride: 'sdk_x');

    expect(id, '123e4567-e89b-12d3-a456-426614174000');
    expect(calls.single.method, 'dispatchSignals');
    expect(calls.single.arguments, {'signalsKeyOverride': 'sdk_x'});
  });

  test('forwards a null override and a null reply', () async {
    reply((_) async => null);

    final id = await PreludeSignals.dispatch();

    expect(id, isNull);
    expect(calls.single.arguments, {'signalsKeyOverride': null});
  });

  test('translates a platform error into PreludeAuthException', () async {
    reply((_) async => throw PlatformException(code: 'network_error'));

    expect(PreludeSignals.dispatch(), throwsA(isA<PreludeAuthException>()));
  });

  group('verifySilent', () {
    test('sends the URL, key and timeout, and returns the code', () async {
      reply((_) async => '123456');

      final code = await PreludeSignals.verifySilent(
        'https://silent.prelude.dev/v/abc',
        signalsKeyOverride: 'sdk_x',
        timeout: const Duration(seconds: 8),
      );

      expect(code, '123456');
      expect(calls.single.method, 'verifySilent');
      expect(calls.single.arguments, {
        'requestUrl': 'https://silent.prelude.dev/v/abc',
        'signalsKeyOverride': 'sdk_x',
        'timeoutMs': 8000,
      });
    });

    test('translates a platform error into PreludeAuthException', () async {
      reply((_) async => throw PlatformException(code: 'network_error'));

      expect(
        PreludeSignals.verifySilent('https://silent.prelude.dev/v/abc'),
        throwsA(isA<PreludeAuthException>()),
      );
    });

    test('maps no_cellular to NoCellularNetworkException', () async {
      reply((_) async => throw PlatformException(code: 'no_cellular'));

      expect(
        PreludeSignals.verifySilent('https://silent.prelude.dev/v/abc'),
        throwsA(isA<NoCellularNetworkException>()),
      );
    });

    test('treats a null reply as a contract violation', () async {
      reply((_) async => null);

      expect(
        PreludeSignals.verifySilent('https://silent.prelude.dev/v/abc'),
        throwsStateError,
      );
    });
  });
}
