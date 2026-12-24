public import Index

extension Geomview.OFF {
    @frozen public struct Face: Hashable, Sendable {
        public var vertices: [Index<Vertex>]
        public var color: Color?

        public init(_ vertices: [Index<Vertex>], color: Color? = nil) {
            self.vertices = vertices
            self.color = color
        }
    }
}
