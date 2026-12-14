import AVFoundation
import Vision

final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    enum Event {
        case frame(Reading?, TimeInterval)
        case failure(String)
    }

    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "NanoShrimp.camera", qos: .userInitiated)
    private var send: ((Event) -> Void)?
    private var lastFrame = 0.0
    private let faces = VNDetectFaceRectanglesRequest()
    private let bodies = VNDetectHumanBodyPoseRequest()

    func start(_ callback: @escaping (Event) -> Void) {
        queue.async { [self] in
            send = { event in DispatchQueue.main.async { callback(event) } }
            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device) else {
                send?(.failure("Connect a camera and close other camera apps."))
                return
            }
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: queue)
            session.beginConfiguration()
            if session.canSetSessionPreset(.vga640x480) {
                session.sessionPreset = .vga640x480
            } else if session.canSetSessionPreset(.medium) {
                session.sessionPreset = .medium
            }
            guard session.canAddInput(input) else {
                session.commitConfiguration()
                send?(.failure("Could not open your camera. Try reconnecting it."))
                return
            }
            session.addInput(input)
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                send?(.failure("Could not read video. Try another camera."))
                return
            }
            session.addOutput(output)
            session.commitConfiguration()
            session.startRunning()
            if !session.isRunning {
                send?(.failure("Close other camera apps and try again."))
            }
        }
    }

    func stop() {
        queue.async { [self] in
            send = nil
            session.stopRunning()
            session.inputs.forEach { session.removeInput($0) }
            session.outputs.forEach { session.removeOutput($0) }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        let now = ProcessInfo.processInfo.systemUptime
        guard let send, now - lastFrame >= 0.16 else { return }
        lastFrame = now
        autoreleasepool {
            do {
                let handler = VNImageRequestHandler(cmSampleBuffer: buffer, orientation: .up, options: [:])
                try handler.perform([faces, bodies])
                send(.frame(measure(), now))
            } catch {
                send(.failure("Video analysis stopped. Try restarting the camera."))
            }
        }
    }

    private func measure() -> Reading? {
        let detected = (faces.results ?? []).filter { $0.confidence >= 0.55 && $0.boundingBox.width > 0.08 }
        guard detected.count == 1, let box = detected.first?.boundingBox else { return nil }
        var shoulders: Double?
        if let poses = bodies.results, poses.count == 1,
           let points = try? poses[0].recognizedPoints(.all),
           let left = points[.leftShoulder], let right = points[.rightShoulder],
           min(left.confidence, right.confidence) > 0.45,
           abs((left.location.x + right.location.x) / 2 - box.midX) < box.width {
            let y = (left.location.y + right.location.y) / 2
            if y < box.midY { shoulders = y }
        }
        return Reading(faceY: box.midY, width: box.width, shoulderY: shoulders)
    }
}
