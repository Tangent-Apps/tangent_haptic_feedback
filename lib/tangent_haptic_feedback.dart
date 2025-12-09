/// A powerful, type-safe haptic feedback library for iOS. Android Coming soon!
///
/// TangentHapticFeedback provides a pattern-based API for creating rich haptic
/// experiences using iOS Core Haptics.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:tangent_haptic_feedback/tangent_haptic_feedback.dart';
///
/// // Play a built-in pattern
/// await TangentHapticFeedback.play(HapticPatterns.success);
///
/// // Create a custom pattern
/// final pattern = HapticPatternBuilder()
///   .tap(intensity: 0.8)
///   .waitMs(50)
///   .tap(intensity: 1.0)
///   .build();
/// await TangentHapticFeedback.play(pattern);
/// ```
///
/// ## Key Concepts
///
/// - **HapticEvent**: A single haptic unit (transient tap or continuous rumble)
/// - **HapticPattern**: A sequence of events that can be played together
/// - **HapticParam**: A parameter that can be constant or vary over time (curves)
/// - **HapticPatterns**: Built-in pattern library for common use cases
library;

export 'src/haptic_event.dart';
export 'src/haptic_param.dart';
export 'src/haptic_pattern.dart';
export 'src/haptic_pattern_builder.dart';
export 'src/patterns.dart';
export 'src/tangent_haptic_feedback.dart';
