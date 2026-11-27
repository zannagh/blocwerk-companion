import simd

/// The scripted walk of the mock scan: deterministic, so the same time always gives the same
/// pose. Smooth start and end of every leg, like a person moving the phone.
struct MockCameraPath: Sendable {
    let legs: [PathLeg]
    let framesPerSecond: Double

    var duration: Double {
        legs.reduce(0) { $0 + $1.duration }
    }

    var frameCount: Int {
        Int(duration * framesPerSecond)
    }

    func time(ofFrame index: Int) -> Double {
        Double(index) / framesPerSecond
    }

    /// The pose ARKit reports for an upright phone: the sensor lies sideways, so its x axis
    /// points down the screen and its y axis to the right. The image stays landscape.
    static func sensorPose(_ upright: simd_float4x4) -> simd_float4x4 {
        upright * simd_float4x4(simd_quatf(angle: -.pi / 2, axis: [0, 0, 1]))
    }

    /// Camera-to-world at `time` seconds for an upright view (the screen); clamped to the path.
    func pose(at time: Double) -> simd_float4x4 {
        var remaining = max(time, 0)
        for leg in legs {
            if remaining <= leg.duration {
                return pose(in: leg, fraction: Float(remaining / leg.duration))
            }
            remaining -= leg.duration
        }
        return pose(in: legs[legs.count - 1], fraction: 1)
    }

    private func pose(in leg: PathLeg, fraction: Float) -> simd_float4x4 {
        let eased = fraction * fraction * (3 - 2 * fraction)
        let position = simd_mix(leg.from, leg.to, SIMD3(repeating: eased))
        let target = simd_mix(leg.lookFrom, leg.lookTo, SIMD3(repeating: eased))
        return CameraPose.lookAt(from: position, to: target)
    }
}
