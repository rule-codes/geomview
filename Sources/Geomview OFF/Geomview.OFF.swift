extension Geomview {
    @frozen public struct OFF: Hashable {
        public let header: Header
        public let comments: [Comment]
        public let vertices: [Vertex]
        public let faces: [Face]

        public init(
            header: Header = Header(),
            comments: [Comment] = [],
            vertices: [Vertex],
            faces: [Face]
        ) throws(Error) {
            for (index, vertex) in vertices.enumerated() {
                if let reason = header.refusal(of: vertex, at: index) { throw Error(reason, at: .vertex(index)) }
            }
            for (index, face) in faces.enumerated() {
                if let reason = header.refusal(of: face, at: index, among: vertices.count) {
                    throw Error(reason, at: .face(index))
                }
            }
            self.header = header
            self.comments = comments
            self.vertices = vertices
            self.faces = faces
        }
    }
}
