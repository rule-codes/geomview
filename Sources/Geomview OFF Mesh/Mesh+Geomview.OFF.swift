#if Mesh
    public import Geomview_OFF
    public import Mesh
    public import Point
    internal import Polygon

    extension Mesh {
        public init<Number: BinaryFloatingPoint>(
            _ document: Geomview.OFF
        ) throws(Geomview.OFF.Error) where Vertex == Point<3, Number> {
            let dimension = document.header.dimension
            guard dimension == nil || dimension?.value == 3 else {
                throw Geomview.OFF.Error(.dimension, at: .header)
            }
            let isHomogeneous = document.header.prefixes.contains(.homogeneous)
            var vertices: [Vertex] = []
            vertices.reserveCapacity(document.vertices.count)
            for (index, vertex) in document.vertices.enumerated() {
                var numbers = vertex.position.makeIterator()
                let first = isHomogeneous && dimension != nil ? numbers.next() : 1
                guard let first, let x = numbers.next(), let y = numbers.next(), let z = numbers.next(),
                    let last = isHomogeneous && dimension == nil ? numbers.next() : 1,
                    first != 0, last != 0
                else { throw Geomview.OFF.Error(.divisor, at: .vertex(index)) }
                let divisor = first * last
                vertices.append(Point(x: Number(x / divisor), y: Number(y / divisor), z: Number(z / divisor)))
            }
            var faces: [Polygon<Index<Vertex>>] = []
            faces.reserveCapacity(document.faces.count)
            for (index, face) in document.faces.enumerated() {
                let corners = face.vertices.map { $0.retag(Vertex.self) }
                guard corners.count >= 3 else { throw Geomview.OFF.Error(.corners, at: .face(index)) }
                faces.append(Polygon(corners[0], corners[1], corners[2], remaining: Array(corners.dropFirst(3))))
            }
            do throws(Mesh.Error) {
                try self.init(vertices: vertices, faces: faces)
            } catch {
                throw Geomview.OFF.Error(.index, at: .header)
            }
        }
    }
#endif
