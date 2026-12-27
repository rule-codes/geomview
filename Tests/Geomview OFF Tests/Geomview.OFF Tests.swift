import Byte
import Geomview_OFF
import Point
import Testing
import Vector

@Suite
struct `Geomview.OFF Tests` {
    fileprivate typealias OFF = Geomview.OFF

    fileprivate static func parse(_ text: String) throws(OFF.Error) -> OFF { try OFF.parse(Array(utf8: text)) }

    fileprivate static func failure(_ bytes: [Byte]) -> OFF.Error? {
        do throws(OFF.Error) {
            _ = try OFF.parse(bytes)
            return nil
        } catch {
            return error
        }
    }

    fileprivate static func failure(_ text: String) -> OFF.Error? { failure(Array(utf8: text)) }

    fileprivate static func binary(_ keyword: String, _ words: [UInt32]) -> [Byte] {
        Array(utf8: keyword) + words.flatMap { word in [24, 16, 8, 0].map { Byte(UInt8(truncatingIfNeeded: word >> $0)) } }
    }

    fileprivate static func vertices(_ count: Int) -> [OFF.Vertex] {
        (0..<count).map { OFF.Vertex([Double($0), 0, 0]) }
    }

    fileprivate static let triangle = "0 0 0\n1 0 0\n0 1 0\n"
}

extension `Geomview.OFF Tests` {
    @Test
    func `The syntax of the manual is read, with vertices and faces in order`() throws {
        let document = try Self.parse("OFF\n4 2 5\n0 0 0\n1 0 0\n1 1 .5\n0. 1 -2e-1\n3 0 1 2\n4 0 1 2 3\n")
        #expect(document.header == OFF.Header())
        #expect(document.vertices.map(\.position) == [[0, 0, 0], [1, 0, 0], [1, 1, 0.5], [0, 1, -0.2]])
        #expect(document.faces == [OFF.Face([0, 1, 2]), OFF.Face([0, 1, 2, 3])])
    }

    @Test
    func `The box of the manual's example module is read`() throws {
        let document = try Self.parse(
            """
            OFF
            8 6 12

            -.5 -.5 -.5     # 0
            .5 -.5 -.5      # 1
            .5  .5 -.5      # 2
            -.5  .5 -.5     # 3
            -.5 -.5  .5     # 4
            .5 -.5  .5      # 5
            .5  .5  .5      # 6
            -.5  .5  .5     # 7

            4 0 1 2 3
            4 4 5 6 7
            4 2 3 7 6
            4 0 1 5 4
            4 0 4 7 3
            4 1 2 6 5

            """
        )
        #expect(document.vertices.map(\.position).suffix(2) == [[0.5, 0.5, 0.5], [-0.5, 0.5, 0.5]])
        #expect(document.faces.map(\.vertices.count) == [4, 4, 4, 4, 4, 4])
        #expect(document.faces.last == OFF.Face([1, 2, 6, 5]))
        #expect(document.comments.map(\.description) == (0..<8).map { " \($0)" })
        #expect(try OFF.parse(document.serialize()) == document)
    }

    @Test(
        arguments: [
            ("", nil), (" 7", .index(7)), (" 255 0 10", .integers(red: 255, green: 0, blue: 10)),
            (" 1 2 3 4", .integers(red: 1, green: 2, blue: 3, alpha: 4)), (" .7 0 0", .reals(red: 0.7, green: 0, blue: 0)),
            (" 1.0 0.0 0.0 0.5", .reals(red: 1, green: 0, blue: 0, alpha: 0.5)),
        ] as [(String, Geomview.OFF.Face.Color?)]
    )
    func `A face has a colour in each form of the manual`(_ text: String, _ color: Geomview.OFF.Face.Color?) throws {
        for ending in ["", "\n", "\r\n", "\r", "# red", " # 1 2 3\n"] {
            let document = try Self.parse("OFF 3 1 0\n\(Self.triangle)3 0 1 2\(text)\(ending)")
            #expect(document.faces == [OFF.Face([0, 1, 2], color: color)])
            #expect(try OFF.parse(document.serialize()) == document)
        }
    }

    @Test
    func `The colour ends with its line and corners may cross one`() throws {
        let document = try Self.parse("OFF 3 2 0\n\(Self.triangle)3 0\n1 2 9\n3 2 1 0\n")
        #expect(document.faces == [OFF.Face([0, 1, 2], color: .index(9)), OFF.Face([2, 1, 0])])
    }

    @Test
    func `A vertex holds position, normal, colour and texture in that order`() throws {
        let document = try Self.parse("STCN4OFF\n1 0 0\n1 2 3 4  0 0 1  .1 .2 .3 .4  .5 .6\n")
        #expect(document.header.prefixes == [.texture, .color, .normal, .homogeneous])
        #expect(
            document.vertices == [
                OFF.Vertex(
                    [1, 2, 3, 4],
                    normal: Vector(x: 0, y: 0, z: 1),
                    color: OFF.Vertex.Color(red: 0.1, green: 0.2, blue: 0.3, alpha: 0.4),
                    texture: Point(x: 0.5, y: 0.6)
                )
            ]
        )
    }

    @Test(arguments: [("nOFF", 5), ("4nOFF", 6)])
    func `A space of n dimensions has n numbers a vertex, and one more under 4`(_ keyword: String, _ count: Int) throws {
        let numbers = (0..<count).map(String.init).joined(separator: " ")
        let document = try Self.parse("\(keyword)\n5\n1 0 0\n\(numbers)\n")
        #expect(document.header.keyword == keyword)
        #expect(document.header.dimension == OFF.Dimension(5))
        #expect(document.vertices.map(\.position) == [(0..<count).map(Double.init)])
    }

    @Test
    func `The keyword is optional`() throws {
        #expect(try Self.parse("3 1 0\n\(Self.triangle)3 0 1 2\n") == Self.parse("OFF 3 1 0\n\(Self.triangle)3 0 1 2\n"))
    }

    @Test
    func `Comments are kept in order and written before the keyword`() throws {
        let document = try Self.parse("# first\nOFF # second\r\n1 0 0\n#\n1 2 3#last")
        #expect(document.comments.map(\.description) == [" first", " second", "", "last"])
        #expect(document.serialize() == Array(utf8: "# first\n# second\n#\n#last\nOFF\n1 0 0\n1.0 2.0 3.0\n"))
        #expect(try OFF.parse(document.serialize()) == document)
        #expect(OFF.Comment("two\nlines") == nil)
    }
}

extension `Geomview.OFF Tests` {
    fileprivate static let subsets: [Set<Geomview.OFF.Prefix>] = (0..<16).map { bits in
        Set(Geomview.OFF.Prefix.allCases.enumerated().filter { bits & (1 << $0.offset) != 0 }.map(\.element))
    }

    @Test(arguments: Geomview.OFF.Encoding.allCases, [nil, Geomview.OFF.Dimension(4)])
    func `Every keyword comes back in both encodings`(
        _ encoding: Geomview.OFF.Encoding,
        _ dimension: Geomview.OFF.Dimension?
    ) throws {
        for prefixes in Self.subsets {
            let count = (dimension == nil ? 3 : 4) + (prefixes.contains(.homogeneous) ? 1 : 0)
            let vertex = OFF.Vertex(
                (0..<count).map { Double($0) + 0.5 },
                normal: prefixes.contains(.normal) ? Vector(x: 0, y: 1, z: 0) : nil,
                color: prefixes.contains(.color) ? OFF.Vertex.Color(red: 1, green: 0.5, blue: 0, alpha: 0.25) : nil,
                texture: prefixes.contains(.texture) ? Point(x: 0.5, y: 1) : nil
            )
            let document = try OFF(
                header: OFF.Header(prefixes, dimension: dimension, encoding: encoding),
                comments: [try #require(OFF.Comment(" made by hand"))],
                vertices: [vertex, vertex],
                faces: [
                    OFF.Face([0]), OFF.Face([1, 0], color: .index(3)),
                    OFF.Face([0, 1, 0], color: .reals(red: 1, green: 0.5, blue: 0)),
                    OFF.Face([0, 1, 0, 1, 0], color: .reals(red: 1, green: 0.5, blue: 0, alpha: 0.25)),
                ]
            )
            #expect(try OFF.parse(document.serialize()) == document)
        }
    }

    @Test
    func `The binary faces of the manual are read and written`() throws {
        let positions: [UInt32] = (0..<18).map { Float($0).bitPattern }.flatMap { [$0, 0, 0] }
        let plain: [UInt32] = [3, 17, 5, 9, 0]
        let red: [UInt32] = [3, 17, 5, 9, 4, 0x3F80_0000, 0, 0, 0x3F80_0000]
        let words: [UInt32] = [18, 2, 0] + positions + plain + red
        let document = try OFF.parse(Self.binary("OFF BINARY      # binary-format \"OFF\" data follows \n", words))
        #expect(document.vertices == Self.vertices(18))
        #expect(
            document.faces == [
                OFF.Face([17, 5, 9]), OFF.Face([17, 5, 9], color: .reals(red: 1, green: 0, blue: 0, alpha: 1)),
            ]
        )
        let written = try OFF(header: document.header, vertices: document.vertices, faces: document.faces)
        #expect(written.serialize() == Self.binary("OFF BINARY\n", words))
    }

    @Test
    func `Integers of a colour become parts of one in the binary form`() throws {
        let document = try OFF(
            header: OFF.Header(encoding: .binary),
            vertices: Self.vertices(1),
            faces: [OFF.Face([0], color: .integers(red: 255, green: 0, blue: 51, alpha: 255))]
        )
        let color = OFF.Face.Color.reals(red: 1, green: 0, blue: Double(Float(0.2)), alpha: 1)
        #expect(try OFF.parse(document.serialize()).faces.map(\.color) == [color])
        let opaque = try OFF(
            header: document.header,
            vertices: document.vertices,
            faces: [OFF.Face([0], color: .integers(red: 0, green: 255, blue: 0))]
        )
        let green = OFF.Face.Color.reals(red: 0, green: 1, blue: 0)
        #expect(try OFF.parse(opaque.serialize()).faces.map(\.color) == [green])
    }
}

extension `Geomview.OFF Tests` {
    @Test
    func `A text cut short anywhere is refused at its last line`() {
        let words = "OFF 3 1 0 0 0 0 1 0 0 0 1 0 3 0 1 2".split(separator: " ")
        for count in words.indices {
            let failure = Self.failure(words.prefix(count).joined(separator: "\n"))
            #expect(failure == OFF.Error(.truncated, at: .line(max(count, 1))))
        }
        #expect(Self.failure(words.joined(separator: "\n")) == nil)
    }

    @Test
    func `A binary file cut short anywhere is refused at a byte`() throws {
        let document = try OFF(
            header: OFF.Header(encoding: .binary),
            vertices: Self.vertices(3),
            faces: [OFF.Face([0, 1, 2], color: .reals(red: 1, green: 0, blue: 0))]
        )
        let bytes = document.serialize()
        for count in 11..<bytes.count {
            let place = OFF.Error.Place.byte(11 + (count - 11) / 4 * 4)
            #expect(Self.failure(Array(bytes.prefix(count))) == OFF.Error(.truncated, at: place))
        }
        #expect(Self.failure(bytes + Array(utf8: "\n")) == nil)
        #expect(Self.failure(bytes + Array(utf8: "x")) == OFF.Error(.excess, at: .byte(bytes.count)))
    }

    @Test(
        arguments: [
            ("OFF\n2 1 0\n0 0 0\n1 0 0\n0 1 0\n3 0 1 2\n", .corners, 5),
            ("OFF\n3 2 0\n0 0 0\n1 0 0\n0 1 0\n3 0 1 2\n", .truncated, 7),
            ("OFF\n3 0 0\n0 0 0\n1 0 0\n0 1 0\n3 0 1 2\n", .excess, 6), ("OFF\n-1 0 0\n", .count, 2),
            ("OFF\n1 x 0\n", .count, 2), ("OFF\n1 0\n0 0 0\n", .truncated, 4), ("\nNCOFF\n0 0 0\n", .keyword, 2),
            ("off 0 0 0\n", .keyword, 1), ("-1 0 0\n", .count, 1), ("OFF BINARY", .truncated, 1), ("OFF BINARY 0 0 0\n", .keyword, 1), ("nOFF\n0\n0 0 0\n", .dimension, 2),
            ("OFF 1 0 0\n0 0\nnan\n", .number, 3), ("OFF 1 0 0\n0 0 0x1\n", .number, 2), ("OFF\r\n1 0 0\r\n0 x 0\r\n", .number, 3),
            ("OFF\r1 0 0\r0 x 0\r", .number, 3),
            ("OFF 1 0 0\n0 0 1e999\n", .number, 2), ("OFF 1 1 0\n0 0 0\n1 1\n", .index, 3),
            ("OFF 1 1 0\n0 0 0\n1 -1\n", .index, 3), ("OFF 1 1 0\n0 0 0\n0\n", .corners, 3),
            ("OFF 1 1 0\n0 0 0\n1 0 1 2\n", .color, 3), ("OFF 1 1 0\n0 0 0\n1 0 .1 .2\n", .color, 3), ("OFF 1 1 0\n0 0 0\n1 0 1 2 3 4 5\n", .color, 3),
            ("OFF 1 1 0\n0 0 0\n1 0 256 0 0\n", .color, 3), ("OFF 1 1 0\n0 0 0\n1 0 0.5\n", .color, 3),
            ("OFF 1 1 0\n0 0 0\n1 0 0.5 0 red\n", .color, 3), ("OFF 1 1 0\n0 0 0\n1 0 -1\n", .color, 3),
            ("OFF 2147483647 0 0\n0 0 0\n", .truncated, 3), ("nOFF 2147483647 0 0 0", .dimension, 1),
        ] as [(String, Geomview.OFF.Error.Reason, Int)]
    )
    func `What does not fit is refused with its line`(_ text: String, _ reason: Geomview.OFF.Error.Reason, _ line: Int) {
        #expect(Self.failure(text) == OFF.Error(reason, at: .line(line)))
    }

    @Test(
        arguments: [
            ([UInt32.max, 0, 0], .count, 11), ([1, 0, 0, 0x7FC0_0000, 0, 0], .number, 23),
            ([1, 1, 0, 0, 0, 0, 0], .corners, 35), ([1, 1, 0, 0, 0, 0, 1, 1], .index, 39),
            ([1, 1, 0, 0, 0, 0, 1, 0, 2, 0, 0], .color, 43), ([1, 1, 0, 0, 0, 0, 1, 0, 1, 0x3F00_0000], .color, 43),
            ([1, 1, 0, 0, 0, 0, 1, 0, 1, 0xBF80_0000], .color, 43),
            ([1, 1, 0, 0, 0, 0, 1, 0, 1, 0x5F00_0000], .color, 43),
        ] as [([UInt32], Geomview.OFF.Error.Reason, Int)]
    )
    func `What does not fit in a binary file is refused with its byte`(
        _ words: [UInt32],
        _ reason: Geomview.OFF.Error.Reason,
        _ byte: Int
    ) {
        #expect(Self.failure(Self.binary("OFF BINARY\n", words)) == OFF.Error(reason, at: .byte(byte)))
    }

    @Test
    func `A document that cannot be written is not made`() {
        let point = OFF.Vertex([0, 0, 0])
        #expect(throws: OFF.Error(.form, at: .vertex(1))) { try OFF(vertices: [point, OFF.Vertex([0, 0])], faces: []) }
        #expect(throws: OFF.Error(.form, at: .vertex(0))) {
            try OFF(header: OFF.Header([.normal]), vertices: [point], faces: [])
        }
        #expect(throws: OFF.Error(.number, at: .vertex(0))) {
            try OFF(vertices: [OFF.Vertex([0, 0, .infinity])], faces: [])
        }
        #expect(throws: OFF.Error(.number, at: .vertex(0))) {
            try OFF(header: OFF.Header(encoding: .binary), vertices: [OFF.Vertex([0, 0, 1e300])], faces: [])
        }
        #expect(throws: OFF.Error(.corners, at: .face(0))) { try OFF(vertices: [point], faces: [OFF.Face([])]) }
        #expect(throws: OFF.Error(.index, at: .face(0))) { try OFF(vertices: [point], faces: [OFF.Face([1])]) }
        #expect(throws: OFF.Error(.color, at: .face(0))) {
            try OFF(vertices: [point], faces: [OFF.Face([0], color: .reals(red: .nan, green: 0, blue: 0))])
        }
        #expect(throws: OFF.Error(.color, at: .face(0))) {
            try OFF(
                header: OFF.Header(encoding: .binary),
                vertices: [point],
                faces: [OFF.Face([0], color: .index(16_777_217))]
            )
        }
    }

    @Test(arguments: OFF.Encoding.allCases, [UInt(Int32.max) + 1, UInt(Int.max) + 1, UInt.max])
    func `An index above every count of the format is refused`(_ encoding: Geomview.OFF.Encoding, _ number: UInt) {
        let header = OFF.Header(encoding: encoding)
        let point = OFF.Vertex([0, 0, 0])
        #expect(throws: OFF.Error(.index, at: .face(0))) {
            try OFF(header: header, vertices: [point], faces: [OFF.Face([Index(_unchecked: Ordinal(number))])])
        }
        guard encoding == .ascii || number > UInt(Int.max) else { return }
        #expect(throws: OFF.Error(.color, at: .face(0))) {
            let color = OFF.Face.Color.index(Index(_unchecked: Ordinal(number)))
            _ = try OFF(header: header, vertices: [point], faces: [OFF.Face([0], color: color)])
        }
    }
}

extension `Geomview.OFF Tests` {
    fileprivate static func cancelling(at question: Int) -> () -> Bool {
        var asked = 0
        return {
            asked += 1
            return asked == question
        }
    }

    @Test
    func `The caller chooses how a text writes its numbers, and a real colour keeps its point`() throws {
        let document = try OFF(
            header: OFF.Header([.color]),
            vertices: [OFF.Vertex([1, 0.5, 0], color: OFF.Vertex.Color(red: 1, green: 0, blue: 1e-7))],
            faces: [OFF.Face([0], color: .reals(red: 2e-7, green: 1, blue: 0))]
        )
        let bytes = try document.serialize { Int(exactly: $0).map(String.init) ?? "\($0)" }
        #expect(bytes == Array(utf8: "COFF\n1 1 0\n1 0.5 0 1.0 0.0 1.0e-07 1.0\n1 0 2.0e-07 1.0 0.0\n"))
        #expect(try OFF.parse(bytes) == document)
        #expect(try OFF.parse(document.serialize()) == document)
    }

    @Test(arguments: OFF.Encoding.allCases)
    func `Reading and writing stop when they are cancelled`(_ encoding: Geomview.OFF.Encoding) throws {
        let header = OFF.Header(encoding: encoding)
        let points = try OFF(header: header, vertices: Self.vertices(2000), faces: [])
        let faces = [OFF.Face](repeating: OFF.Face([0]), count: 2000)
        let dots = try OFF(header: header, vertices: Self.vertices(1), faces: faces)
        for (document, question, line, byte, place) in [
            (points, 2, 514, 23 + 512 * 12, .vertex(512)), (dots, 3, 515, 23 + 12 + 512 * 12, .face(512)),
        ] as [(OFF, Int, Int, Int, OFF.Error.Place)] {
            let stopped = encoding == .binary ? OFF.Error.Place.byte(byte) : .line(line)
            #expect(throws: OFF.Error(.cancelled, at: stopped)) {
                try OFF.parse(document.serialize(), isCancelled: Self.cancelling(at: question))
            }
            #expect(throws: OFF.Error(.cancelled, at: place)) {
                try document.serialize(isCancelled: Self.cancelling(at: question)) { "\($0)" }
            }
        }
    }
}
