internal import Byte
internal import Index
internal import Point
internal import Vector

extension Geomview.OFF {
    internal struct Scanner {
        private var rest: ArraySlice<Byte>
        internal var encoding = Encoding.ascii
        internal private(set) var comments: [Comment] = []
        private var line = 1

        internal init(_ bytes: [Byte]) {
            self.rest = bytes[...]
        }
    }
}

extension Geomview.OFF.Scanner {
    internal var place: Geomview.OFF.Error.Place { encoding == .binary ? .byte(rest.startIndex) : .line(line) }

    private var isAtBreak: Bool {
        switch rest.first?.bitPattern {
        case 0x0A: true
        case 0x0D: rest.dropFirst().first?.bitPattern != 0x0A
        default: false
        }
    }

    private static func isBlank(_ byte: Byte) -> Bool {
        byte.bitPattern == 0x20 || (0x09...0x0D).contains(byte.bitPattern)
    }

    private mutating func isAtEndOfLine() -> Bool {
        while let byte = rest.first, Self.isBlank(byte), !isAtBreak { rest = rest.dropFirst() }
        guard let byte = rest.first else { return true }
        guard byte.bitPattern == 0x23 else { return isAtBreak }
        let text = rest.dropFirst().prefix { $0.bitPattern != 0x0A && $0.bitPattern != 0x0D }
        if let comment = Geomview.OFF.Comment(Array(text)) { comments.append(comment) }
        rest = rest.dropFirst().dropFirst(text.count)
        while !rest.isEmpty, !isAtBreak { rest = rest.dropFirst() }
        return true
    }

    private mutating func word() -> String? {
        while isAtEndOfLine() {
            guard rest.popFirst() != nil else { return nil }
            line += 1
        }
        let word = rest.prefix { !Self.isBlank($0) && $0.bitPattern != 0x23 }
        rest = rest.dropFirst(word.count)
        return String(decoding: word.lazy.map(\.bitPattern), as: UTF8.self)
    }

    private mutating func required() throws(Geomview.OFF.Error) -> String {
        guard let word = word() else { throw Geomview.OFF.Error(.truncated, at: place) }
        return word
    }

    private mutating func field() throws(Geomview.OFF.Error) -> UInt32 {
        let place = place
        guard let first = rest.popFirst(), let second = rest.popFirst(), let third = rest.popFirst(),
            let fourth = rest.popFirst()
        else { throw Geomview.OFF.Error(.truncated, at: place) }
        return [first, second, third, fourth].reduce(0) { $0 << 8 | UInt32($1.bitPattern) }
    }
}

extension Geomview.OFF.Scanner {
    internal mutating func header() throws(Geomview.OFF.Error) -> (header: Geomview.OFF.Header, vertices: Int) {
        let word = try required()
        var rest = word[...]
        var prefixes: Set<Geomview.OFF.Prefix> = []
        for prefix in Geomview.OFF.Prefix.allCases where rest.hasPrefix(prefix.rawValue) {
            prefixes.insert(prefix)
            rest = rest.dropFirst(prefix.rawValue.count)
        }
        guard rest == "OFF" || rest == "nOFF" else {
            guard let count = Int32(word) else { throw Geomview.OFF.Error(.keyword, at: place) }
            guard count >= 0 else { throw Geomview.OFF.Error(.count, at: place) }
            return (Geomview.OFF.Header(), Int(count))
        }
        var dimension: Geomview.OFF.Dimension?
        if rest == "nOFF" {
            dimension = Geomview.OFF.Dimension(try integer(.dimension))
            guard dimension != nil else { throw Geomview.OFF.Error(.dimension, at: place) }
        }
        try binary()
        return (Geomview.OFF.Header(prefixes, dimension: dimension, encoding: encoding), try count())
    }

    private mutating func binary() throws(Geomview.OFF.Error) {
        var ahead = self
        guard ahead.word() == "BINARY" else { return }
        self = ahead
        guard isAtEndOfLine() else { throw Geomview.OFF.Error(.keyword, at: place) }
        guard rest.popFirst() != nil else { throw Geomview.OFF.Error(.truncated, at: place) }
        encoding = .binary
    }

    internal mutating func end() throws(Geomview.OFF.Error) {
        let place = place
        guard word() == nil else { throw Geomview.OFF.Error(.excess, at: encoding == .binary ? place : self.place) }
    }
}

extension Geomview.OFF.Scanner {
    internal mutating func integer(_ reason: Geomview.OFF.Error.Reason) throws(Geomview.OFF.Error) -> Int32 {
        if encoding == .binary { return Int32(bitPattern: try field()) }
        guard let number = Int32(try required()) else { throw Geomview.OFF.Error(reason, at: place) }
        return number
    }

    internal mutating func count() throws(Geomview.OFF.Error) -> Int {
        let place = place
        let count = try integer(.count)
        guard count >= 0 else { throw Geomview.OFF.Error(.count, at: encoding == .binary ? place : self.place) }
        return Int(count)
    }

    private mutating func real() throws(Geomview.OFF.Error) -> Double {
        let place = place
        if encoding == .binary {
            let number = Float(bitPattern: try field())
            guard number.isFinite else { throw Geomview.OFF.Error(.number, at: place) }
            return Double(number)
        }
        guard let number = Self.real(try required()) else { throw Geomview.OFF.Error(.number, at: self.place) }
        return number
    }

    fileprivate static func real(_ word: String) -> Double? {
        let plain = word.utf8.allSatisfy { (0x30...0x39).contains($0) || [0x2B, 0x2D, 0x2E, 0x45, 0x65].contains($0) }
        guard plain, let number = Double(word), number.isFinite else { return nil }
        return number
    }
}

extension Geomview.OFF.Scanner {
    internal mutating func vertex(_ header: Geomview.OFF.Header) throws(Geomview.OFF.Error) -> Geomview.OFF.Vertex {
        var position: [Double] = []
        position.reserveCapacity(min(header.components, rest.count))
        while position.count < header.components { position.append(try real()) }
        var vertex = Geomview.OFF.Vertex(position)
        if header.prefixes.contains(.normal) {
            vertex.normal = Vector(x: try real(), y: try real(), z: try real())
        }
        if header.prefixes.contains(.color) {
            vertex.color = Geomview.OFF.Vertex.Color(
                red: try real(),
                green: try real(),
                blue: try real(),
                alpha: try real()
            )
        }
        if header.prefixes.contains(.texture) { vertex.texture = Point(x: try real(), y: try real()) }
        return vertex
    }

    internal mutating func face(among vertices: Int) throws(Geomview.OFF.Error) -> Geomview.OFF.Face {
        var place = place
        let corners = try integer(.corners)
        guard corners > 0 else { throw Geomview.OFF.Error(.corners, at: encoding == .binary ? place : self.place) }
        var indices: [Index<Geomview.OFF.Vertex>] = []
        indices.reserveCapacity(min(Int(corners), rest.count))
        for _ in 0..<corners {
            place = self.place
            let index = Int(try integer(.index))
            guard index >= 0, index < vertices else {
                throw Geomview.OFF.Error(.index, at: encoding == .binary ? place : self.place)
            }
            indices.append(Index(_unchecked: Ordinal(UInt(index))))
        }
        return Geomview.OFF.Face(indices, color: encoding == .binary ? try components() : try words())
    }

    private mutating func components() throws(Geomview.OFF.Error) -> Geomview.OFF.Face.Color? {
        let place = place
        switch try integer(.color) {
        case 0: return nil

        case 1:
            guard let index = Int(exactly: try real()), index >= 0 else { throw Geomview.OFF.Error(.color, at: place) }
            return .index(Index(_unchecked: Ordinal(UInt(index))))

        case 3: return .reals(red: try real(), green: try real(), blue: try real())
        case 4: return .reals(red: try real(), green: try real(), blue: try real(), alpha: try real())
        default: throw Geomview.OFF.Error(.color, at: place)
        }
    }

    private mutating func words() throws(Geomview.OFF.Error) -> Geomview.OFF.Face.Color? {
        var words: [String] = []
        while !isAtEndOfLine(), let word = word() { words.append(word) }
        guard !words.isEmpty else { return nil }
        guard let color = Geomview.OFF.Face.Color(words) else { throw Geomview.OFF.Error(.color, at: place) }
        return color
    }
}

extension Geomview.OFF.Face.Color {
    fileprivate init?(_ words: [String]) {
        let integers = words.compactMap { Int32($0) }
        if words.count == 1 {
            guard let index = integers.first, index >= 0 else { return nil }
            self = .index(Index(_unchecked: Ordinal(UInt(index))))
            return
        }
        guard words.count <= 4 else { return nil }
        if integers.count == words.count {
            let levels = integers.compactMap { UInt8(exactly: $0) }
            guard levels.count >= 3, levels.count == words.count else { return nil }
            self = .integers(
                red: levels[0],
                green: levels[1],
                blue: levels[2],
                alpha: levels.count == 4 ? levels[3] : nil
            )
        } else {
            let levels = words.compactMap(Geomview.OFF.Scanner.real)
            guard levels.count >= 3, levels.count == words.count else { return nil }
            self = .reals(red: levels[0], green: levels[1], blue: levels[2], alpha: levels.count == 4 ? levels[3] : nil)
        }
    }
}
