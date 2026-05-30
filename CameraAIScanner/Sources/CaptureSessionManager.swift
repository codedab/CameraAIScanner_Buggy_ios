import AVFoundation
import UIKit

protocol CaptureSessionDelegate: AnyObject {
    func captureSession(_ session: CaptureSessionManager, didOutput pixelBuffer: CVPixelBuffer)
    func captureSession(_ session: CaptureSessionManager, didCapture image: UIImage)
}

final class CaptureSessionManager: NSObject {
    let captureSession = AVCaptureSession()
    weak var delegate: CaptureSessionDelegate?
    private(set) var isRunning = false

    private let videoOutput = AVCaptureVideoDataOutput()
    private let photoOutput = AVCapturePhotoOutput()
    // BUG 1: Session queue missing QoS — runs at default background priority, kills FPS
    private let sessionQueue = DispatchQueue(label: "com.cameraai.sessionQueue")

    func configure() {
        sessionQueue.async { [weak self] in
            self?.setupSession()
        }
    }

    private func setupSession() {
        captureSession.beginConfiguration()
        // BUG 2: Using lowest quality preset — 192x144 instead of 720p, gutting ML accuracy
        captureSession.sessionPreset = .low

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: device),
            captureSession.canAddInput(input)
        else {
            captureSession.commitConfiguration()
            return
        }
        captureSession.addInput(input)

        // BUG 3: Frame rate NOT locked — device picks whatever it wants (often 15 FPS in low light)
        // Missing: device.activeVideoMinFrameDuration / activeVideoMaxFrameDuration = CMTime(value:1, timescale:30)

        videoOutput.setSampleBufferDelegate(self, queue: sessionQueue)
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        // BUG 4: Late frames are NOT discarded — Vision queue backs up, FPS tanks under load
        videoOutput.alwaysDiscardsLateVideoFrames = false

        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }
        if captureSession.canAddOutput(photoOutput) {
            captureSession.addOutput(photoOutput)
        }

        captureSession.commitConfiguration()
    }

    func start() {
        // BUG 5: start() called on main thread — blocks UI during session startup
        captureSession.startRunning()
        isRunning = captureSession.isRunning
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.isRunning else { return }
            self.captureSession.stopRunning()
            self.isRunning = false
        }
    }

    func capturePhoto() {
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }
}

extension CaptureSessionManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        delegate?.captureSession(self, didOutput: pixelBuffer)
    }
}

extension CaptureSessionManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        guard
            error == nil,
            let data = photo.fileDataRepresentation(),
            let image = UIImage(data: data)
        else { return }
        delegate?.captureSession(self, didCapture: image)
    }
}
