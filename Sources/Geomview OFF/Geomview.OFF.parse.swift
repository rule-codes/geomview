public import Byte

extension Geomview.OFF {
    public static func parse(
        _ bytes: [Byte],
        isCancelled: () -> Bool = { false }
    ) throws(Error) -> Self {
        var scanner = Scanner(bytes)
        let (header, count) = try scanner.header()
        let polygons = try scanner.count()
        _ = try scanner.integer(.count)
        var vertices: [Vertex] = []
        vertices.reserveCapacity(min(count, bytes.count))
        while vertices.count < count {
            if vertices.count.isMultiple(of: pace), isCancelled() { throw Error(.cancelled, at: scanner.place) }
            vertices.append(try scanner.vertex(header))
        }
        var faces: [Face] = []
        faces.reserveCapacity(min(polygons, bytes.count))
        while faces.count < polygons {
            if faces.count.isMultiple(of: pace), isCancelled() { throw Error(.cancelled, at: scanner.place) }
            faces.append(try scanner.face(among: count))
        }
        try scanner.end()
        return try Self(header: header, comments: scanner.comments, vertices: vertices, faces: faces)
    }
}
