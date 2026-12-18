import CanvasEngine
import KidsArtCore
import StampKit
import SwiftUI

/// Renders a crisp nearest-neighbor preview of any 32x32 StampItem.
public struct StampPreviewView: View {
    public let stamp: StampItem

    public init(stamp: StampItem) {
        self.stamp = stamp
    }

    public var body: some View {
        Canvas { context, size in
            let cellW = size.width / Double(StampItem.gridSize)
            let cellH = size.height / Double(StampItem.gridSize)
            for y in 0..<StampItem.gridSize {
                for x in 0..<StampItem.gridSize {
                    let c = stamp.pixel(x: x, y: y)
                    if c.a > 0 {
                        let rect = CGRect(
                            x: Double(x) * cellW,
                            y: Double(y) * cellH,
                            width: cellW + 0.3,
                            height: cellH + 0.3
                        )
                        context.fill(Path(rect), with: .color(c.swiftUIColor))
                    }
                }
            }
        }
    }
}

/// Interactive 32x32 pixel Stamp Editor modal sheet.
public struct StampEditorSheet: View {
    public let session: CanvasSession
    @Environment(\.dismiss) private var dismiss

    @State private var draftStamp: StampItem
    @State private var stampName: String
    @State private var editorColor: RGBAColor
    @State private var isErasing: Bool = false
    @State private var showDeleteConfirm: Bool = false
    private let existingCustomID: String?

    public init(session: CanvasSession, initialStamp: StampItem?) {
        self.session = session
        let base: StampItem
        if let existing = initialStamp {
            var copy = existing
            if !existing.isCustom {
                copy = StampItem(
                    id: "custom-\(UUID().uuidString)",
                    name: "\(existing.name) Remix",
                    category: .myStamps,
                    pixels: existing.pixels,
                    isCustom: true
                )
                self.existingCustomID = nil
            } else {
                self.existingCustomID = existing.id
            }
            base = copy
        } else {
            base = StampItem.makeBlank(name: "My Stamp")
            self.existingCustomID = nil
        }
        _draftStamp = State(initialValue: base)
        _stampName = State(initialValue: base.name)
        _editorColor = State(initialValue: session.activeColor)
    }

    public var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("32×32 Stamp Editor")
                    .font(.title2.bold())
                Spacer()
                TextField("Stamp Name", text: $stampName)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
            }

            HStack(alignment: .top, spacing: 18) {
                // Zoomed 32x32 interactive pixel grid
                GeometryReader { geo in
                    let side = min(geo.size.width, geo.size.height)
                    let cell = side / Double(StampItem.gridSize)
                    ZStack {
                        // Checkerboard transparency backdrop
                        Canvas { context, size in
                            for y in 0..<StampItem.gridSize {
                                for x in 0..<StampItem.gridSize {
                                    let isLight = (x + y) % 2 == 0
                                    let rect = CGRect(x: Double(x) * cell, y: Double(y) * cell, width: cell, height: cell)
                                    context.fill(
                                        Path(rect),
                                        with: .color(isLight ? Color.gray.opacity(0.12) : Color.gray.opacity(0.22))
                                    )
                                    let px = draftStamp.pixel(x: x, y: y)
                                    if px.a > 0 {
                                        context.fill(Path(rect), with: .color(px.swiftUIColor))
                                    }
                                }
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
                                guard gx >= 0, gy >= 0, gx < StampItem.gridSize, gy < StampItem.gridSize else { return }
                                draftStamp.setPixel(x: gx, y: gy, color: isErasing ? .clear : editorColor)
                            }
                    )
                }
                .frame(width: 384, height: 384)

                // Right sidebar: preview, brush/eraser, palette
                VStack(alignment: .leading, spacing: 12) {
                    Text("Live Preview")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    StampPreviewView(stamp: draftStamp)
                        .frame(width: 72, height: 72)
                        .background(Color.white)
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

                    Text("Colors")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(24), spacing: 4), count: 4), spacing: 4) {
                        ForEach(Array(session.activePalette.colors.enumerated()), id: \.offset) { _, color in
                            Button {
                                editorColor = color
                                isErasing = false
                            } label: {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(color.swiftUIColor)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .strokeBorder(
                                                editorColor == color && !isErasing ? Color.accentColor : Color.black.opacity(0.25),
                                                lineWidth: editorColor == color && !isErasing ? 2.5 : 1
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 6) {
                        Button {
                            draftStamp = draftStamp.flippedHorizontally()
                        } label: {
                            Label("Flip", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("Flip stamp horizontally")

                        Button {
                            draftStamp = draftStamp.rotated90CW()
                        } label: {
                            Label("90°", systemImage: "rotate.right")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("Rotate stamp 90° clockwise")
                    }

                    if let floating = session.floatingSelection {
                        Button {
                            let converted = StampItem.fromPixelBuffer(
                                floating.maskedPixelBuffer(),
                                name: stampName.isEmpty ? "My Sticker" : stampName
                            )
                            draftStamp.pixels = converted.pixels
                        } label: {
                            Label("From Moving Van", systemImage: "box.truck.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .tint(.teal)
                    }

                    Button(role: .destructive) {
                        draftStamp.pixels = [UInt8](repeating: 0, count: StampItem.gridSize * StampItem.gridSize * 4)
                    } label: {
                        Label("Clear Grid", systemImage: "eraser.line.dashed")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Spacer()
                }
                .frame(width: 168)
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
                        Label("Delete Stamp", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                Button("Save to My Stamps") {
                    var finalStamp = draftStamp
                    let trimmed = stampName.trimmingCharacters(in: .whitespacesAndNewlines)
                    finalStamp.name = trimmed.isEmpty ? "My Stamp" : trimmed
                    session.stampLibrary.saveCustomStamp(finalStamp)
                    session.activeStampCategory = .myStamps
                    session.activeStampID = finalStamp.id
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 610, height: 530)
        .confirmationDialog(
            "Delete \"\(stampName.isEmpty ? "this custom stamp" : stampName)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Stamp", role: .destructive) {
                if let customID = existingCustomID {
                    session.stampLibrary.deleteCustomStamp(id: customID)
                    if session.activeStampID == customID, let first = session.stampLibrary.stamps.first {
                        session.activeStampID = first.id
                        session.activeStampCategory = first.category
                    }
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the custom stamp from My Stamps.")
        }
    }
}
