//
//  DynamicBackgroundTuning.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import Foundation

struct DynamicBackgroundTuning {
    private enum EnvironmentKey {
        static let speed = "ONECLOCK_ANIMATION_SPEED"
        static let debugAnimations = "ONECLOCK_DEBUG_ANIMATIONS"
    }

    let debugAnimationsEnabled: Bool
    let speedMultiplier: Double

    init(
        debugAnimationsEnabled: Bool = DynamicBackgroundTuning.defaultDebugAnimationsEnabled,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) {
        let environmentDebugEnabled = environment[EnvironmentKey.debugAnimations] == "1"
        self.debugAnimationsEnabled = debugAnimationsEnabled || environmentDebugEnabled

        if let speedValue = environment[EnvironmentKey.speed],
           let speed = Double(speedValue),
           speed.isFinite,
           speed > 0 {
            self.speedMultiplier = min(speed, 30)
        } else {
            self.speedMultiplier = self.debugAnimationsEnabled ? 10 : 1
        }
    }

    var metalTimeScale: Float {
        Float(speedMultiplier)
    }

    var visualMotionScale: Float {
        debugAnimationsEnabled ? 8 : 1
    }

    func animationDuration(_ duration: TimeInterval) -> TimeInterval {
        max(duration / speedMultiplier, 0.18)
    }

    func particleBirthRate(_ birthRate: Float) -> Float {
        debugAnimationsEnabled ? min(birthRate * 2, 3.0) : birthRate
    }

    func metalParameters(_ parameters: MetalDistortionView.Parameters) -> MetalDistortionView.Parameters {
        guard debugAnimationsEnabled else {
            return parameters
        }

        return MetalDistortionView.Parameters(
            strength: min(parameters.strength * visualMotionScale, 0.075),
            speed: parameters.speed,
            scale: parameters.scale,
            opacity: min(parameters.opacity * 1.8, 0.86),
            frequency: parameters.frequency,
            amplitude: min(parameters.amplitude * visualMotionScale, 0.055),
            twirl0: parameters.twirl0,
            twirl1: parameters.twirl1,
            twirl2: parameters.twirl2,
            twirlStrength: parameters.twirlStrength
        )
    }

    func withDebugAnimationsEnabled(_ enabled: Bool) -> DynamicBackgroundTuning {
        DynamicBackgroundTuning(
            debugAnimationsEnabled: enabled,
            environment: [EnvironmentKey.speed: enabled ? "10" : "1"]
        )
    }

    private static var defaultDebugAnimationsEnabled: Bool {
        #if DEBUG
        false
        #else
        false
        #endif
    }
}
