//
//  ParallaxMotionController.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import CoreMotion
import UIKit

final class ParallaxMotionController {
    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()

    var onMotion: ((CGFloat, CGFloat) -> Void)?

    init() {
        queue.qualityOfService = .utility
    }

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }

        motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
        motionManager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let motion else { return }

            let roll = max(min(motion.attitude.roll, 0.45), -0.45)
            let pitch = max(min(motion.attitude.pitch, 0.45), -0.45)
            let x = CGFloat(roll / 0.45) * 4.0
            let y = CGFloat(pitch / 0.45) * 3.0

            DispatchQueue.main.async {
                self?.onMotion?(x, y)
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }
}
