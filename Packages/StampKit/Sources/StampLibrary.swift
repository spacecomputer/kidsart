import Foundation
import KidsArtCore
import Observation

/// Clean-room library of original 32x32 pixel-art Rubber Stamps across 7 categories + persistent My Stamps.
@Observable
@MainActor
public final class StampLibrary {
    public private(set) var stamps: [StampItem]
    public let storageURL: URL?

    public init(storageURL: URL? = StampLibrary.defaultStorageURL()) {
        self.storageURL = storageURL
        var combined = Self.generateBuiltInStamps()
        if let url = storageURL,
           let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode([StampItem].self, from: data) {
            for item in saved where item.pixels.count == StampItem.gridSize * StampItem.gridSize * 4 {
                if !combined.contains(where: { $0.id == item.id }) {
                    combined.append(item)
                }
            }
        }
        self.stamps = combined
    }

    public func stamps(in category: StampCategory) -> [StampItem] {
        stamps.filter { $0.category == category }
    }

    public func stamp(withID id: String) -> StampItem? {
        stamps.first { $0.id == id }
    }

    public func saveCustomStamp(_ item: StampItem) {
        var custom = item
        custom.category = .myStamps
        custom.isCustom = true
        if let idx = stamps.firstIndex(where: { $0.id == custom.id }) {
            stamps[idx] = custom
        } else {
            stamps.append(custom)
        }
        persistCustomStamps()
    }

    /// Removes a user-created custom stamp by ID (never deletes built-in stamps).
    @discardableResult
    public func deleteCustomStamp(id: String) -> Bool {
        guard let idx = stamps.firstIndex(where: { $0.id == id && $0.isCustom }) else { return false }
        stamps.remove(at: idx)
        persistCustomStamps()
        return true
    }

    private func persistCustomStamps() {
        guard let url = storageURL else { return }
        let custom = stamps.filter(\.isCustom)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(custom)
            try data.write(to: url, options: .atomic)
        } catch {
            // Silently ignore disk persistence failures in restricted environments.
        }
    }

    public static func defaultStorageURL() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("KidsArt", isDirectory: true)
            .appendingPathComponent("custom_stamps.json")
    }

    // MARK: - Procedural 32x32 Original Clean-Room Stamp Generator

    private static func buildStamp(
        id: String,
        name: String,
        category: StampCategory,
        draw: (PixelBuffer) -> Void
    ) -> StampItem {
        let buf = PixelBuffer(width: 32, height: 32, fillColor: .clear)
        draw(buf)
        return StampItem(id: id, name: name, category: category, pixels: buf.bytes)
    }

    public static func generateBuiltInStamps() -> [StampItem] {
        var list: [StampItem] = []

        // MARK: Animals
        list.append(buildStamp(id: "cat", name: "Orange Cat", category: .animals) { b in
            let orange = RGBAColor(hex: 0xFF8C24)
            let pink = RGBAColor(hex: 0xFF85B3)
            _ = b.drawDisc(cx: 16, cy: 18, radius: 10, color: orange)
            _ = b.drawRectangle(x0: 7, y0: 5, x1: 12, y1: 12, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 20, y0: 5, x1: 25, y1: 12, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 12, cy: 16, radius: 2, color: .black)
            _ = b.drawDisc(cx: 20, cy: 16, radius: 2, color: .black)
            _ = b.drawDisc(cx: 16, cy: 20, radius: 2, color: pink)
        })
        list.append(buildStamp(id: "frog", name: "Happy Frog", category: .animals) { b in
            let green = RGBAColor(hex: 0x2ECC40)
            let dark = RGBAColor(hex: 0x007A33)
            _ = b.drawOval(x0: 5, y0: 11, x1: 27, y1: 27, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 10, cy: 10, radius: 4, color: green)
            _ = b.drawDisc(cx: 22, cy: 10, radius: 4, color: green)
            _ = b.drawDisc(cx: 10, cy: 10, radius: 2, color: .white)
            _ = b.drawDisc(cx: 22, cy: 10, radius: 2, color: .white)
            b.setPixel(x: 10, y: 10, color: .black)
            b.setPixel(x: 22, y: 10, color: .black)
            _ = b.drawRectangle(x0: 11, y0: 20, x1: 21, y1: 21, borderWidth: 1, strokeColor: dark, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "duck", name: "Rubber Duck", category: .animals) { b in
            let yellow = RGBAColor(hex: 0xFFD500)
            let orange = RGBAColor(hex: 0xFF6B00)
            _ = b.drawOval(x0: 6, y0: 16, x1: 25, y1: 27, borderWidth: 1, strokeColor: yellow, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 20, cy: 12, radius: 6, color: yellow)
            _ = b.drawRectangle(x0: 24, y0: 11, x1: 29, y1: 14, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 21, cy: 10, radius: 1, color: .black)
        })
        list.append(buildStamp(id: "fish", name: "Blue Fish", category: .animals) { b in
            let blue = RGBAColor(hex: 0x00A8E8)
            let fin = RGBAColor(hex: 0xFF7B00)
            _ = b.drawOval(x0: 8, y0: 10, x1: 27, y1: 22, borderWidth: 1, strokeColor: blue, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 3, y0: 11, x1: 9, y1: 21, borderWidth: 1, strokeColor: fin, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 22, cy: 14, radius: 2, color: .white)
            b.setPixel(x: 23, y: 14, color: .black)
        })
        list.append(buildStamp(id: "ladybug", name: "Ladybug", category: .animals) { b in
            let red = RGBAColor(hex: 0xE52521)
            _ = b.drawDisc(cx: 16, cy: 18, radius: 9, color: red)
            _ = b.drawDisc(cx: 16, cy: 9, radius: 4, color: .black)
            _ = b.drawRectangle(x0: 15, y0: 10, x1: 16, y1: 27, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
            for (sx, sy) in [(11, 15), (21, 15), (12, 21), (20, 21)] {
                _ = b.drawDisc(cx: sx, cy: sy, radius: 2, color: .black)
            }
        })
        list.append(buildStamp(id: "penguin", name: "Penguin", category: .animals) { b in
            let navy = RGBAColor(hex: 0x1D2B53)
            let orange = RGBAColor(hex: 0xFF7B00)
            _ = b.drawOval(x0: 8, y0: 6, x1: 24, y1: 27, borderWidth: 1, strokeColor: navy, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 11, y0: 13, x1: 21, y1: 25, borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 13, cy: 10, radius: 1, color: .white)
            _ = b.drawDisc(cx: 19, cy: 10, radius: 1, color: .white)
            _ = b.drawRectangle(x0: 14, y0: 12, x1: 18, y1: 14, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
        })

        // MARK: Space
        list.append(buildStamp(id: "rocket", name: "Rocket", category: .space) { b in
            let red = RGBAColor(hex: 0xE52521)
            let silver = RGBAColor(hex: 0xDCE3EA)
            let cyan = RGBAColor(hex: 0x00C2D1)
            let fire = RGBAColor(hex: 0xFF8800)
            _ = b.drawOval(x0: 11, y0: 4, x1: 21, y1: 23, borderWidth: 1, strokeColor: silver, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 13, y0: 4, x1: 19, y1: 9, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 7, y0: 17, x1: 11, y1: 23, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 21, y0: 17, x1: 25, y1: 23, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 14, radius: 3, color: cyan)
            _ = b.drawDisc(cx: 16, cy: 26, radius: 3, color: fire)
        })
        list.append(buildStamp(id: "planet", name: "Ringed Planet", category: .space) { b in
            let purple = RGBAColor(hex: 0x8A2BE2)
            let gold = RGBAColor(hex: 0xFFD500)
            _ = b.drawOval(x0: 2, y0: 13, x1: 30, y1: 19, borderWidth: 2, strokeColor: gold, fillMode: .outline, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 16, radius: 8, color: purple)
            _ = b.drawRectangle(x0: 4, y0: 16, x1: 28, y1: 17, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "ufo", name: "Flying Saucer", category: .space) { b in
            let lime = RGBAColor(hex: 0x55FF00)
            let steel = RGBAColor(hex: 0x7F8C8D)
            let cyan = RGBAColor(hex: 0x9BF6FF)
            _ = b.drawOval(x0: 10, y0: 8, x1: 22, y1: 17, borderWidth: 1, strokeColor: cyan, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 3, y0: 14, x1: 29, y1: 22, borderWidth: 1, strokeColor: steel, fillMode: .solidFill, pattern: nil)
            for lx in [9, 16, 23] {
                _ = b.drawDisc(cx: lx, cy: 18, radius: 2, color: lime)
            }
        })
        list.append(buildStamp(id: "star", name: "Gold Star", category: .space) { b in
            let gold = RGBAColor(hex: 0xFFD500)
            let orange = RGBAColor(hex: 0xFF9900)
            _ = b.drawDisc(cx: 16, cy: 16, radius: 7, color: gold)
            _ = b.drawRectangle(x0: 14, y0: 3, x1: 18, y1: 29, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 3, y0: 14, x1: 29, y1: 18, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 16, radius: 3, color: orange)
        })
        list.append(buildStamp(id: "moon", name: "Crescent Moon", category: .space) { b in
            let yellow = RGBAColor(hex: 0xFFE66D)
            _ = b.drawDisc(cx: 15, cy: 16, radius: 11, color: yellow)
            _ = b.clearDisc(cx: 21, cy: 13, radius: 9)
        })

        // MARK: Dinosaurs
        list.append(buildStamp(id: "trex", name: "Green T-Rex", category: .dinosaurs) { b in
            let green = RGBAColor(hex: 0x2ECC40)
            let belly = RGBAColor(hex: 0xCAFFBF)
            _ = b.drawRectangle(x0: 14, y0: 5, x1: 27, y1: 13, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 10, y0: 12, x1: 21, y1: 23, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 5, y0: 18, x1: 11, y1: 22, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 12, y0: 23, x1: 15, y1: 29, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 18, y0: 23, x1: 21, y1: 29, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 17, y0: 15, x1: 20, y1: 21, borderWidth: 1, strokeColor: belly, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 22, cy: 8, radius: 1, color: .black)
        })
        list.append(buildStamp(id: "bronto", name: "Purple Dino", category: .dinosaurs) { b in
            let purple = RGBAColor(hex: 0x9B5DE5)
            _ = b.drawOval(x0: 6, y0: 15, x1: 22, y1: 24, borderWidth: 1, strokeColor: purple, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 18, y0: 6, x1: 22, y1: 18, borderWidth: 1, strokeColor: purple, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 20, y0: 5, x1: 27, y1: 9, borderWidth: 1, strokeColor: purple, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 9, y0: 23, x1: 12, y1: 29, borderWidth: 1, strokeColor: purple, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 17, y0: 23, x1: 20, y1: 29, borderWidth: 1, strokeColor: purple, fillMode: .solidFill, pattern: nil)
            b.setPixel(x: 24, y: 7, color: .white)
        })
        list.append(buildStamp(id: "egg", name: "Dino Egg", category: .dinosaurs) { b in
            let cream = RGBAColor(hex: 0xFFF3D6)
            let spot = RGBAColor(hex: 0x00BBF9)
            _ = b.drawOval(x0: 7, y0: 5, x1: 25, y1: 28, borderWidth: 1, strokeColor: cream, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 13, cy: 12, radius: 3, color: spot)
            _ = b.drawDisc(cx: 20, cy: 18, radius: 2, color: spot)
            _ = b.drawDisc(cx: 14, cy: 22, radius: 2, color: spot)
        })

        // MARK: Vehicles
        list.append(buildStamp(id: "car", name: "Race Car", category: .vehicles) { b in
            let red = RGBAColor(hex: 0xE52521)
            let sky = RGBAColor(hex: 0x9BF6FF)
            _ = b.drawRectangle(x0: 4, y0: 15, x1: 28, y1: 23, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 9, y0: 9, x1: 22, y1: 15, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 11, y0: 10, x1: 20, y1: 14, borderWidth: 1, strokeColor: sky, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 10, cy: 24, radius: 4, color: .black)
            _ = b.drawDisc(cx: 22, cy: 24, radius: 4, color: .black)
            _ = b.drawDisc(cx: 10, cy: 24, radius: 1, color: .white)
            _ = b.drawDisc(cx: 22, cy: 24, radius: 1, color: .white)
        })
        list.append(buildStamp(id: "train", name: "Choo-Choo Train", category: .vehicles) { b in
            let blue = RGBAColor(hex: 0x0066FF)
            let red = RGBAColor(hex: 0xE52521)
            let gold = RGBAColor(hex: 0xFFD500)
            _ = b.drawRectangle(x0: 5, y0: 12, x1: 14, y1: 23, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 14, y0: 15, x1: 27, y1: 23, borderWidth: 1, strokeColor: blue, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 21, y0: 9, x1: 25, y1: 15, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 10, cy: 25, radius: 3, color: .black)
            _ = b.drawDisc(cx: 18, cy: 25, radius: 3, color: .black)
            _ = b.drawDisc(cx: 24, cy: 25, radius: 3, color: .black)
        })
        list.append(buildStamp(id: "boat", name: "Sailboat", category: .vehicles) { b in
            let brown = RGBAColor(hex: 0x8B4513)
            let white = RGBAColor(hex: 0xFFFFFF)
            let red = RGBAColor(hex: 0xE52521)
            _ = b.drawRectangle(x0: 5, y0: 21, x1: 27, y1: 26, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 15, y0: 6, x1: 16, y1: 21, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 17, y0: 7, x1: 26, y1: 19, borderWidth: 1, strokeColor: white, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 11, y0: 6, x1: 15, y1: 9, borderWidth: 1, strokeColor: red, fillMode: .solidFill, pattern: nil)
        })

        // MARK: Food
        list.append(buildStamp(id: "pizza", name: "Pizza Slice", category: .food) { b in
            let crust = RGBAColor(hex: 0xD2995A)
            let cheese = RGBAColor(hex: 0xFFD500)
            let pep = RGBAColor(hex: 0xE52521)
            _ = b.drawRectangle(x0: 5, y0: 6, x1: 27, y1: 10, borderWidth: 1, strokeColor: crust, fillMode: .solidFill, pattern: nil)
            for y in 10...27 {
                let frac = Double(27 - y) / 17.0
                let span = Int((10.0 * frac).rounded())
                for x in (16 - span)...(16 + span) {
                    b.setPixel(x: x, y: y, color: cheese)
                }
            }
            for (px, py) in [(13, 14), (19, 14), (16, 20)] {
                _ = b.drawDisc(cx: px, cy: py, radius: 2, color: pep)
            }
        })
        list.append(buildStamp(id: "icecream", name: "Ice Cream", category: .food) { b in
            let cone = RGBAColor(hex: 0xD2995A)
            let pink = RGBAColor(hex: 0xFF66B3)
            let mint = RGBAColor(hex: 0x72EFDD)
            for y in 16...29 {
                let frac = Double(29 - y) / 13.0
                let span = Int((6.0 * frac).rounded())
                for x in (16 - span)...(16 + span) {
                    b.setPixel(x: x, y: y, color: cone)
                }
            }
            _ = b.drawDisc(cx: 16, cy: 13, radius: 6, color: mint)
            _ = b.drawDisc(cx: 16, cy: 8, radius: 5, color: pink)
        })
        list.append(buildStamp(id: "apple", name: "Red Apple", category: .food) { b in
            let red = RGBAColor(hex: 0xE52521)
            let green = RGBAColor(hex: 0x2ECC40)
            let brown = RGBAColor(hex: 0x7F4F24)
            _ = b.drawDisc(cx: 13, cy: 18, radius: 7, color: red)
            _ = b.drawDisc(cx: 19, cy: 18, radius: 7, color: red)
            _ = b.drawRectangle(x0: 15, y0: 6, x1: 17, y1: 12, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 17, y0: 6, x1: 24, y1: 11, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
        })

        // MARK: Nature
        list.append(buildStamp(id: "sun", name: "Smiling Sun", category: .nature) { b in
            let yellow = RGBAColor(hex: 0xFFD500)
            let orange = RGBAColor(hex: 0xFF8800)
            _ = b.drawRectangle(x0: 15, y0: 2, x1: 17, y1: 30, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 2, y0: 15, x1: 30, y1: 17, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 16, radius: 9, color: yellow)
            _ = b.drawDisc(cx: 13, cy: 14, radius: 1, color: .black)
            _ = b.drawDisc(cx: 19, cy: 14, radius: 1, color: .black)
            _ = b.drawRectangle(x0: 13, y0: 19, x1: 19, y1: 20, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "flower", name: "Daisy Flower", category: .nature) { b in
            let pink = RGBAColor(hex: 0xFF4F9A)
            let yellow = RGBAColor(hex: 0xFFD500)
            let green = RGBAColor(hex: 0x2ECC40)
            _ = b.drawRectangle(x0: 15, y0: 18, x1: 17, y1: 29, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            for (px, py) in [(16, 7), (16, 17), (10, 12), (22, 12)] {
                _ = b.drawDisc(cx: px, cy: py, radius: 5, color: pink)
            }
            _ = b.drawDisc(cx: 16, cy: 12, radius: 4, color: yellow)
        })
        list.append(buildStamp(id: "tree", name: "Big Tree", category: .nature) { b in
            let brown = RGBAColor(hex: 0x8B4513)
            let green = RGBAColor(hex: 0x009E60)
            _ = b.drawRectangle(x0: 13, y0: 18, x1: 19, y1: 29, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 12, radius: 9, color: green)
            _ = b.drawDisc(cx: 10, cy: 15, radius: 6, color: green)
            _ = b.drawDisc(cx: 22, cy: 15, radius: 6, color: green)
        })
        list.append(buildStamp(id: "rainbow", name: "Rainbow", category: .nature) { b in
            let colors: [RGBAColor] = [
                RGBAColor(hex: 0xE52521),
                RGBAColor(hex: 0xFF7B00),
                RGBAColor(hex: 0xFFD500),
                RGBAColor(hex: 0x2ECC40),
                RGBAColor(hex: 0x0066FF)
            ]
            for (i, c) in colors.enumerated() {
                let r = 13 - i * 2
                for y in 4...24 {
                    for x in 2...30 {
                        let dx = x - 16
                        let dy = y - 24
                        let d = Int(hypot(Double(dx), Double(dy)).rounded())
                        if d == r || d == r - 1 {
                            b.setPixel(x: x, y: y, color: c)
                        }
                    }
                }
            }
        })

        // MARK: Monsters
        list.append(buildStamp(id: "cyclops", name: "Silly Cyclops", category: .monsters) { b in
            let teal = RGBAColor(hex: 0x00C2D1)
            let purple = RGBAColor(hex: 0x8A2BE2)
            _ = b.drawOval(x0: 6, y0: 6, x1: 26, y1: 27, borderWidth: 1, strokeColor: teal, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 13, radius: 5, color: .white)
            _ = b.drawDisc(cx: 16, cy: 13, radius: 2, color: purple)
            _ = b.drawRectangle(x0: 11, y0: 21, x1: 21, y1: 24, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
            b.setPixel(x: 13, y: 21, color: .white)
            b.setPixel(x: 19, y: 21, color: .white)
        })
        list.append(buildStamp(id: "robot", name: "Friendly Robot", category: .monsters) { b in
            let silver = RGBAColor(hex: 0x95A5A6)
            let red = RGBAColor(hex: 0xE52521)
            let yellow = RGBAColor(hex: 0xFFD500)
            _ = b.drawRectangle(x0: 15, y0: 3, x1: 17, y1: 8, borderWidth: 1, strokeColor: silver, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 3, radius: 2, color: red)
            _ = b.drawRectangle(x0: 7, y0: 8, x1: 25, y1: 25, borderWidth: 1, strokeColor: silver, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 12, cy: 14, radius: 2, color: yellow)
            _ = b.drawDisc(cx: 20, cy: 14, radius: 2, color: yellow)
            _ = b.drawRectangle(x0: 11, y0: 20, x1: 21, y1: 22, borderWidth: 1, strokeColor: .black, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "ghost", name: "Goofy Ghost", category: .monsters) { b in
            let ghostWhite = RGBAColor(hex: 0xECEFF1)
            let outline = RGBAColor(hex: 0x90A4AE)
            _ = b.drawOval(x0: 7, y0: 5, x1: 25, y1: 27, borderWidth: 1, strokeColor: outline, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 8, y0: 6, x1: 24, y1: 26, borderWidth: 1, strokeColor: ghostWhite, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 12, cy: 14, radius: 2, color: .black)
            _ = b.drawDisc(cx: 20, cy: 14, radius: 2, color: .black)
            _ = b.drawDisc(cx: 16, cy: 20, radius: 2, color: RGBAColor(hex: 0xFF4F9A))
        })

        // MARK: v1.5.0 Bonus Clean-Room Stamps (1 per Category)
        list.append(buildStamp(id: "penguin", name: "Chilly Penguin", category: .animals) { b in
            let navy = RGBAColor(hex: 0x1D2B53)
            let orange = RGBAColor(hex: 0xFF7B00)
            _ = b.drawOval(x0: 7, y0: 4, x1: 25, y1: 28, borderWidth: 1, strokeColor: navy, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 10, y0: 11, x1: 22, y1: 26, borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 13, cy: 10, radius: 2, color: .white)
            _ = b.drawDisc(cx: 19, cy: 10, radius: 2, color: .white)
            b.setPixel(x: 13, y: 10, color: .black)
            b.setPixel(x: 19, y: 10, color: .black)
            _ = b.drawRectangle(x0: 14, y0: 12, x1: 18, y1: 14, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 9, y0: 27, x1: 14, y1: 29, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 18, y0: 27, x1: 23, y1: 29, borderWidth: 1, strokeColor: orange, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "comet", name: "Zooming Comet", category: .space) { b in
            let gold = RGBAColor(hex: 0xFFD500)
            let cyan = RGBAColor(hex: 0x00C2D1)
            let orange = RGBAColor(hex: 0xFF7B00)
            var arc = 0.0
            _ = b.drawStrokeSegment(from: (4, 24), to: (20, 12), strokeWidth: 6, color: cyan, arcDistance: &arc)
            _ = b.drawStrokeSegment(from: (7, 26), to: (21, 14), strokeWidth: 4, color: orange, arcDistance: &arc)
            _ = b.drawDisc(cx: 23, cy: 10, radius: 6, color: gold)
            _ = b.drawDisc(cx: 24, cy: 9, radius: 3, color: .white)
        })
        list.append(buildStamp(id: "volcano", name: "Lava Volcano", category: .dinosaurs) { b in
            let rock = RGBAColor(hex: 0x6D4C41)
            let lava = RGBAColor(hex: 0xE52521)
            let glow = RGBAColor(hex: 0xFFD500)
            for row in 10...29 {
                let spread = (row - 8) / 2 + 2
                _ = b.drawRectangle(
                    x0: max(2, 16 - spread), y0: row,
                    x1: min(29, 16 + spread), y1: row,
                    borderWidth: 1, strokeColor: rock, fillMode: .solidFill, pattern: nil
                )
            }
            _ = b.drawDisc(cx: 16, cy: 9, radius: 5, color: lava)
            _ = b.drawDisc(cx: 13, cy: 6, radius: 3, color: glow)
            _ = b.drawDisc(cx: 20, cy: 6, radius: 3, color: lava)
            _ = b.drawRectangle(x0: 14, y0: 10, x1: 18, y1: 18, borderWidth: 1, strokeColor: lava, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "sailboat", name: "Sailboat", category: .vehicles) { b in
            let hull = RGBAColor(hex: 0xE52521)
            let sail = RGBAColor(hex: 0xFFFFFF)
            let mast = RGBAColor(hex: 0x8B4513)
            let sea = RGBAColor(hex: 0x0066FF)
            _ = b.drawRectangle(x0: 15, y0: 4, x1: 16, y1: 21, borderWidth: 1, strokeColor: mast, fillMode: .solidFill, pattern: nil)
            for y in 6...19 {
                let w = (y - 5) * 9 / 14
                _ = b.drawRectangle(x0: 17, y0: y, x1: 17 + w, y1: y, borderWidth: 1, strokeColor: sail, fillMode: .solidFill, pattern: nil)
            }
            _ = b.drawRectangle(x0: 5, y0: 21, x1: 27, y1: 26, borderWidth: 1, strokeColor: hull, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 2, y0: 26, x1: 29, y1: 29, borderWidth: 1, strokeColor: sea, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "icecream", name: "Ice Cream Cone", category: .food) { b in
            let cone = RGBAColor(hex: 0xD2B48C)
            let pink = RGBAColor(hex: 0xFF4F9A)
            let mint = RGBAColor(hex: 0x2ECC40)
            let cherry = RGBAColor(hex: 0xE52521)
            for y in 16...29 {
                let half = max(1, (30 - y) / 2)
                _ = b.drawRectangle(x0: 16 - half, y0: y, x1: 16 + half, y1: y, borderWidth: 1, strokeColor: cone, fillMode: .solidFill, pattern: nil)
            }
            _ = b.drawDisc(cx: 16, cy: 14, radius: 7, color: mint)
            _ = b.drawDisc(cx: 16, cy: 9, radius: 6, color: pink)
            _ = b.drawDisc(cx: 16, cy: 3, radius: 2, color: cherry)
        })
        list.append(buildStamp(id: "cactus", name: "Desert Cactus", category: .nature) { b in
            let green = RGBAColor(hex: 0x009E60)
            let bloom = RGBAColor(hex: 0xFF4F9A)
            _ = b.drawRectangle(x0: 13, y0: 6, x1: 19, y1: 29, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 7, y0: 12, x1: 13, y1: 18, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 7, y0: 9, x1: 10, y1: 15, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 19, y0: 15, x1: 25, y1: 21, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 22, y0: 11, x1: 25, y1: 18, borderWidth: 1, strokeColor: green, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 5, radius: 2, color: bloom)
        })
        list.append(buildStamp(id: "dragon", name: "Green Dragon", category: .monsters) { b in
            let emerald = RGBAColor(hex: 0x2ECC40)
            let belly = RGBAColor(hex: 0xFFD500)
            let flame = RGBAColor(hex: 0xFF5500)
            _ = b.drawOval(x0: 7, y0: 12, x1: 23, y1: 27, borderWidth: 1, strokeColor: emerald, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 11, y0: 16, x1: 19, y1: 26, borderWidth: 1, strokeColor: belly, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 19, cy: 10, radius: 6, color: emerald)
            _ = b.drawDisc(cx: 21, cy: 9, radius: 2, color: .white)
            b.setPixel(x: 22, y: 9, color: .black)
            _ = b.drawDisc(cx: 27, cy: 11, radius: 3, color: flame)
            _ = b.drawDisc(cx: 29, cy: 11, radius: 2, color: belly)
        })

        // MARK: v1.7.0 Bonus Clean-Room Stamps (1 per Category)
        list.append(buildStamp(id: "owl", name: "Friendly Owl", category: .animals) { b in
            let brown = RGBAColor(hex: 0x8B5A2B)
            let tan = RGBAColor(hex: 0xE6C29F)
            let gold = RGBAColor(hex: 0xFFD500)
            _ = b.drawOval(x0: 6, y0: 7, x1: 26, y1: 28, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawOval(x0: 10, y0: 16, x1: 22, y1: 26, borderWidth: 1, strokeColor: tan, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 7, y0: 4, x1: 11, y1: 10, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 21, y0: 4, x1: 25, y1: 10, borderWidth: 1, strokeColor: brown, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 12, cy: 13, radius: 4, color: .white)
            _ = b.drawDisc(cx: 20, cy: 13, radius: 4, color: .white)
            _ = b.drawDisc(cx: 12, cy: 13, radius: 2, color: .black)
            _ = b.drawDisc(cx: 20, cy: 13, radius: 2, color: .black)
            _ = b.drawRectangle(x0: 15, y0: 15, x1: 17, y1: 18, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "moon", name: "Crescent Moon", category: .space) { b in
            let gold = RGBAColor(hex: 0xFFE066)
            _ = b.drawDisc(cx: 15, cy: 16, radius: 11, color: gold)
            _ = b.drawDisc(cx: 21, cy: 13, radius: 9, color: .clear)
            _ = b.drawDisc(cx: 25, cy: 8, radius: 2, color: .white)
            _ = b.drawDisc(cx: 26, cy: 20, radius: 1, color: gold)
        })
        list.append(buildStamp(id: "triceratops", name: "Triceratops", category: .dinosaurs) { b in
            let teal = RGBAColor(hex: 0x00A896)
            let frill = RGBAColor(hex: 0x028090)
            let horn = RGBAColor(hex: 0xFFF3B0)
            _ = b.drawOval(x0: 4, y0: 14, x1: 21, y1: 26, borderWidth: 1, strokeColor: teal, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 19, cy: 13, radius: 7, color: frill)
            _ = b.drawDisc(cx: 23, cy: 16, radius: 5, color: teal)
            _ = b.drawRectangle(x0: 25, y0: 10, x1: 29, y1: 12, borderWidth: 1, strokeColor: horn, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 27, y0: 14, x1: 30, y1: 16, borderWidth: 1, strokeColor: horn, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 23, cy: 15, radius: 1, color: .black)
            _ = b.drawRectangle(x0: 7, y0: 24, x1: 10, y1: 29, borderWidth: 1, strokeColor: teal, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 16, y0: 24, x1: 19, y1: 29, borderWidth: 1, strokeColor: teal, fillMode: .solidFill, pattern: nil)
        })
        list.append(buildStamp(id: "schoolbus", name: "School Bus", category: .vehicles) { b in
            let yellow = RGBAColor(hex: 0xFFCC00)
            let glass = RGBAColor(hex: 0x74C0FC)
            let dark = RGBAColor(hex: 0x222222)
            _ = b.drawRectangle(x0: 3, y0: 9, x1: 28, y1: 23, borderWidth: 1, strokeColor: yellow, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 5, y0: 11, x1: 10, y1: 16, borderWidth: 1, strokeColor: glass, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 12, y0: 11, x1: 17, y1: 16, borderWidth: 1, strokeColor: glass, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 19, y0: 11, x1: 26, y1: 16, borderWidth: 1, strokeColor: glass, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 3, y0: 18, x1: 28, y1: 19, borderWidth: 1, strokeColor: dark, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 9, cy: 24, radius: 4, color: dark)
            _ = b.drawDisc(cx: 22, cy: 24, radius: 4, color: dark)
            _ = b.drawDisc(cx: 9, cy: 24, radius: 2, color: .white)
            _ = b.drawDisc(cx: 22, cy: 24, radius: 2, color: .white)
        })
        list.append(buildStamp(id: "cupcake", name: "Party Cupcake", category: .food) { b in
            let wrapper = RGBAColor(hex: 0x00A8E8)
            let frosting = RGBAColor(hex: 0xFF66B2)
            let cherry = RGBAColor(hex: 0xE52521)
            let sprinkle = RGBAColor(hex: 0xFFD500)
            _ = b.drawRectangle(x0: 8, y0: 17, x1: 24, y1: 28, borderWidth: 1, strokeColor: wrapper, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 12, cy: 15, radius: 6, color: frosting)
            _ = b.drawDisc(cx: 20, cy: 15, radius: 6, color: frosting)
            _ = b.drawDisc(cx: 16, cy: 11, radius: 6, color: frosting)
            _ = b.drawDisc(cx: 16, cy: 5, radius: 3, color: cherry)
            b.setPixel(x: 11, y: 13, color: sprinkle)
            b.setPixel(x: 19, y: 12, color: sprinkle)
            b.setPixel(x: 15, y: 15, color: .white)
        })
        list.append(buildStamp(id: "treasure", name: "Treasure Chest", category: .nature) { b in
            let wood = RGBAColor(hex: 0x8B4513)
            let gold = RGBAColor(hex: 0xFFD500)
            let gem = RGBAColor(hex: 0x00E5FF)
            _ = b.drawRectangle(x0: 4, y0: 12, x1: 27, y1: 27, borderWidth: 1, strokeColor: wood, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 4, y0: 12, x1: 27, y1: 15, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 14, y0: 14, x1: 18, y1: 20, borderWidth: 1, strokeColor: gold, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 11, cy: 10, radius: 3, color: gold)
            _ = b.drawDisc(cx: 21, cy: 10, radius: 3, color: gold)
            _ = b.drawDisc(cx: 16, cy: 9, radius: 3, color: gem)
        })
        list.append(buildStamp(id: "yeti", name: "Friendly Yeti", category: .monsters) { b in
            let fur = RGBAColor(hex: 0xE0F7FA)
            let face = RGBAColor(hex: 0x64B5F6)
            let horn = RGBAColor(hex: 0xFFB74D)
            _ = b.drawOval(x0: 6, y0: 7, x1: 26, y1: 28, borderWidth: 1, strokeColor: fur, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 16, cy: 14, radius: 6, color: face)
            _ = b.drawRectangle(x0: 7, y0: 4, x1: 10, y1: 9, borderWidth: 1, strokeColor: horn, fillMode: .solidFill, pattern: nil)
            _ = b.drawRectangle(x0: 22, y0: 4, x1: 25, y1: 9, borderWidth: 1, strokeColor: horn, fillMode: .solidFill, pattern: nil)
            _ = b.drawDisc(cx: 14, cy: 13, radius: 2, color: .white)
            _ = b.drawDisc(cx: 18, cy: 13, radius: 2, color: .white)
            b.setPixel(x: 14, y: 13, color: .black)
            b.setPixel(x: 18, y: 13, color: .black)
            _ = b.drawRectangle(x0: 13, y0: 17, x1: 19, y1: 18, borderWidth: 1, strokeColor: .white, fillMode: .solidFill, pattern: nil)
        })

        return list
    }
}
