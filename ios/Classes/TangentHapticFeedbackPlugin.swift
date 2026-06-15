import Flutter
import UIKit
import CoreHaptics

public class TangentHapticFeedbackPlugin: NSObject, FlutterPlugin {
    private var engine: CHHapticEngine?
    private var engineNeedsStart = true

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "tangent_haptic_feedback",
            binaryMessenger: registrar.messenger()
        )
        let instance = TangentHapticFeedbackPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        // Silent fail if haptics not supported
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            result(nil)
            return
        }

        switch call.method {
        case "play":
            handlePlay(call, result: result)
        case "prepare":
            handlePrepare(result: result)
        case "stop":
            handleStop(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Play Pattern

    private func handlePlay(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let events = args["events"] as? [[String: Any]] else {
            result(nil)
            return
        }

        do {
            let engine = try getOrCreateEngine()

            var hapticEvents: [CHHapticEvent] = []
            var parameterCurves: [CHHapticParameterCurve] = []

            for eventData in events {
                if let (event, curves) = convertToHapticEvent(eventData) {
                    hapticEvents.append(event)
                    parameterCurves.append(contentsOf: curves)
                }
            }

            guard !hapticEvents.isEmpty else {
                result(nil)
                return
            }

            let pattern = try CHHapticPattern(events: hapticEvents, parameterCurves: parameterCurves)
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)

            result(nil)
        } catch {
            // Silent fail
            result(nil)
        }
    }

    // MARK: - Convert Events

    private func convertToHapticEvent(_ dict: [String: Any]) -> (CHHapticEvent, [CHHapticParameterCurve])? {
        guard let type = dict["type"] as? String,
              let delayMs = dict["delayMs"] as? Int else {
            return nil
        }

        let relativeTime = TimeInterval(delayMs) / 1000.0

        switch type {
        case "transient":
            return convertTransientEvent(dict, relativeTime: relativeTime)
        case "continuous":
            return convertContinuousEvent(dict, relativeTime: relativeTime)
        default:
            return nil
        }
    }

    private func convertTransientEvent(_ dict: [String: Any], relativeTime: TimeInterval) -> (CHHapticEvent, [CHHapticParameterCurve])? {
        guard let intensity = dict["intensity"] as? Double,
              let sharpness = dict["sharpness"] as? Double else {
            return nil
        }

        let intensityParam = CHHapticEventParameter(
            parameterID: .hapticIntensity,
            value: Float(intensity)
        )
        let sharpnessParam = CHHapticEventParameter(
            parameterID: .hapticSharpness,
            value: Float(sharpness)
        )

        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: relativeTime
        )

        return (event, [])
    }

    private func convertContinuousEvent(_ dict: [String: Any], relativeTime: TimeInterval) -> (CHHapticEvent, [CHHapticParameterCurve])? {
        guard let durationMs = dict["durationMs"] as? Int,
              let intensityCurve = dict["intensityCurve"] as? [[String: Double]],
              let sharpnessCurve = dict["sharpnessCurve"] as? [[String: Double]] else {
            return nil
        }

        let duration = TimeInterval(durationMs) / 1000.0

        // Get initial values from curves
        let initialIntensity = intensityCurve.first?["value"] ?? 0.5
        let initialSharpness = sharpnessCurve.first?["value"] ?? 0.5

        let intensityParam = CHHapticEventParameter(
            parameterID: .hapticIntensity,
            value: Float(initialIntensity)
        )
        let sharpnessParam = CHHapticEventParameter(
            parameterID: .hapticSharpness,
            value: Float(initialSharpness)
        )

        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: relativeTime,
            duration: duration
        )

        var curves: [CHHapticParameterCurve] = []

        // Build intensity curve if not constant
        if let curve = buildParameterCurve(
            from: intensityCurve,
            parameterID: .hapticIntensityControl,
            relativeTime: relativeTime,
            duration: duration
        ) {
            curves.append(curve)
        }

        // Build sharpness curve if not constant
        if let curve = buildParameterCurve(
            from: sharpnessCurve,
            parameterID: .hapticSharpnessControl,
            relativeTime: relativeTime,
            duration: duration
        ) {
            curves.append(curve)
        }

        return (event, curves)
    }

    private func buildParameterCurve(
        from points: [[String: Double]],
        parameterID: CHHapticDynamicParameter.ID,
        relativeTime: TimeInterval,
        duration: TimeInterval
    ) -> CHHapticParameterCurve? {
        // Skip curve if constant (all values same)
        let values = points.compactMap { $0["value"] }
        if values.count > 1 {
            let allSame = values.allSatisfy { $0 == values.first }
            if allSame {
                return nil
            }
        }

        let controlPoints = points.compactMap { point -> CHHapticParameterCurve.ControlPoint? in
            guard let time = point["time"],
                  let value = point["value"] else {
                return nil
            }
            // `time` is 0-1 relative to the event duration. A ControlPoint's
            // relativeTime is measured from the parameter curve's own
            // relativeTime, so it must NOT include `relativeTime` again —
            // doing so double-offsets delayed continuous events.
            let pointTime = time * duration
            return CHHapticParameterCurve.ControlPoint(
                relativeTime: pointTime,
                value: Float(value)
            )
        }

        guard controlPoints.count >= 2 else {
            return nil
        }

        return CHHapticParameterCurve(
            parameterID: parameterID,
            controlPoints: controlPoints,
            relativeTime: relativeTime
        )
    }

    // MARK: - Prepare Engine

    private func handlePrepare(result: @escaping FlutterResult) {
        do {
            _ = try getOrCreateEngine()
            result(nil)
        } catch {
            result(nil)
        }
    }

    // MARK: - Stop

    private func handleStop(result: @escaping FlutterResult) {
        engine?.stop(completionHandler: { _ in })
        engineNeedsStart = true
        result(nil)
    }

    // MARK: - Engine Management

    private func getOrCreateEngine() throws -> CHHapticEngine {
        if let engine = self.engine, !engineNeedsStart {
            return engine
        }

        if engine == nil {
            engine = try CHHapticEngine()

            engine?.resetHandler = { [weak self] in
                self?.engineNeedsStart = true
                try? self?.engine?.start()
                self?.engineNeedsStart = false
            }

            engine?.stoppedHandler = { [weak self] reason in
                self?.engineNeedsStart = true
            }
        }

        if engineNeedsStart {
            try engine?.start()
            engineNeedsStart = false
        }

        return engine!
    }
}
