//
//  MetalDistortionView.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import Metal
import MetalKit
import UIKit

final class MetalDistortionView: MTKView {
    enum Effect {
        case skyFlow
        case waterRipple

        var fragmentFunctionName: String {
            switch self {
            case .skyFlow:
                return "skyFlowFragment"
            case .waterRipple:
                return "waterRippleFragment"
            }
        }
    }

    struct Parameters {
        var strength: Float
        var speed: Float
        var scale: Float
        var opacity: Float
        var frequency: Float
        var amplitude: Float
        var twirl0: SIMD4<Float> = .zero
        var twirl1: SIMD4<Float> = .zero
        var twirl2: SIMD4<Float> = .zero
        var twirlStrength: Float = 0
        var vortexTightness: Float = 1.8
        var vortexPull: Float = 0.035

        var twirls: [SIMD4<Float>] {
            [twirl0, twirl1, twirl2]
        }

        static let sky = Parameters(
            strength: 0.026,
            speed: 0.034,
            scale: 2.2,
            opacity: 0.60,
            frequency: 0,
            amplitude: 0,
            twirl0: Self.twirl(pixelX: 310, pixelY: 520, radius: 210, period: 70, direction: 1),
            twirl1: Self.twirl(pixelX: 555, pixelY: 575, radius: 170, period: 80, direction: -1),
            twirl2: Self.twirl(pixelX: 730, pixelY: 245, radius: 155, period: 55, direction: 1),
            twirlStrength: 1,
            vortexTightness: 2.15,
            vortexPull: 0.045
        )

        static let water = Parameters(
            strength: 0,
            speed: 0.62,
            scale: 0,
            opacity: 0.52,
            frequency: 48,
            amplitude: 0.012
        )

        private static func twirl(pixelX: Float, pixelY: Float, radius: Float, period: Float, direction: Float) -> SIMD4<Float> {
            SIMD4<Float>(
                pixelX / 941,
                pixelY / 1672,
                radius / 1672,
                direction * 2 * .pi / period
            )
        }

        func scaledForBalancedMode() -> Parameters {
            Parameters(
                strength: strength * 0.55,
                speed: speed * 0.65,
                scale: scale,
                opacity: opacity * 0.75,
                frequency: frequency,
                amplitude: amplitude * 0.6,
                twirl0: twirl0,
                twirl1: twirl1,
                twirl2: twirl2,
                twirlStrength: twirlStrength * 0.65,
                vortexTightness: vortexTightness,
                vortexPull: vortexPull * 0.75
            )
        }
    }

    private struct FlowUniforms {
        var twirl0: SIMD4<Float>
        var twirl1: SIMD4<Float>
        var twirl2: SIMD4<Float>
        var time: Float
        var strength: Float
        var speed: Float
        var scale: Float
        var opacity: Float
        var frequency: Float
        var amplitude: Float
        var twirlStrength: Float
        var vortexTightness: Float
        var vortexPull: Float
        var aspectRatio: Float
        var padding: Float = 0
    }

    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private let sourceTexture: MTLTexture
    private let maskTexture: MTLTexture
    private let noiseTexture: MTLTexture
    private let startTime = CACurrentMediaTime()

    var parameters: Parameters
    var timeScale: Float = 1

    init?(
        effect: Effect,
        sourceImageName: String,
        maskImageName: String,
        noiseImageName: String,
        parameters: Parameters
    ) {
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "fullscreenVertex"),
              let fragmentFunction = library.makeFunction(name: effect.fragmentFunctionName) else {
            return nil
        }

        let textureLoader = MTKTextureLoader(device: device)
        do {
            self.sourceTexture = try textureLoader.newTexture(name: sourceImageName, scaleFactor: 1, bundle: Bundle.main)
            self.maskTexture = try textureLoader.newTexture(name: maskImageName, scaleFactor: 1, bundle: Bundle.main)
            self.noiseTexture = try textureLoader.newTexture(name: noiseImageName, scaleFactor: 1, bundle: Bundle.main)
        } catch {
            print("texture name \(sourceImageName) \(maskImageName) \(noiseImageName) load failed \(error) ")
            return nil
        }

        self.commandQueue = commandQueue
        self.parameters = parameters

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
        descriptor.colorAttachments[0].isBlendingEnabled = false

        do {
            self.pipelineState = try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            return nil
        }

        super.init(frame: .zero, device: device)

        framebufferOnly = false
        colorPixelFormat = .bgra8Unorm
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        backgroundColor = .clear
        isOpaque = false
        enableSetNeedsDisplay = false
        preferredFramesPerSecond = 30
        delegate = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

extension MetalDistortionView: MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = currentDrawable,
              let renderPassDescriptor = currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }

        var uniforms = FlowUniforms(
            twirl0: parameters.twirl0,
            twirl1: parameters.twirl1,
            twirl2: parameters.twirl2,
            time: Float(CACurrentMediaTime() - startTime) * timeScale,
            strength: parameters.strength,
            speed: parameters.speed,
            scale: parameters.scale,
            opacity: parameters.opacity,
            frequency: parameters.frequency,
            amplitude: parameters.amplitude,
            twirlStrength: parameters.twirlStrength,
            vortexTightness: parameters.vortexTightness,
            vortexPull: parameters.vortexPull,
            aspectRatio: 941 / 1672
        )

        encoder.setRenderPipelineState(pipelineState)
        encoder.setFragmentTexture(sourceTexture, index: 0)
        encoder.setFragmentTexture(maskTexture, index: 1)
        encoder.setFragmentTexture(noiseTexture, index: 2)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<FlowUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
