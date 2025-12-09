import 'package:flutter/foundation.dart';

import 'haptic_event.dart';

/// An immutable sequence of haptic events.
///
/// Patterns are composable using [then], [overlay], and [repeat].
@immutable
class HapticPattern {
  /// The events that make up this pattern.
  final List<HapticEvent> events;

  /// Creates a pattern from a list of events.
  const HapticPattern(this.events);

  /// Creates a pattern with a single event.
  const HapticPattern.single(HapticEvent event) : events = const [];

  /// Empty pattern (no-op).
  static const empty = HapticPattern([]);

  /// Total duration of the pattern (from start to end of last event).
  Duration get duration {
    if (events.isEmpty) return Duration.zero;

    Duration maxEnd = Duration.zero;
    for (final event in events) {
      final eventEnd = switch (event) {
        TransientEvent(delay: final d) => d,
        ContinuousEvent(delay: final d, duration: final dur) => d + dur,
      };
      if (eventEnd > maxEnd) maxEnd = eventEnd;
    }
    return maxEnd;
  }

  /// Chain patterns sequentially (this pattern, then other).
  HapticPattern then(HapticPattern other) {
    if (events.isEmpty) return other;
    if (other.events.isEmpty) return this;

    final totalDuration = duration;
    final shiftedEvents = other.events.map((e) => e.delayed(totalDuration));

    return HapticPattern([...events, ...shiftedEvents]);
  }

  /// Overlay patterns (play simultaneously).
  HapticPattern overlay(HapticPattern other) {
    return HapticPattern([...events, ...other.events]);
  }

  /// Repeat this pattern n times with optional gap between repetitions.
  HapticPattern repeat(int times, {Duration gap = Duration.zero}) {
    if (times <= 0) return empty;
    if (times == 1) return this;

    final patternDuration = duration;
    final repeatOffset = patternDuration + gap;

    final allEvents = <HapticEvent>[];
    for (var i = 0; i < times; i++) {
      final offset = repeatOffset * i;
      for (final event in events) {
        allEvents.add(event.delayed(offset));
      }
    }

    return HapticPattern(allEvents);
  }

  /// Scale intensity of all events.
  HapticPattern scaled(double factor) {
    return HapticPattern(events.map((e) => e.scaled(factor)).toList());
  }

  /// Operator for sequential composition.
  HapticPattern operator +(HapticPattern other) => then(other);

  /// Operator for parallel composition (overlay).
  HapticPattern operator |(HapticPattern other) => overlay(other);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HapticPattern && listEquals(events, other.events);

  @override
  int get hashCode => Object.hashAll(events);
}
