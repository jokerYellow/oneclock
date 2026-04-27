//
//  DynamicBackgroundMode.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import Foundation

enum DynamicBackgroundMode {
    case full
    case balanced
    case staticOnly
}

enum DynamicBackgroundModeResolver {
    static func resolve(
        reduceMotionEnabled: Bool,
        lowPowerModeEnabled: Bool,
        thermalState: ProcessInfo.ThermalState
    ) -> DynamicBackgroundMode {
        if reduceMotionEnabled {
            return .staticOnly
        }

        switch thermalState {
        case .serious, .critical:
            return .staticOnly
        case .fair where lowPowerModeEnabled:
            return .staticOnly
        default:
            break
        }

        if lowPowerModeEnabled {
            return .balanced
        }

        return .full
    }
}
