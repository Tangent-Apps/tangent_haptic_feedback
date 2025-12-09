import 'package:flutter/services.dart';

import 'haptic_pattern.dart';

/// Main API for playing haptic feedback patterns.
///
/// All methods fail silently if haptics are not supported on the device.
///
/// Example:
/// ```dart
/// // Play a built-in pattern
/// await TangentHapticFeedback.play(HapticPatterns.success);
///
/// // Play a custom pattern
/// final pattern = HapticPatternBuilder()
///   .tap(intensity: 0.8)
///   .wait(Duration(milliseconds: 50))
///   .tap(intensity: 1.0)
///   .build();
/// await TangentHapticFeedback.play(pattern);
/// ```
abstract final class TangentHapticFeedback {
  static const _channel = MethodChannel('tangent_haptic_feedback');

  /// Play a haptic pattern.
  ///
  /// Fails silently if:
  /// - The device doesn't support haptics
  /// - The pattern is empty
  /// - Any error occurs during playback
  static Future<void> play(HapticPattern pattern) async {
    if (pattern.events.isEmpty) return;

    try {
      await _channel.invokeMethod<void>('play', {
        'events': pattern.events.map((e) => e.toMap()).toList(),
      });
    } catch (_) {
      // Silent fail
    }
  }

  /// Prepare the haptic engine for playback.
  ///
  /// Call this before playing haptics to reduce latency on the first play.
  /// Optional but recommended for time-sensitive feedback.
  static Future<void> prepare() async {
    try {
      await _channel.invokeMethod<void>('prepare');
    } catch (_) {
      // Silent fail
    }
  }

  /// Stop any currently playing haptic pattern.
  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (_) {
      // Silent fail
    }
  }
}
