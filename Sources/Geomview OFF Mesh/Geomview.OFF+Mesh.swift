#if Mesh
    public import Geomview_OFF
    public import Mesh
    public import Point

    extension Geomview.OFF {
        public init<Number: BinaryFloatingPoint>(
            _ mesh: Mesh<Point<3, Number>>,
            encoding: Encoding = .ascii
        ) throws(Error) {
            try self.init(
                header: Header(encoding: encoding),
                vertices: mesh.vertices.map { Vertex([Double($0.x), Double($0.y), Double($0.z)]) },
                faces: mesh.faces.map { face in Face(face.vertices.map { $0.retag(Vertex.self) }) }
            )
        }
    }
#endif
