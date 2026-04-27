//
//  VanGoghTimeBackgroundView.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import MetalKit
import UIKit

final class VanGoghTimeBackgroundView: UIView {
    private enum Asset {
        static let base = "bg_base"
        static let moon = "layer_moon_positioned"
        static let stars = "layer_big_stars_sheet"
        static let cypress = "layer_cypress_positioned"
        static let skyMask = "mask_sky"
        static let waterMask = "mask_water"
        static let skyNoise = "noise_flow_01"
        static let waterNoise = "noise_flow_02"
    }

    private let baseImageView = UIImageView(image: UIImage(named: Asset.base))
    private let moonImageView = UIImageView(image: UIImage(named: Asset.moon))
    private let starsImageView = UIImageView(image: UIImage(named: Asset.stars))
    private let cypressImageView = UIImageView(image: UIImage(named: Asset.cypress))
    private let vignetteView = UIView()
    private let starParticleLayer = CAEmitterLayer()
    private let motionController = ParallaxMotionController()

    private let skyMetalView = MetalDistortionView(
        effect: .skyFlow,
        sourceImageName: Asset.base,
        maskImageName: Asset.skyMask,
        noiseImageName: Asset.skyNoise,
        parameters: .sky
    )

    private let waterMetalView = MetalDistortionView(
        effect: .waterRipple,
        sourceImageName: Asset.base,
        maskImageName: Asset.waterMask,
        noiseImageName: Asset.waterNoise,
        parameters: .water
    )

    private var mode: DynamicBackgroundMode = .full
    private var parallaxOffset: CGPoint = .zero
    private var tuning = DynamicBackgroundTuning()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureViews()
        configureParticles()
        configureNotifications()
        updateMode()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        motionController.stop()
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let imageFrame = AVMakeRect(aspectRatio: CGSize(width: 941, height: 1672), insideRect: bounds.insetBy(dx: -18, dy: -18))
        [baseImageView, skyMetalView, waterMetalView, moonImageView, starsImageView, cypressImageView, vignetteView].forEach {
            $0?.frame = imageFrame
        }

        starParticleLayer.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height * 0.24)
        starParticleLayer.emitterSize = CGSize(width: bounds.width * 0.82, height: bounds.height * 0.28)
        vignetteView.layer.sublayers?.first?.frame = vignetteView.bounds
        updateCypressTransform()
    }

    func startAnimation() {
        updateMode()
        guard mode != .staticOnly else {
            stopMotionAndMetal()
            return
        }

        skyMetalView?.isPaused = false
        waterMetalView?.isPaused = false
        applyModeParameters()
        applyTuning()
        starParticleLayer.birthRate = tuning.particleBirthRate(mode == .full ? 0.75 : 0.25)
        startLayerAnimations()

        if mode == .full {
            motionController.start()
        }
    }

    func stopAnimation() {
        stopMotionAndMetal()
        starParticleLayer.birthRate = 0
        layer.removeAllAnimations()
        [moonImageView, starsImageView, cypressImageView].forEach { $0.layer.removeAllAnimations() }
    }

    func updateForCurrentSystemState() {
        let previousMode = mode
        updateMode()

        guard previousMode != mode else { return }

        switch mode {
        case .full:
            applyModeParameters()
            skyMetalView?.preferredFramesPerSecond = 30
            waterMetalView?.preferredFramesPerSecond = 30
            applyTuning()
            UIView.animate(withDuration: 0.45) {
                self.skyMetalView?.alpha = 1
                self.waterMetalView?.alpha = 1
            }
            startAnimation()
        case .balanced:
            applyModeParameters()
            skyMetalView?.preferredFramesPerSecond = 24
            waterMetalView?.preferredFramesPerSecond = 24
            applyTuning()
            motionController.stop()
            UIView.animate(withDuration: 0.45) {
                self.skyMetalView?.alpha = 0.75
                self.waterMetalView?.alpha = 0.75
            }
            startLayerAnimations()
        case .staticOnly:
            stopAnimation()
            UIView.animate(withDuration: 0.35) {
                self.skyMetalView?.alpha = 0
                self.waterMetalView?.alpha = 0
            }
        }
    }

    func setDebugAnimationsEnabled(_ enabled: Bool) {
        tuning = tuning.withDebugAnimationsEnabled(enabled)
        [moonImageView, starsImageView, cypressImageView].forEach { $0.layer.removeAllAnimations() }
        applyModeParameters()
        applyTuning()
        if mode != .staticOnly {
            starParticleLayer.birthRate = tuning.particleBirthRate(mode == .full ? 0.75 : 0.25)
            startLayerAnimations()
        }
    }

    private func configureViews() {
        backgroundColor = UIColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1)
        clipsToBounds = true

        [baseImageView, moonImageView, starsImageView, cypressImageView].forEach {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
            $0.isUserInteractionEnabled = false
        }

        addSubview(baseImageView)

        if let skyMetalView {
            skyMetalView.isUserInteractionEnabled = false
            addSubview(skyMetalView)
        }

        if let waterMetalView {
            waterMetalView.isUserInteractionEnabled = false
            addSubview(waterMetalView)
        }

        starsImageView.alpha = 0.88
        addSubview(starsImageView)

        moonImageView.alpha = 0.92
        addSubview(moonImageView)

        addSubview(cypressImageView)

        let gradient = CAGradientLayer()
        gradient.colors = [
            UIColor.black.withAlphaComponent(0.20).cgColor,
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.42).cgColor
        ]
        gradient.locations = [0, 0.45, 1]
        vignetteView.layer.addSublayer(gradient)
        vignetteView.isUserInteractionEnabled = false
        addSubview(vignetteView)

        motionController.onMotion = { [weak self] x, y in
            self?.parallaxOffset = CGPoint(x: x, y: y)
            self?.updateCypressTransform()
        }
    }

    private func configureParticles() {
        let cell = CAEmitterCell()
        cell.contents = makeParticleImage().cgImage
        cell.birthRate = 0.75
        cell.lifetime = 9
        cell.lifetimeRange = 3
        cell.velocity = 4
        cell.velocityRange = 3
        cell.emissionRange = .pi
        cell.scale = 0.018
        cell.scaleRange = 0.018
        cell.alphaSpeed = -0.075
        cell.spinRange = .pi

        starParticleLayer.emitterShape = .rectangle
        starParticleLayer.renderMode = .additive
        starParticleLayer.emitterCells = [cell]
        layer.insertSublayer(starParticleLayer, below: cypressImageView.layer)
    }

    private func configureNotifications() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(handleSystemStateChanged), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(handleSystemStateChanged), name: Notification.Name.NSProcessInfoPowerStateDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleSystemStateChanged), name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
    }

    private func updateMode() {
        mode = DynamicBackgroundModeResolver.resolve(
            reduceMotionEnabled: UIAccessibility.isReduceMotionEnabled,
            lowPowerModeEnabled: ProcessInfo.processInfo.isLowPowerModeEnabled,
            thermalState: ProcessInfo.processInfo.thermalState
        )
    }

    private func startLayerAnimations() {
        guard mode != .staticOnly else { return }

        addBreathingAnimation(to: moonImageView.layer, key: "moonBreathing", duration: tuning.animationDuration(8.0), fromScale: 0.985, toScale: 1.015, fromOpacity: 0.90, toOpacity: 1.0)
        addBreathingAnimation(to: cypressImageView.layer, key: "cypressBreathing", duration: tuning.animationDuration(24.0), fromScale: 1.0, toScale: 1.008, fromOpacity: 1, toOpacity: 1)
        addBreathingAnimation(to: starsImageView.layer, key: "starsTwinkle", duration: tuning.animationDuration(5.2), fromScale: 0.992, toScale: 1.006, fromOpacity: 0.62, toOpacity: 0.96)
        updateDebugCypressSway()
    }

    private func addBreathingAnimation(
        to layer: CALayer,
        key: String,
        duration: CFTimeInterval,
        fromScale: CGFloat,
        toScale: CGFloat,
        fromOpacity: Float,
        toOpacity: Float
    ) {
        guard layer.animation(forKey: key) == nil else { return }

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = fromScale
        scale.toValue = toScale

        let opacity = CABasicAnimation(keyPath: "opacity")
        opacity.fromValue = fromOpacity
        opacity.toValue = toOpacity

        let group = CAAnimationGroup()
        group.animations = [scale, opacity]
        group.duration = duration
        group.autoreverses = true
        group.repeatCount = .infinity
        group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(group, forKey: key)
    }

    private func updateCypressTransform() {
        let translate = CGAffineTransform(translationX: parallaxOffset.x, y: parallaxOffset.y)
        cypressImageView.transform = translate
    }

    private func stopMotionAndMetal() {
        motionController.stop()
        skyMetalView?.isPaused = true
        waterMetalView?.isPaused = true
    }

    private func applyTuning() {
        skyMetalView?.timeScale = tuning.metalTimeScale
        waterMetalView?.timeScale = tuning.metalTimeScale
    }

    private func applyModeParameters() {
        switch mode {
        case .full:
            skyMetalView?.parameters = tuning.metalParameters(.sky)
            waterMetalView?.parameters = tuning.metalParameters(.water)
        case .balanced:
            skyMetalView?.parameters = tuning.metalParameters(MetalDistortionView.Parameters.sky.scaledForBalancedMode())
            waterMetalView?.parameters = tuning.metalParameters(MetalDistortionView.Parameters.water.scaledForBalancedMode())
        case .staticOnly:
            break
        }
    }

    private func updateDebugCypressSway() {
        let key = "debugCypressSway"
        cypressImageView.layer.removeAnimation(forKey: key)

        guard tuning.debugAnimationsEnabled else { return }

        let sway = CABasicAnimation(keyPath: "transform.translation.x")
        sway.fromValue = -10
        sway.toValue = 10
        sway.duration = tuning.animationDuration(7.0)
        sway.autoreverses = true
        sway.repeatCount = .infinity
        sway.isAdditive = true
        sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        cypressImageView.layer.add(sway, forKey: key)
    }

    @objc private func handleSystemStateChanged() {
        updateForCurrentSystemState()
    }

    private func makeParticleImage() -> UIImage {
        let size = CGSize(width: 10, height: 10)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let cgContext = context.cgContext
            cgContext.setFillColor(UIColor(red: 1.0, green: 0.84, blue: 0.42, alpha: 0.9).cgColor)
            cgContext.fillEllipse(in: rect)
        }
    }
}

private func AVMakeRect(aspectRatio: CGSize, insideRect boundingRect: CGRect) -> CGRect {
    guard aspectRatio.width > 0, aspectRatio.height > 0, boundingRect.width > 0, boundingRect.height > 0 else {
        return boundingRect
    }

    let scale = max(boundingRect.width / aspectRatio.width, boundingRect.height / aspectRatio.height)
    let size = CGSize(width: aspectRatio.width * scale, height: aspectRatio.height * scale)
    return CGRect(
        x: boundingRect.midX - size.width / 2,
        y: boundingRect.midY - size.height / 2,
        width: size.width,
        height: size.height
    )
}
