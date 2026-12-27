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
            output.append(utf8: "#")
            output += comment.bytes
            output.append(utf8: "\n")
        }
        output.append(utf8: header.keyword)
        switch header.encoding {
        case .ascii: try text(into: &output, number: number, pause: pause)
        case .binary: try binary(into: &output, pause: pause)
        }
        return output
    }
}

extension Geomview.OFF {
    private func text<Failure: Swift::Error>(
        into output: inout [Byte],
        number: (Double) -> String,
        pause: (Error.Place) throws(Failure) -> Void
    ) throws(Failure) {
        if let dimension = header.dimension { output.append(utf8: "\n\(dimension.value)") }
        output.append(utf8: "\n\(vertices.count) \(faces.count) 0\n")
        for (index, vertex) in vertices.enumerated() {
            if index.isMultiple(of: Self.pace) { try pause(.vertex(index)) }
            var separator = ""
            func append(_ word: String) {
                output.append(utf8: separator)
                output.append(utf8: word)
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
            output.append(utf8: "\n")
        }
        for (index, face) in faces.enumerated() {
            if index.isMultiple(of: Self.pace) { try pause(.face(index)) }
            func append(_ word: String) {
                output.append(utf8: " ")
                output.append(utf8: word)
            }
            output.append(utf8: String(face.vertices.count))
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
            output.append(utf8: "\n")
        }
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
        if let dimension = header.dimension { output.append(utf8: " \(dimension.value)") }
        output.append(utf8: " BINARY\n")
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
        Int32(truncatingIfNeeded: count).bytes(into: &output, endianness: .big)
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
