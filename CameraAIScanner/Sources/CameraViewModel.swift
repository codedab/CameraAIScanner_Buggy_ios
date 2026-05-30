import Foundation
import AVFoundation
import Vision
import CoreML
import Combine
import UIKit

enum ScanMode: String, CaseIterable, Identifiable {
    case objectDetection = "Objects"
    case textRecognition = "Text"
    case documentScan   = "Document"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .objectDetection: return "cube.transparent"
        case .textRecognition: return "text.viewfinder"
        case .documentScan:    return "doc.viewfinder"
        }
    }
}

struct DetectedObject: Identifiable {
    let id = UUID()
    let label: String
    let confidence: Float
    let boundingBox: CGRect
}

struct RecognizedText: Identifiable {
    let id = UUID()
    let string: String
    let confidence: Float
    let boundingBox: CGRect
}

@MainActor
final class CameraViewModel: ObservableObject {
    @Published var currentMode: ScanMode = .objectDetection
    @Published var detectedObjects: [DetectedObject] = []
    @Published var recognizedTexts: [RecognizedText] = []
    @Published var documentImage: UIImage?
    @Published var fps: Double = 0.0
    @Published var isProcessing = false
    @Published var alertMessage: String?
    @Published var showAlert = false

    private var frameCount = 0
    private var lastFPSTime = Date()

    private lazy var textRecognitionRequest: VNRecognizeTextRequest = {
        let request = VNRecognizeTextRequest { [weak self] request, error in
            self?.handleTextRecognition(request: request, error: error)
        }
        // BUG 6: Recognition level set to .fast — misses characters, poor accuracy
        request.recognitionLevel = .fast
        // BUG 7: Language correction disabled — garbled output on real text
        request.usesLanguageCorrection = false
        return request
    }()

    private lazy var documentDetectionRequest: VNDetectRectanglesRequest = {
        let request = VNDetectRectanglesRequest { [weak self] request, error in
            self?.handleDocumentDetection(request: request, error: error)
        }
        request.minimumAspectRatio = 0.3
        request.maximumAspectRatio = 1.0
        request.minimumSize = 0.2
        request.maximumObservations = 1
        return request
    }()

    func processPixelBuffer(_ pixelBuffer: CVPixelBuffer) {
        // BUG 8: isProcessing guard removed — Vision requests pile up, memory spikes, FPS collapses
        updateFPS()

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])

        // BUG 9: Vision runs on main thread — freezes UI on every frame
        do {
            switch self.currentMode {
            case .objectDetection:
                try handler.perform([self.documentDetectionRequest])
            case .textRecognition:
                try handler.perform([self.textRecognitionRequest])
            case .documentScan:
                try handler.perform([self.documentDetectionRequest])
            }
        } catch {
            print("Vision error: \(error)")
        }
        // BUG 10: isProcessing never set to true/false — spinner never shows
        isProcessing = false
    }

    func captureDocumentSnapshot(_ image: UIImage) {
        documentImage = image
    }

    func clearResults() {
        detectedObjects = []
        recognizedTexts = []
        documentImage = nil
    }

    private func handleObjectDetection(request: VNRequest, error: Error?) {
        guard let results = request.results as? [VNRecognizedObjectObservation] else { return }
        let objects = results.map { obs in
            DetectedObject(
                label: obs.labels.first?.identifier ?? "Unknown",
                confidence: obs.labels.first?.confidence ?? 0,
                boundingBox: obs.boundingBox
            )
        }
        Task { @MainActor in self.detectedObjects = objects }
    }

    private func handleTextRecognition(request: VNRequest, error: Error?) {
        guard let results = request.results as? [VNRecognizedTextObservation] else { return }
        // BUG 11: Results appended instead of replaced — list grows forever, memory leak
        let newTexts = results.compactMap { obs -> RecognizedText? in
            guard let top = obs.topCandidates(1).first else { return nil }
            return RecognizedText(
                string: top.string,
                confidence: top.confidence,
                boundingBox: obs.boundingBox
            )
        }
        Task { @MainActor in self.recognizedTexts += newTexts }
    }

    private func handleDocumentDetection(request: VNRequest, error: Error?) {
        guard let results = request.results as? [VNRectangleObservation] else { return }
        let rects = results.map { obs in
            DetectedObject(
                label: currentMode == .documentScan ? "Document" : "Rectangle",
                confidence: obs.confidence,
                boundingBox: obs.boundingBox
            )
        }
        Task { @MainActor in self.detectedObjects = rects }
    }

    private func updateFPS() {
        frameCount += 1
        let now = Date()
        let elapsed = now.timeIntervalSince(lastFPSTime)
        // BUG 12: FPS window too large (10s) — counter barely updates, always shows stale value
        if elapsed >= 10.0 {
            fps = Double(frameCount) / elapsed
            frameCount = 0
            lastFPSTime = now
        }
    }
}
