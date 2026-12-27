#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geomview_OFF
    import Testing

    extension Allocations {
        @Test
        func `A document is checked without a copy and written`() throws {
            let header = Geomview.OFF.Header(encoding: .binary)
            let vertices = [[0, 0, 0], [1, 0, 0], [0, 1, 0]].map { Geomview.OFF.Vertex($0) }
            let faces = [Geomview.OFF.Face([0, 1, 2])]
            let document = try Geomview.OFF(header: header, vertices: vertices, faces: faces)
            Self.record("Geomview.OFF.init(header:comments:vertices:faces:)", expected: 0) {
                do throws(Geomview.OFF.Error) {
                    Benchmark.consume(try Geomview.OFF(header: header, vertices: vertices, faces: faces))
                } catch {
                    Issue.record(error)
                }
            }
            Self.record("Geomview.OFF.serialize()", expected: 4) { Benchmark.consume(document.serialize()) }
        }
    }
#endif
