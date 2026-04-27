//
//  OneClockTests.swift
//  OneClockTests
//
//  Created by piase on 2026/4/25.
//

import Foundation
import Testing
import UIKit
@testable import OneClock

struct OneClockTests {

    @Test func dynamicBackgroundModePrioritizesAccessibilityAndPowerConstraints() {
        #expect(isStaticOnly(DynamicBackgroundModeResolver.resolve(
            reduceMotionEnabled: true,
            lowPowerModeEnabled: false,
            thermalState: .nominal
        )))

        #expect(isBalanced(DynamicBackgroundModeResolver.resolve(
            reduceMotionEnabled: false,
            lowPowerModeEnabled: true,
            thermalState: .nominal
        )))

        #expect(isStaticOnly(DynamicBackgroundModeResolver.resolve(
            reduceMotionEnabled: false,
            lowPowerModeEnabled: false,
            thermalState: .serious
        )))

        #expect(isFull(DynamicBackgroundModeResolver.resolve(
            reduceMotionEnabled: false,
            lowPowerModeEnabled: false,
            thermalState: .fair
        )))
    }

    @Test func dynamicBackgroundTuningUsesDebugMultiplierWhenEnabled() {
        let tuning = DynamicBackgroundTuning(debugAnimationsEnabled: true)

        #expect(tuning.metalTimeScale == 10)
        #expect(tuning.visualMotionScale == 8)
        #expect(tuning.animationDuration(8) == 0.8)
        #expect(tuning.particleBirthRate(0.75) == 1.5)
    }

    @Test func dynamicBackgroundTuningCanBeOverriddenByEnvironment() {
        let tuning = DynamicBackgroundTuning(
            debugAnimationsEnabled: false,
            environment: [
                "ONECLOCK_ANIMATION_SPEED": "4",
                "ONECLOCK_DEBUG_ANIMATIONS": "1"
            ]
        )

        #expect(tuning.metalTimeScale == 4)
        #expect(tuning.visualMotionScale == 8)
        #expect(tuning.animationDuration(24) == 6)
        #expect(tuning.particleBirthRate(0.25) == 0.5)
    }

    @Test func dynamicBackgroundTuningAmplifiesMetalParametersInDebugMode() {
        let tuning = DynamicBackgroundTuning(debugAnimationsEnabled: true)
        let sky = tuning.metalParameters(MetalDistortionView.Parameters.sky)
        let water = tuning.metalParameters(MetalDistortionView.Parameters.water)

        #expect(sky.strength > MetalDistortionView.Parameters.sky.strength)
        #expect(sky.opacity > MetalDistortionView.Parameters.sky.opacity)
        #expect(water.amplitude > MetalDistortionView.Parameters.water.amplitude)
        #expect(water.opacity > MetalDistortionView.Parameters.water.opacity)
    }

    @Test func defaultMetalParametersStayVisiblyAnimated() {
        #expect(MetalDistortionView.Parameters.sky.strength >= 0.02)
        #expect(MetalDistortionView.Parameters.sky.opacity >= 0.55)
        #expect(MetalDistortionView.Parameters.water.amplitude >= 0.01)
        #expect(MetalDistortionView.Parameters.water.opacity >= 0.48)
    }

    @Test func skyTwirlDefaultsTargetThreeSlowMainWhirls() {
        let sky = MetalDistortionView.Parameters.sky
        let activeTwirls = sky.twirls.filter { $0.z > 0 && $0.w != 0 }

        #expect(sky.twirlStrength > 0)
        #expect(activeTwirls.count == 3)
        assertTwirl(activeTwirls[0], pixelX: 310, pixelY: 520, radius: 210, period: 70, direction: 1)
        assertTwirl(activeTwirls[1], pixelX: 555, pixelY: 575, radius: 170, period: 80, direction: -1)
        assertTwirl(activeTwirls[2], pixelX: 730, pixelY: 245, radius: 155, period: 55, direction: 1)

        let fastestSubtleSpeed = (2 * Float.pi) / 45
        #expect(activeTwirls.allSatisfy { abs($0.w) < fastestSubtleSpeed })
    }

    @Test func waterDoesNotEnableSkyTwirl() {
        let water = MetalDistortionView.Parameters.water

        #expect(water.twirlStrength == 0)
        #expect(water.twirls.allSatisfy { $0.z == 0 && $0.w == 0 })
    }

    @Test func metalNoiseAssetsUseRGBColorSpace() throws {
        for assetName in ["noise_flow_01", "noise_flow_02"] {
            let image = try #require(UIImage(named: assetName))
            let colorSpaceModel = try #require(image.cgImage?.colorSpace?.model)

            #expect(colorSpaceModel == .rgb)
        }
    }

    @Test func metalMasksMatchTheirSceneRegions() throws {
        let skyDistribution = try verticalBrightnessDistribution(for: "mask_sky")
        let waterDistribution = try verticalBrightnessDistribution(for: "mask_water")

        #expect(skyDistribution.topHalfMean > skyDistribution.bottomHalfMean)
        #expect(waterDistribution.bottomHalfMean > waterDistribution.topHalfMean)
    }

    @Test func skyMaskFadesBeforeTheWaterline() throws {
        let lowerTransitionMean = try verticalBrightnessMean(for: "mask_sky", startRatio: 0.52, endRatio: 0.62)

        #expect(lowerTransitionMean < 48)
    }

    private func isFull(_ mode: DynamicBackgroundMode) -> Bool {
        if case .full = mode { true } else { false }
    }

    private func isBalanced(_ mode: DynamicBackgroundMode) -> Bool {
        if case .balanced = mode { true } else { false }
    }

    private func isStaticOnly(_ mode: DynamicBackgroundMode) -> Bool {
        if case .staticOnly = mode { true } else { false }
    }

    private func assertTwirl(
        _ twirl: SIMD4<Float>,
        pixelX: Float,
        pixelY: Float,
        radius: Float,
        period: Float,
        direction: Float,
        sourceWidth: Float = 941,
        sourceHeight: Float = 1672
    ) {
        #expect(abs(twirl.x - (pixelX / sourceWidth)) < 0.002)
        #expect(abs(twirl.y - (pixelY / sourceHeight)) < 0.002)
        #expect(abs(twirl.z - (radius / sourceHeight)) < 0.002)
        #expect(abs(twirl.w - (direction * 2 * Float.pi / period)) < 0.0001)
    }

    private func verticalBrightnessDistribution(for assetName: String) throws -> (topHalfMean: Double, bottomHalfMean: Double) {
        let topHalfMean = try verticalBrightnessMean(for: assetName, startRatio: 0, endRatio: 0.5)
        let bottomHalfMean = try verticalBrightnessMean(for: assetName, startRatio: 0.5, endRatio: 1)

        return (topHalfMean, bottomHalfMean)
    }

    private func verticalBrightnessMean(for assetName: String, startRatio: Double, endRatio: Double) throws -> Double {
        let image = try #require(UIImage(named: assetName))
        let cgImage = try #require(image.cgImage)
        let dataProvider = try #require(cgImage.dataProvider)
        let data = try #require(dataProvider.data)
        let bytes = CFDataGetBytePtr(data)
        let bytesPerPixel = cgImage.bitsPerPixel / 8
        let bytesPerRow = cgImage.bytesPerRow
        let startY = Int(Double(cgImage.height) * startRatio)
        let endY = Int(Double(cgImage.height) * endRatio)
        var total = 0

        for y in startY..<endY {
            for x in 0..<cgImage.width {
                let offset = (y * bytesPerRow) + (x * bytesPerPixel)
                total += Int(bytes?[offset] ?? 0)
            }
        }

        return Double(total) / Double(cgImage.width * (endY - startY))
    }

}
