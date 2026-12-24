internal import Binary
public import Byte

extension Geomview.OFF {
    public func serialize() -> [Byte] {
        var output: [Byte] = []
        for comment in comments {
            Self.append("#", to: &output)
            output += comment.bytes
            Self.append("\n", to: &output)
        }
        Self.append(header.keyword, to: &output)
        switch header.encoding {
        case .ascii: text(into: &output)
        case .binary: binary(into: &output)
        }
        return output
    }
}

extension Geomview.OFF {
    private static func append(_ text: String, to output: inout [Byte]) {
        output.append(contentsOf: text.utf8.lazy.map(Byte.init(bitPattern:)))
    }

    private func text(into output: inout [Byte]) {
        if let dimension = header.dimension { Self.append("\n\(dimension.value)", to: &output) }
        Self.append("\n\(vertices.count) \(faces.count) 0\n", to: &output)
        for vertex in vertices {
            var separator = ""
            for number in vertex.numbers {
                Self.append("\(separator)\(number)", to: &output)
                separator = " "
            }
            Self.append("\n", to: &output)
        }
        for face in faces {
            Self.append("\(face.vertices.count)", to: &output)
            for index in face.vertices { Self.append(" \(Int(bitPattern: index))", to: &output) }
            switch face.color {
            case nil: break

            case .index(let index): Self.append(" \(Int(bitPattern: index))", to: &output)

            case .integers(let red, let green, let blue, let alpha):
                Self.append(" \(red) \(green) \(blue)", to: &output)
                if let alpha { Self.append(" \(alpha)", to: &output) }

            case .reals(let red, let green, let blue, let alpha):
                Self.append(" \(red) \(green) \(blue)", to: &output)
                if let alpha { Self.append(" \(alpha)", to: &output) }
            }
            Self.append("\n", to: &output)
        }
    }

    private func binary(into output: inout [Byte]) {
        if let dimension = header.dimension { Self.append(" \(dimension.value)", to: &output) }
        Self.append(" BINARY\n", to: &output)
        for count in [vertices.count, faces.count, 0] { Self.append(count, to: &output) }
        for vertex in vertices { Self.append(vertex.numbers, to: &output) }
        for face in faces {
            Self.append(face.vertices.count, to: &output)
            for index in face.vertices { Self.append(Int(bitPattern: index), to: &output) }
            let components = face.color?.components ?? []
            Self.append(components.count, to: &output)
            Self.append(components, to: &output)
        }
    }

    private static func append(_ count: Int, to output: inout [Byte]) {
        Int32(count).bytes(into: &output, endianness: .big)
    }

    private static func append(_ numbers: [Double], to output: inout [Byte]) {
        for number in numbers { Float(number).bytes(into: &output, endianness: .big) }
    }
}

extension Geomview.OFF.Face.Color {
    fileprivate var components: [Double] {
        switch self {
        case .index(let index): [Double(Int(bitPattern: index))]

        case .integers(let red, let green, let blue, let alpha):
            ([red, green, blue] + (alpha.map { [$0] } ?? [])).map { Double($0) / 255 }

        case .reals(let red, let green, let blue, let alpha): [red, green, blue] + (alpha.map { [$0] } ?? [])
        }
    }
}
