import SwiftUI
import AVFoundation

struct CameraView: View {
    @EnvironmentObject private var viewModel: CameraViewModel
    @StateObject private var session = CameraCoordinator()
    @State private var viewSize: CGSize = .zero

    var body: some View {
        ZStack {
            CameraPreviewView(session: session.manager.captureSession)
                .ignoresSafeArea()
                .background(GeometryReader { geo in
                    Color.clear.onAppear { viewSize = geo.size }
                })

            OverlayView(
                objects: viewModel.detectedObjects,
                texts: viewModel.recognizedTexts,
                mode: viewModel.currentMode,
                frameSize: viewSize
            )
            .ignoresSafeArea()

            VStack {
                HStack {
                    Label(String(format: "%.0f FPS", viewModel.fps), systemImage: "speedometer")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())

                    Spacer()

                    if viewModel.isProcessing {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                            .padding(8)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                }
                .padding()

                Spacer()

                VStack(spacing: 16) {
                    Picker("Mode", selection: $viewModel.currentMode) {
                        ForEach(ScanMode.allCases) { mode in
                            Label(mode.rawValue, systemImage: mode.systemImage).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    HStack(spacing: 40) {
                        Button {
                            viewModel.clearResults()
                        } label: {
                            Image(systemName: "trash")
                                .font(.title2)
                                .foregroundColor(.white)
                                .frame(width: 50, height: 50)
                                .background(.ultraThinMaterial, in: Circle())
                        }

                        Button {
                            session.manager.capturePhoto()
                        } label: {
                            ZStack {
                                Circle()
                                    .strokeBorder(.white, lineWidth: 3)
                                    .frame(width: 70, height: 70)
                                Circle()
                                    .fill(.white)
                                    .frame(width: 58, height: 58)
                            }
                        }

                        Spacer().frame(width: 50)
                    }
                    .padding(.bottom, 30)
                }
                .background(.ultraThinMaterial)
            }
        }
        .onAppear {
            session.start(viewModel: viewModel)
        }
        // BUG 14: onDisappear missing — session never stopped, camera stays on after leaving view
        .alert("Error", isPresented: $viewModel.showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
    }
}

@MainActor
final class CameraCoordinator: ObservableObject {
    let manager = CaptureSessionManager()
    private weak var viewModel: CameraViewModel?

    func start(viewModel: CameraViewModel) {
        self.viewModel = viewModel
        manager.delegate = self
        manager.configure()
        manager.start()
    }

    func stop() {
        manager.stop()
    }
}

extension CameraCoordinator: CaptureSessionDelegate {
    nonisolated func captureSession(_ session: CaptureSessionManager, didOutput pixelBuffer: CVPixelBuffer) {
        Task { @MainActor in
            viewModel?.processPixelBuffer(pixelBuffer)
        }
    }

    nonisolated func captureSession(_ session: CaptureSessionManager, didCapture image: UIImage) {
        Task { @MainActor in
            viewModel?.captureDocumentSnapshot(image)
        }
    }
}
