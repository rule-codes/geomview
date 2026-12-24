extension Geomview.OFF {
    @frozen public struct Header: Hashable, Sendable {
        public let prefixes: Set<Prefix>
        public let dimension: Dimension?
        public let encoding: Encoding

        public init(_ prefixes: Set<Prefix> = [], dimension: Dimension? = nil, encoding: Encoding = .ascii) {
            self.prefixes = prefixes
            self.dimension = dimension
            self.encoding = encoding
        }
    }
}

extension Geomview.OFF.Header {
    public var keyword: String {
        var keyword = ""
        for prefix in Geomview.OFF.Prefix.allCases where prefixes.contains(prefix) { keyword += prefix.rawValue }
        return keyword + (dimension == nil ? "OFF" : "nOFF")
    }

    internal var components: Int {
        Int(dimension?.value ?? 3) + (prefixes.contains(.homogeneous) ? 1 : 0)
    }

    internal func refusal(of vertex: Geomview.OFF.Vertex) -> Geomview.OFF.Error.Reason? {
        guard vertex.position.count == components,
            prefixes.contains(.normal) == (vertex.normal != nil),
            prefixes.contains(.color) == (vertex.color != nil),
            prefixes.contains(.texture) == (vertex.texture != nil)
        else { return .form }
        return vertex.numbers.allSatisfy(holds) ? nil : .number
    }

    internal func refusal(of face: Geomview.OFF.Face, among vertices: Int) -> Geomview.OFF.Error.Reason? {
        guard !face.vertices.isEmpty else { return .corners }
        guard face.vertices.allSatisfy({ Int(bitPattern: $0) < vertices }) else { return .index }
        switch face.color {
        case nil, .integers: return nil

        case .index(let index):
            guard encoding == .binary else { return nil }
            return Float(exactly: Int(bitPattern: index)) == nil ? .color : nil

        case .reals(let red, let green, let blue, let alpha):
            return [red, green, blue, alpha ?? 0].allSatisfy(holds) ? nil : .color
        }
    }

    private func holds(_ number: Double) -> Bool {
        encoding == .binary ? Float(number).isFinite : number.isFinite
    }
}
