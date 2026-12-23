import CoreMotion
import Foundation

/// Records the IMU at 100 Hz into CSV files: raw gyroscope, accelerometer and magnetometer, and
/// Core Motion's fused device motion. `CMLogItem.timestamp` is on the same clock as
/// `ARFrame.timestamp`; the files count from `origin`, as the frames do. Needs no permission or
/// entitlement. Sensors the device lacks (or the simulator) leave only the header.
///
/// `@unchecked Sendable`: the manager is only started and stopped from the main actor; the
/// handlers run on `queue` and only append to the logs.
final class MotionRecorder: @unchecked Sendable {
    static let interval: TimeInterval = 0.01
    static let files = ["raw/imu-gyro.csv", "raw/imu-accel.csv", "raw/imu-mag.csv", "raw/imu-motion.csv"]

    /// The session time the files count from.
    let origin: TimeInterval

    private let manager = CMMotionManager()
    private let queue = OperationQueue()
    private let gyro: RawLog
    private let accel: RawLog
    private let mag: RawLog
    private let motion: RawLog

    init(directory: URL, origin: TimeInterval) {
        self.origin = origin
        queue.maxConcurrentOperationCount = 1
        queue.qualityOfService = .userInitiated
        gyro = RawLog(directory: directory, name: Self.files[0], header: "t,x,y,z (rad/s, raw)")
        accel = RawLog(directory: directory, name: Self.files[1], header: "t,x,y,z (g, raw, includes gravity)")
        mag = RawLog(directory: directory, name: Self.files[2], header: "t,x,y,z (microtesla, raw, uncalibrated)")
        motion = RawLog(
            directory: directory, name: Self.files[3],
            header: "t,qx,qy,qz,qw,gravityX,gravityY,gravityZ,userAccX,userAccY,userAccZ,"
                + "rotX,rotY,rotZ,magX,magY,magZ,magAccuracy "
                + "(attitude xArbitraryZVertical; g, rad/s, microtesla calibrated; accuracy -1 uncalibrated to 2 high)")
    }

    var logs: [RawLog] {
        [gyro, accel, mag, motion]
    }

    func start() {
        startRawSensors()
        guard manager.isDeviceMotionAvailable else {
            return
        }
        manager.deviceMotionUpdateInterval = Self.interval
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: queue) { [motion, origin] data, _ in
            if let data {
                motion.append(Self.line(data, from: origin))
            }
        }
    }

    /// Stops the sensors and closes the files.
    func stop() {
        manager.stopGyroUpdates()
        manager.stopAccelerometerUpdates()
        manager.stopMagnetometerUpdates()
        manager.stopDeviceMotionUpdates()
        queue.waitUntilAllOperationsAreFinished()
        logs.forEach { $0.close() }
    }

    func flushSoon() {
        logs.forEach { $0.flushSoon() }
    }

    private func startRawSensors() {
        if manager.isGyroAvailable {
            manager.gyroUpdateInterval = Self.interval
            manager.startGyroUpdates(to: queue) { [gyro, origin] data, _ in
                if let data {
                    gyro.append(Self.line(data.timestamp - origin, data.rotationRate.x, data.rotationRate.y, data.rotationRate.z))
                }
            }
        }
        if manager.isAccelerometerAvailable {
            manager.accelerometerUpdateInterval = Self.interval
            manager.startAccelerometerUpdates(to: queue) { [accel, origin] data, _ in
                if let data {
                    accel.append(Self.line(data.timestamp - origin, data.acceleration.x, data.acceleration.y, data.acceleration.z))
                }
            }
        }
        if manager.isMagnetometerAvailable {
            manager.magnetometerUpdateInterval = Self.interval
            manager.startMagnetometerUpdates(to: queue) { [mag, origin] data, _ in
                if let data {
                    mag.append(Self.line(data.timestamp - origin, data.magneticField.x, data.magneticField.y, data.magneticField.z))
                }
            }
        }
    }

    private static func line(_ values: Double...) -> String {
        values.map { "\($0)" }.joined(separator: ",")
    }

    private static func line(_ data: CMDeviceMotion, from origin: TimeInterval) -> String {
        let q = data.attitude.quaternion
        let field = data.magneticField
        return line(
            data.timestamp - origin, q.x, q.y, q.z, q.w,
            data.gravity.x, data.gravity.y, data.gravity.z,
            data.userAcceleration.x, data.userAcceleration.y, data.userAcceleration.z,
            data.rotationRate.x, data.rotationRate.y, data.rotationRate.z,
            field.field.x, field.field.y, field.field.z, Double(field.accuracy.rawValue))
    }
}
