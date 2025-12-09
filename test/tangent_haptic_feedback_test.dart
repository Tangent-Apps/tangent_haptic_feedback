import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tangent_haptic_feedback/tangent_haptic_feedback.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('tangent_haptic_feedback');
  final log = <MethodCall>[];

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      log.add(methodCall);
      return null;
    });
  });

  tearDown(() {
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('TangentHapticFeedback', () {
    test('play sends correct method call', () async {
      await TangentHapticFeedback.play(HapticPatterns.mediumTap);

      expect(log, hasLength(1));
      expect(log.first.method, 'play');
      expect(log.first.arguments, isA<Map>());
      expect((log.first.arguments as Map)['events'], isA<List>());
    });

    test('play with empty pattern does not call native', () async {
      await TangentHapticFeedback.play(HapticPattern.empty);

      expect(log, isEmpty);
    });

    test('prepare sends correct method call', () async {
      await TangentHapticFeedback.prepare();

      expect(log, hasLength(1));
      expect(log.first.method, 'prepare');
    });

    test('stop sends correct method call', () async {
      await TangentHapticFeedback.stop();

      expect(log, hasLength(1));
      expect(log.first.method, 'stop');
    });
  });

  group('HapticPattern', () {
    test('then combines patterns sequentially', () {
      final p1 = HapticPattern([
        TransientEvent(intensity: 0.5, delay: Duration.zero),
      ]);
      final p2 = HapticPattern([
        TransientEvent(intensity: 0.8, delay: Duration.zero),
      ]);

      final combined = p1.then(p2);

      expect(combined.events, hasLength(2));
    });

    test('repeat creates correct number of events', () {
      final pattern = HapticPatterns.mediumTap;
      final repeated = pattern.repeat(3);

      expect(repeated.events, hasLength(3));
    });

    test('scaled adjusts intensity', () {
      final pattern = HapticPattern([
        TransientEvent(intensity: 1.0),
      ]);
      final scaled = pattern.scaled(0.5);

      final event = scaled.events.first as TransientEvent;
      expect(event.intensity, 0.5);
    });
  });

  group('HapticEvent', () {
    test('TransientEvent toMap produces correct format', () {
      final event = TransientEvent(
        intensity: 0.8,
        sharpness: 0.6,
        delay: Duration(milliseconds: 100),
      );

      final map = event.toMap();

      expect(map['type'], 'transient');
      expect(map['intensity'], 0.8);
      expect(map['sharpness'], 0.6);
      expect(map['delayMs'], 100);
    });

    test('ContinuousEvent toMap produces correct format', () {
      final event = ContinuousEvent(
        intensity: 0.7,
        sharpness: 0.5,
        duration: Duration(milliseconds: 200),
        delay: Duration(milliseconds: 50),
      );

      final map = event.toMap();

      expect(map['type'], 'continuous');
      expect(map['durationMs'], 200);
      expect(map['delayMs'], 50);
      expect(map['intensityCurve'], isA<List>());
      expect(map['sharpnessCurve'], isA<List>());
    });

    test('ContinuousEvent.curved with HapticParam.fadeOut', () {
      final event = ContinuousEvent.curved(
        intensity: HapticParam.fadeOut,
        duration: Duration(milliseconds: 300),
      );

      final map = event.toMap();
      final curve = map['intensityCurve'] as List;

      expect(curve.first['value'], 1.0);
      expect(curve.last['value'], 0.0);
    });
  });

  group('HapticPatternBuilder', () {
    test('builds pattern with taps and waits', () {
      final pattern = HapticPatternBuilder()
          .tap(intensity: 0.5)
          .waitMs(50)
          .tap(intensity: 1.0)
          .build();

      expect(pattern.events, hasLength(2));

      final first = pattern.events[0] as TransientEvent;
      final second = pattern.events[1] as TransientEvent;

      expect(first.delay, Duration.zero);
      expect(second.delay, Duration(milliseconds: 50));
    });

    test('builds pattern with rumble', () {
      final pattern = HapticPatternBuilder()
          .rumble(duration: Duration(milliseconds: 100), intensity: 0.6)
          .build();

      expect(pattern.events, hasLength(1));
      expect(pattern.events.first, isA<ContinuousEvent>());
    });
  });
}
