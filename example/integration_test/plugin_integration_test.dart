// This is a basic Flutter integration test.
//
// Since integration tests run in a full Flutter application, they can interact
// with the host side of a plugin implementation, unlike Dart unit tests.
//
// For more information about Flutter integration tests, please see
// https://flutter.dev/to/integration-testing

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:tangent_haptic_feedback/tangent_haptic_feedback.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play pattern test', (WidgetTester tester) async {
    // This should not throw - silent fail on simulator/unsupported devices
    await TangentHapticFeedback.play(HapticPatterns.mediumTap);
  });

  testWidgets('prepare test', (WidgetTester tester) async {
    // This should not throw
    await TangentHapticFeedback.prepare();
  });
}
