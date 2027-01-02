/// A small picture, row by row. Each pixel is 0xRRGGBB, and nil is empty. A top byte above zero lets the background
/// through: 0x80RRGGBB is half see-through.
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

    mutating func draw(_ other: PixelImage) {
        for index in pixels.indices where other.pixels[index] != nil { pixels[index] = other.pixels[index] }
    }

    /// The empty pixels right around this shape.
    func ring() -> [Int] {
        pixels.indices.filter { index in
            guard pixels[index] == nil else { return false }
            let (x, y) = (index % width, index / width)
            return (x > 0 && pixels[index - 1] != nil) || (x < width - 1 && pixels[index + 1] != nil)
                || (y > 0 && pixels[index - width] != nil) || (y < height - 1 && pixels[index + width] != nil)
        }
    }

    mutating func fill(_ indices: [Int], _ color: UInt32) {
        for index in indices { pixels[index] = color }
    }

    mutating func fillEmpty(_ indices: [Int], _ color: UInt32) {
        fill(indices.filter { pixels[$0] == nil }, color)
    }

    /// RGBA bytes with premultiplied alpha, ready for the screen.
    public var rgba: [UInt8] {
        pixels.flatMap { pixel -> [UInt8] in
            guard let pixel else { return [0, 0, 0, 0] }
            let alpha = 255 - (pixel >> 24)
            return [16, 8, 0].map { UInt8((pixel >> $0 & 0xFF) * alpha / 255) } + [UInt8(alpha)]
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

    var mirrored: Sprite { Sprite(rows: rows.map { $0.reversed() }) }

    func without(_ key: Character) -> Sprite { Sprite(rows: rows.map { $0.map { $0 == key ? "." : $0 } }) }

    /// The lower part blows to the left, one pixel more for every third row.
    var swept: Sprite {
        let extra = (height - 1) / 3
        return Sprite(rows: rows.enumerated().map { row, keys in
            let shift = row / 3
            return Array(repeating: ".", count: extra - shift) + keys + Array(repeating: ".", count: shift)
        })
    }

    /// Turned a quarter to the right, so up points right.
    var turnedRight: Sprite {
        Sprite(rows: (0..<width).map { x in (0..<height).reversed().map { rows[$0][x] } })
    }
}
