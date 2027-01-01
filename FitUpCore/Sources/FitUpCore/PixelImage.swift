/// A small picture, row by row. Each pixel is 0xRRGGBB, and nil is see-through.
public struct PixelImage: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public private(set) var pixels: [UInt32?]

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        pixels = Array(repeating: nil, count: width * height)
    }

    subscript(x: Int, y: Int) -> UInt32? {
        get { pixels[y * width + x] }
        set { pixels[y * width + x] = newValue }
    }

    /// Draws a sprite with its top left corner at x, y. Anything outside the picture is cut off.
    mutating func draw(_ sprite: Sprite, x: Int, y: Int, colors: [Character: UInt32]) {
        for (dy, row) in sprite.rows.enumerated() {
            for (dx, key) in row.enumerated() where key != "." {
                let (px, py) = (x + dx, y + dy)
                if (0..<width).contains(px), (0..<height).contains(py) { self[px, py] = colors[key] }
            }
        }
    }

    /// RGBA bytes, ready for the screen.
    public var rgba: [UInt8] {
        pixels.flatMap { pixel -> [UInt8] in
            guard let pixel else { return [0, 0, 0, 0] }
            return [UInt8(pixel >> 16 & 0xFF), UInt8(pixel >> 8 & 0xFF), UInt8(pixel & 0xFF), 255]
        }
    }
}

/// Pixel art as text. Every letter is a color key, and a dot is empty.
struct Sprite: Sendable {
    let rows: [[Character]]

    init(_ text: String) { rows = text.split(separator: "\n").map(Array.init) }
    private init(rows: [[Character]]) { self.rows = rows }

    var width: Int { rows.first?.count ?? 0 }
    var height: Int { rows.count }
    var isRectangular: Bool { rows.allSatisfy { $0.count == width } }

    /// One row shorter at `row`, with an empty row on top so the size stays the same.
    func sunk(at row: Int) -> Sprite {
        var copy = rows
        copy.remove(at: row)
        return Sprite(rows: [Array(repeating: ".", count: width)] + copy)
    }

    /// Turned a quarter to the right, so up points right.
    var turnedRight: Sprite {
        Sprite(rows: (0..<width).map { x in (0..<height).reversed().map { rows[$0][x] } })
    }
}
