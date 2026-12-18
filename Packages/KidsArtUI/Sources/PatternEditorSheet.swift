import CanvasEngine
import KidsArtCore
import SwiftUI

/// Interactive 16x16 seamless bitmap Pattern Editor for Paint Can, Shapes, and Pattern Text.
public struct PatternEditorSheet: View {
    public let session: CanvasSession
    @Environment(\.dismiss) private var dismiss

    @State private var rows: [UInt16]
    @State private var patternName: String
    @State private var isErasing: Bool = false
    @State private var showDeleteConfirm: Bool = false
    private let existingCustomID: String?

    public init(session: CanvasSession, initialPattern: Pattern16x16? = nil) {
        self.session = session
        if let existing = initialPattern {
            _rows = State(initialValue: existing.rows)
            if !session.patternLibrary.isBuiltIn(id: existing.id) {
                self.existingCustomID = existing.id
                _patternName = State(initialValue: existing.name)
            } else {
                self.existingCustomID = nil
                _patternName = State(initialValue: "\(existing.name) Copy")
            }
        } else {
            self.existingCustomID = nil
            _rows = State(initialValue: [UInt16](repeating: 0, count: 16))
            _patternName = State(initialValue: "My Pattern")
        }
    }

    private var draftPattern: Pattern16x16 {
        Pattern16x16(
            id: "custom-pattern-\(patternName)",
            name: patternName.isEmpty ? "My Pattern" : patternName,
            rows: rows
        )
    }

    public var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("16×16 Pattern Editor")
                    .font(.title2.bold())
                Spacer()
                TextField("Pattern Name", text: $patternName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 190)
            }

            HStack(alignment: .top, spacing: 20) {
                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let cell = side / 16.0
                    Canvas { context, _ in
                        let fg = session.activeColor.swiftUIColor
                        for y in 0..<16 {
                            for x in 0..<16 {
                                let rect = CGRect(x: Double(x) * cell, y: Double(y) * cell, width: cell, height: cell)
                                let bit = (rows[y] >> (15 - x)) & 1
                                context.fill(Path(rect), with: .color(bit == 1 ? fg : .white))
                                context.stroke(Path(rect), with: .color(.gray.opacity(0.28)), lineWidth: 0.75)
                            }
                        }
                    }
                    .frame(width: side, height: side)
                    .overlay(Rectangle().strokeBorder(Color.primary.opacity(0.35), lineWidth: 1.5))
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let gx = Int(value.location.x / cell)
                                let gy = Int(value.location.y / cell)
                                guard gx >= 0, gy >= 0, gx < 16, gy < 16 else { return }
                                let mask: UInt16 = 1 << (15 - gx)
                                if isErasing {
                                    rows[gy] &= ~mask
                                } else {
                                    rows[gy] |= mask
                                }
                            }
                    )
                }
                .frame(width: 320, height: 320)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Tiled Live Preview")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    // 3x3 tiled preview
                    VStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { _ in
                            HStack(spacing: 0) {
                                ForEach(0..<3, id: \.self) { _ in
                                    PatternThumbnailView(pattern: draftPattern, foreground: session.activeColor)
                                        .frame(width: 36, height: 36)
                                }
                            }
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.25), lineWidth: 1))

                    HStack(spacing: 8) {
                        Button {
                            isErasing = false
                        } label: {
                            Label("Draw", systemImage: "pencil")
                        }
                        .buttonStyle(.bordered)
                        .tint(isErasing ? .secondary : .accentColor)

                        Button {
                            isErasing = true
                        } label: {
                            Label("Erase", systemImage: "eraser")
                        }
                        .buttonStyle(.bordered)
                        .tint(isErasing ? .accentColor : .secondary)
                    }

                    HStack(spacing: 6) {
                        Button {
                            rows = rows.map { ~$0 }
                        } label: {
                            Label("Invert", systemImage: "circle.lefthalf.filled")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button {
                            rows = rows.map { row in
                                var reversed: UInt16 = 0
                                for bit in 0..<16 {
                                    if (row >> bit) & 1 == 1 {
                                        reversed |= 1 << (15 - bit)
                                    }
                                }
                                return reversed
                            }
                        } label: {
                            Label("Flip", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    HStack(spacing: 6) {
                        Button {
                            rows = rows.map { ($0 >> 1) | ($0 << 15) }
                        } label: {
                            Label("Shift →", systemImage: "arrow.right")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("Tile-shift pattern 1px right")

                        Button {
                            if let last = rows.last {
                                rows = [last] + rows.dropLast()
                            }
                        } label: {
                            Label("Shift ↓", systemImage: "arrow.down")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("Tile-shift pattern 1px down")
                    }

                    Button(role: .destructive) {
                        rows = [UInt16](repeating: 0, count: 16)
                    } label: {
                        Label("Clear Grid", systemImage: "eraser.line.dashed")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Spacer()
                }
                .frame(width: 170)
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                if existingCustomID != nil {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Delete Pattern", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                Button("Save Pattern") {
                    let trimmed = patternName.trimmingCharacters(in: .whitespacesAndNewlines)
                    let saved = Pattern16x16(
                        id: existingCustomID ?? "custom-pat-\(UUID().uuidString)",
                        name: trimmed.isEmpty ? "My Pattern" : trimmed,
                        rows: rows
                    )
                    session.patternLibrary.saveCustomPattern(saved)
                    session.activePattern = saved
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 555, height: 465)
        .confirmationDialog(
            "Delete \"\(patternName.isEmpty ? "this custom pattern" : patternName)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Pattern", role: .destructive) {
                if let customID = existingCustomID {
                    session.patternLibrary.deleteCustomPattern(id: customID)
                    if session.activePattern.id == customID, let first = session.patternLibrary.patterns.first {
                        session.activePattern = first
                    }
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the custom pattern from your Paint Can & Shapes tray.")
        }
    }
}
