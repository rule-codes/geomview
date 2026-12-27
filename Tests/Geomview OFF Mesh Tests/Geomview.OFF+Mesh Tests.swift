#if Mesh
    import Geomview_OFF
    import Geomview_OFF_Mesh
    import Mesh
    import Point
    import Testing

    @Suite
    struct `Geomview.OFF+Mesh Tests` {
        @Test(arguments: Geomview.OFF.Encoding.allCases)
        func `A box goes there and back`(_ encoding: Geomview.OFF.Encoding) throws {
            let box = Mesh<Point<3, Float>>.box(lower: Point(x: 0, y: -1, z: 0.1), upper: Point(x: 1, y: 2, z: 3))
            let document = try Geomview.OFF(box, encoding: encoding)
            #expect(document.vertices.count == 8)
            #expect(document.faces.count == 6)
            #expect(try Mesh(Geomview.OFF.parse(document.serialize())) == box)
        }

        @Test
        func `A triangle becomes a face of three corners`() throws {
            let document = try Geomview.OFF.parse(Array(utf8: "OFF 3 1 0  0 0 0  1 0 0  0 1 0  3 2 0 1"))
            let mesh = try Mesh<Point<3, Double>>(document)
            #expect(mesh.faces.map(\.vertices) == [[2, 0, 1]])
        }

        @Test
        func `The text form keeps every digit of a double`() throws {
            let box = Mesh<Point<3, Double>>.box(lower: Point(x: 0, y: -1, z: 0.1), upper: Point(x: 1, y: 2, z: 3))
            #expect(try Mesh(Geomview.OFF.parse(Geomview.OFF(box).serialize())) == box)
        }

        @Test(arguments: ["4OFF 1 0 0  2 4 6 2", "4nOFF 3 1 0 0  2 2 4 6", "nOFF 3 1 0 0  1 2 3"])
        func `The homogeneous component divides the others`(_ text: String) throws {
            let mesh = try Mesh<Point<3, Double>>(Geomview.OFF.parse(Array(utf8: text)))
            #expect(mesh.vertices == [Point(x: 1, y: 2, z: 3)])
        }

        @Test(
            arguments: [
                ("nOFF 4 1 0 0  1 2 3 4", .dimension, .header), ("4OFF 1 0 0  1 2 3 0", .divisor, .vertex(0)),
                ("4nOFF 3 1 0 0  0 1 2 3", .divisor, .vertex(0)),
                ("OFF 2 1 0  0 0 0  1 1 1  2 0 1", .corners, .face(0)),
            ] as [(String, Geomview.OFF.Error.Reason, Geomview.OFF.Error.Place)]
        )
        func `A document that is no mesh in space is refused`(
            _ text: String,
            _ reason: Geomview.OFF.Error.Reason,
            _ place: Geomview.OFF.Error.Place
        ) throws {
            let document = try Geomview.OFF.parse(Array(utf8: text))
            #expect(throws: Geomview.OFF.Error(reason, at: place)) { try Mesh<Point<3, Double>>(document) }
        }

        @Test
        func `A mesh with a point at infinity has no document`() {
            let box = Mesh<Point<3, Double>>.box(lower: Point(x: 0, y: 0, z: 0), upper: Point(x: .infinity, y: 1, z: 1))
            #expect(throws: Geomview.OFF.Error(.number, at: .vertex(1))) { try Geomview.OFF(box) }
        }
    }
#endif
