import CanvasEngine
import KidsArtCore
import SwiftUI

/// Theatrical full-canvas clearing animation overlay (Dynamite, Black Hole, Countdown, Broom, Curtains).
public struct BigEraserOverlayView: View {
    public let type: BigEraserType
    public let onComplete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double = 0

    public init(type: BigEraserType, onComplete: @escaping () -> Void) {
        self.type = type
        self.onComplete = onComplete
    }

    public var body: some View {
        GeometryReader { geo in
            ZStack {
                if reduceMotion {
                    Color.white.opacity(progress)
                    Text("\(type.emoji) Clearing Canvas…")
                        .font(.title.bold())
                        .padding(16)
                        .background(.ultraThickMaterial, in: Capsule())
                } else {
                    effectCanvas(size: geo.size)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
        .task(id: type) {
            progress = 0
            let duration: Double = reduceMotion ? 0.45 : 1.25
            withAnimation(.easeInOut(duration: duration)) {
                progress = 1.0
            }
            try? await Task.sleep(for: .milliseconds(Int(duration * 1000) + 60))
            onComplete()
        }
    }

    @ViewBuilder
    private func effectCanvas(size: CGSize) -> some View {
        switch type {
        case .firecracker:
            let maxR = hypot(size.width, size.height) * 0.75
            ZStack {
                Color.white.opacity(max(0, (progress - 0.55) / 0.45))
                ForEach(0..<5, id: \.self) { ring in
                    let ringProgress = max(0, min(1, progress * 1.4 - Double(ring) * 0.14))
                    Circle()
                        .strokeBorder(
                            ring % 2 == 0 ? Color.black : Color.orange,
                            lineWidth: max(4, 28 * (1 - ringProgress * 0.6))
                        )
                        .frame(width: maxR * 2 * ringProgress, height: maxR * 2 * ringProgress)
                        .opacity(1.0 - ringProgress * 0.6)
                }
                Text("💥 BOOM! 💥")
                    .font(.system(size: 54, weight: .black, design: .rounded))
                    .foregroundStyle(.red)
                    .scaleEffect(0.5 + progress * 1.1)
                    .opacity(progress < 0.85 ? 1 : (1 - progress) * 6)
            }

        case .blackHole:
            let maxD = hypot(size.width, size.height) * 1.2
            ZStack {
                Color.white.opacity(max(0, (progress - 0.72) / 0.28))
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.black, .purple, .indigo, .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: max(20, maxD * 0.5 * sin(progress * Double.pi))
                        )
                    )
                    .frame(width: maxD * sin(progress * Double.pi), height: maxD * sin(progress * Double.pi))
                    .rotationEffect(.degrees(progress * 540))
            }

        case .countdown:
            let countLabel = progress < 0.30 ? "3" : (progress < 0.60 ? "2" : (progress < 0.85 ? "1" : "🚀"))
            ZStack {
                Color.white.opacity(progress * 0.92)
                Text(countLabel)
                    .font(.system(size: 160, weight: .black, design: .rounded))
                    .foregroundStyle(progress < 0.3 ? .red : (progress < 0.6 ? .orange : .blue))
                    .scaleEffect(0.75 + 0.4 * sin(progress * Double.pi * 3))
            }

        case .giantBroom:
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(Color.white)
                    .frame(width: size.width * progress)
                Text("🧹")
                    .font(.system(size: 96))
                    .offset(x: size.width * progress - 48)
            }

        case .curtainDrop:
            ZStack {
                Color.white.opacity(progress > 0.5 ? 1 : 0)
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(LinearGradient(colors: [.red, Color(red: 0.55, green: 0, blue: 0.08)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: size.width * 0.52 * sin(progress * Double.pi))
                    Spacer(minLength: 0)
                    Rectangle()
                        .fill(LinearGradient(colors: [Color(red: 0.55, green: 0, blue: 0.08), .red], startPoint: .leading, endPoint: .trailing))
                        .frame(width: size.width * 0.52 * sin(progress * Double.pi))
                }
            }
        }
    }
}
