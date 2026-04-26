import Foundation
import AVFoundation
import Vision
import Combine

// Camera-based "presence gate" — character only reacts when the user is
// in frame. Camera is OFF by default; only starts when user toggles
// `cameraGateEnabled` in Settings. Frames are processed locally via
// Vision's face-rectangle detector — never recorded, never sent.
//
// Throttled to ~5 fps to keep CPU and battery cost negligible. Uses
// hysteresis so brief face occlusions don't immediately flip the gate.
final class FaceDetector: NSObject, ObservableObject {

    /// True when a face has been seen in the last `forgetAfter` seconds.
    @Published var hasFace: Bool = false
    /// True when the camera session is actively running.
    @Published var isRunning: Bool = false

    /// Exposed so the Settings sheet can show a live preview thumbnail.
    let session = AVCaptureSession()
    /// Last detected face bounding box, in normalized coordinates.
    @Published var faceRect: CGRect? = nil

    private let queue = DispatchQueue(label: "ai.smallest.slaptalk.face")
    private let request = VNDetectFaceRectanglesRequest()
    private var lastProcessed: Date = .distantPast
    private var lastFaceAt:    Date = .distantPast

    private let processInterval: TimeInterval = 0.2   // 5 fps
    private let forgetAfter:     TimeInterval = 4.0   // grace window

    func start() {
        guard !session.isRunning else { return }
        // Permission status — guides the user if it's denied
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        Log.app.log("[face] start requested. permission status raw=\(status.rawValue)")
        switch status {
        case .authorized:
            queue.async { [weak self] in self?.configureAndStart() }
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] ok in
                Log.app.log("[face] permission prompt result: \(ok)")
                if ok { self?.queue.async { self?.configureAndStart() } }
            }
        case .denied, .restricted:
            Log.app.log("[face] camera permission denied — open System Settings → Privacy → Camera")
        @unknown default:
            Log.app.log("[face] unknown permission state")
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
            DispatchQueue.main.async {
                self.isRunning = false
                self.hasFace = false
            }
        }
    }

    private func configureAndStart() {
        session.beginConfiguration()
        session.sessionPreset = .low

        // Inputs
        if session.inputs.isEmpty {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                       for: .video, position: .front)
                ?? AVCaptureDevice.default(for: .video) else {
                    Log.app.log("[face] no camera available")
                    session.commitConfiguration()
                    return
            }
            do {
                let input = try AVCaptureDeviceInput(device: device)
                if session.canAddInput(input) { session.addInput(input) }
            } catch {
                Log.app.log("[face] input error: \(error.localizedDescription)")
                session.commitConfiguration()
                return
            }
        }

        // Outputs
        if session.outputs.isEmpty {
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.setSampleBufferDelegate(self, queue: queue)
            if session.canAddOutput(output) { session.addOutput(output) }
        }

        session.commitConfiguration()
        session.startRunning()
        DispatchQueue.main.async { self.isRunning = true }
        Log.app.log("[face] camera started")
    }
}

// MARK: - Frame processing

extension FaceDetector: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(lastProcessed) >= processInterval else { return }
        lastProcessed = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return
        }
        let faces = (request.results as? [VNFaceObservation]) ?? []
        let saw = !faces.isEmpty
        if saw { lastFaceAt = now }
        let stillRecent = now.timeIntervalSince(lastFaceAt) < forgetAfter
        let newHasFace = saw || stillRecent
        let newRect = faces.first?.boundingBox
        DispatchQueue.main.async {
            if newHasFace != self.hasFace {
                self.hasFace = newHasFace
                Log.app.log("[face] gate \(newHasFace ? "open" : "closed")")
            }
            self.faceRect = newRect
        }
    }
}

// MARK: - SwiftUI live preview

import SwiftUI
import AppKit

/// Live camera preview wrapped for SwiftUI. Mirrored horizontally so it
/// feels like a mirror, not a back-camera shot.
struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer = CALayer()
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        // Mirror horizontally so user sees themselves like a mirror
        preview.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1))
        view.layer?.addSublayer(preview)
        context.coordinator.preview = preview
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            context.coordinator.preview?.frame = nsView.bounds
        }
    }

    func makeCoordinator() -> Coord { Coord() }

    final class Coord {
        var preview: AVCaptureVideoPreviewLayer?
    }
}
