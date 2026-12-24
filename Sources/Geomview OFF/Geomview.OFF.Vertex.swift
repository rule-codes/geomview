public import Point
public import Vector

extension Geomview.OFF {
    @frozen public struct Vertex: Hashable, Sendable {
        public var position: [Double]
        public var normal: Vector<3, Double>?
        public var color: Color?
        public var texture: Point<2, Double>?

        public init(
            _ position: [Double],
            normal: Vector<3, Double>? = nil,
            color: Color? = nil,
            texture: Point<2, Double>? = nil
        ) {
            self.position = position
            self.normal = normal
            self.color = color
            self.texture = texture
        }
    }
}

extension Geomview.OFF.Vertex {
    internal var numbers: [Double] {
        var numbers = position
        if let normal { numbers += [normal.x, normal.y, normal.z] }
        if let color { numbers += [color.red, color.green, color.blue, color.alpha] }
        if let texture { numbers += [texture.x, texture.y] }
        return numbers
    }
}
