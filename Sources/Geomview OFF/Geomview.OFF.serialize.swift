internal import Binary
public import Byte

extension Geomview.OFF {
    public func serialize() -> [Byte] {
        write(number: { "\($0)" }, pause: { _ in })
    }

    public func serialize(
        isCancelled: () -> Bool = { false },
        number: (Double) -> String
    ) throws(Error) -> [Byte] {
        try write(number: number) { place throws(Error) in
            if isCancelled() { throw Error(.cancelled, at: place) }
        }
    }

    internal static var pace: Int { 512 }

    private func write<Failure: Swift::Error>(
        number: (Double) -> String,
        pause: (Error.Place) throws(Failure) -> Void
    ) throws(Failure) -> [Byte] {
        var output: [Byte] = []
        for comment in comments {
            Self.append("#", to: &output)
            output += comment.bytes
            Self.append("\n", to: &output)
        }
        Self.append(header.keyword, to: &output)
        switch header.encoding {
        case .ascii: try text(into: &output, number: number, pause: pause)
        case .binary: try binary(into: &output, pause: pause)
        }
        return output
    }
}

extension Geomview.OFF {
    private static func append(_ text: String, to output: inout [Byte]) {
        output.append(contentsOf: text.utf8.lazy.map(Byte.init(bitPattern:)))
    }

    private func text<Failure: Swift::Error>(
        into output: inout [Byte],
        number: (Double) -> String,
        pause: (Error.Place) throws(Failure) -> Void
    ) throws(Failure) {
        var text = header.dimension.map { "\n\($0.value)" } ?? ""
        text += "\n\(vertices.count) \(faces.count) 0\n"
        func pass() {
            output += Array(utf8: text)
            text = ""
        }
        for (index, vertex) in vertices.enumerated() {
            if index.isMultiple(of: Self.pace) {
                try pause(.vertex(index))
                pass()
            }
            var separator = ""
            func append(_ word: String) {
                text += separator
                text += word
                separator = " "
            }
            for coordinate in vertex.position { append(number(coordinate)) }
            if let normal = vertex.normal {
                append(number(normal.x))
                append(number(normal.y))
                append(number(normal.z))
            }
            if let color = vertex.color {
                append(Self.real(color.red))
                append(Self.real(color.green))
                append(Self.real(color.blue))
                append(Self.real(color.alpha))
            }
            if let texture = vertex.texture {
                append(number(texture.x))
                append(number(texture.y))
            }
            text += "\n"
        }
        for (index, face) in faces.enumerated() {
            if index.isMultiple(of: Self.pace) {
                try pause(.face(index))
                pass()
            }
            func append(_ word: String) {
                text += " "
                text += word
            }
            text += String(face.vertices.count)
            for index in face.vertices { append(String(Int(bitPattern: index))) }
            switch face.color {
            case nil: break
            case .index(let index): append(String(Int(bitPattern: index)))

            case .integers(let red, let green, let blue, let alpha):
                append("\(red) \(green) \(blue)")
                if let alpha { append(String(alpha)) }

            case .reals(let red, let green, let blue, let alpha):
                append(Self.real(red))
                append(Self.real(green))
                append(Self.real(blue))
                if let alpha { append(Self.real(alpha)) }
            }
            text += "\n"
        }
        pass()
    }

    private static func real(_ number: Double) -> String {
        let text = "\(number)"
        guard !text.utf8.contains(0x2E), let mark = text.utf8.firstIndex(of: 0x65) else { return text }
        return text[..<mark] + ".0" + text[mark...]
    }

    private func binary<Failure: Swift::Error>(
        into output: inout [Byte],
        pause: (Error.Place) throws(Failure) -> Void
    ) throws(Failure) {
        if let dimension = header.dimension { Self.append(" \(dimension.value)", to: &output) }
        Self.append(" BINARY\n", to: &output)
        for count in [vertices.count, faces.count, 0] { Self.append(count, to: &output) }
        for (index, vertex) in vertices.enumerated() {
            if index.isMultiple(of: Self.pace) { try pause(.vertex(index)) }
            Self.append(vertex.numbers, to: &output)
        }
        for (index, face) in faces.enumerated() {
            if index.isMultiple(of: Self.pace) { try pause(.face(index)) }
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
