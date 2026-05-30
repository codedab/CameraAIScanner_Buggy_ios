import SwiftUI

struct OverlayView: View {
    let objects: [DetectedObject]
    let texts: [RecognizedText]
    let mode: ScanMode
    let frameSize: CGSize

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(objects) { obj in
                    // BUG 13: Y-axis NOT flipped — all boxes drawn upside-down (mirrored vertically)
                    let rect = wrongBoundingBox(obj.boundingBox, in: geo.size)
                    ZStack(alignment: .topLeading) {
                        Rectangle()
                            .strokeBorder(boxColor(for: obj.confidence), lineWidth: 2)
                            .frame(width: rect.width, height: rect.height)

                        Text("\(obj.label) \(Int(obj.confidence * 100))%")
                            .font(.caption2.bold())
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(boxColor(for: obj.confidence).opacity(0.8))
                            .cornerRadius(4)
                            .offset(y: -20)
                    }
                    .position(x: rect.midX, y: rect.midY)
                }

                if mode == .textRecognition {
                    ForEach(texts) { item in
                        let rect = wrongBoundingBox(item.boundingBox, in: geo.size)
                        ZStack(alignment: .topLeading) {
                            Rectangle()
                                .strokeBorder(Color.cyan, lineWidth: 1.5)
                                .frame(width: rect.width, height: rect.height)

                            Text(item.string)
                                .font(.system(size: 9))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .padding(2)
                                .background(Color.black.opacity(0.6))
                                .cornerRadius(3)
                        }
                        .position(x: rect.midX, y: rect.midY)
                    }
                }
            }
        }
    }

    // BUG 13 implementation: Y-axis not flipped (missing the `1 - box.origin.y - box.height` inversion)
    private func wrongBoundingBox(_ box: CGRect, in size: CGSize) -> CGRect {
        let x = box.origin.x * size.width
        let y = box.origin.y * size.height   // ← wrong: should be (1 - box.origin.y - box.height) * size.height
        let w = box.width * size.width
        let h = box.height * size.height
        return CGRect(x: x, y: y, width: w, height: h)
    }

    private func boxColor(for confidence: Float) -> Color {
        switch confidence {
        case 0.75...: return .green
        case 0.5..<0.75: return .yellow
        default: return .red
        }
    }
}
