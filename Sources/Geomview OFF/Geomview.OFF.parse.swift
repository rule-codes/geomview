public import Byte

extension Geomview.OFF {
    public static func parse(_ bytes: [Byte]) throws(Error) -> Self {
        var scanner = Scanner(bytes)
        let (header, count) = try scanner.header()
        let polygons = try scanner.count()
        _ = try scanner.integer(.count)
        var vertices: [Vertex] = []
        vertices.reserveCapacity(min(count, bytes.count))
        for _ in 0..<count { vertices.append(try scanner.vertex(header)) }
        var faces: [Face] = []
        faces.reserveCapacity(min(polygons, bytes.count))
        for _ in 0..<polygons { faces.append(try scanner.face(among: count)) }
        try scanner.end()
        return try Self(header: header, comments: scanner.comments, vertices: vertices, faces: faces)
    }
}
