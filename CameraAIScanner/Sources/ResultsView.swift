import SwiftUI

struct ResultsView: View {
    @EnvironmentObject private var viewModel: CameraViewModel

    var body: some View {
        NavigationView {
            Group {
                switch viewModel.currentMode {
                case .objectDetection:
                    objectsList
                case .textRecognition:
                    textList
                case .documentScan:
                    documentView
                }
            }
            .navigationTitle("Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") { viewModel.clearResults() }
                }
            }
        }
    }

    // MARK: - Sub-views

    private var objectsList: some View {
        List {
            if viewModel.detectedObjects.isEmpty {
                emptyState(icon: "cube.transparent", message: "No objects detected yet.\nPoint the camera at something.")
            } else {
                Section("Detected (\(viewModel.detectedObjects.count))") {
                    ForEach(viewModel.detectedObjects) { obj in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(obj.label)
                                    .font(.headline)
                                Text(String(format: "Confidence: %.1f%%", obj.confidence * 100))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            confidenceBadge(obj.confidence)
                        }
                    }
                }
            }
        }
    }

    private var textList: some View {
        List {
            if viewModel.recognizedTexts.isEmpty {
                emptyState(icon: "text.viewfinder", message: "No text recognized yet.\nPoint the camera at text.")
            } else {
                Section("Recognized Text (\(viewModel.recognizedTexts.count) lines)") {
                    ForEach(viewModel.recognizedTexts) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.string)
                                .font(.body)
                            Text(String(format: "Confidence: %.1f%%", item.confidence * 100))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Full Text") {
                    Text(viewModel.recognizedTexts.map(\.string).joined(separator: "\n"))
                        .font(.body)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private var documentView: some View {
        ScrollView {
            if let image = viewModel.documentImage {
                VStack(spacing: 16) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(12)
                        .shadow(radius: 8)
                        .padding()

                    ShareLink(item: Image(uiImage: image), preview: SharePreview("Scanned Document")) {
                        Label("Share Document", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal)
                }
            } else {
                emptyState(icon: "doc.viewfinder", message: "No document captured yet.\nUse the shutter button to capture.")
                    .padding(.top, 60)
            }
        }
    }

    // MARK: - Helpers

    private func emptyState(icon: String, message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private func confidenceBadge(_ confidence: Float) -> some View {
        let color: Color = confidence > 0.75 ? .green : confidence > 0.5 ? .yellow : .red
        return Text(String(format: "%.0f%%", confidence * 100))
            .font(.caption.bold())
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color, in: Capsule())
    }
}
