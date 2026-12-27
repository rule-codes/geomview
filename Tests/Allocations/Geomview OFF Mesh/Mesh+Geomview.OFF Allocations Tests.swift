#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Geomview_OFF
    import Geomview_OFF_Mesh
    import Mesh
    import Point
    import Testing

    extension Allocations {
        @Test
        func `A homogeneous triangle becomes a mesh`() throws {
            let text = "4nOFF 3 3 1 0  1 0 0 0  1 1 0 0  1 0 1 0  3 0 1 2"
            let document = try Geomview.OFF.parse(Array(utf8: text))
            Self.record("Mesh.init(_:)", expected: 11) {
                do throws(Geomview.OFF.Error) {
                    Benchmark.consume(try Mesh<Point<3, Double>>(document))
                } catch {
                    Issue.record(error)
                }
            }
        }
    }
#endif
