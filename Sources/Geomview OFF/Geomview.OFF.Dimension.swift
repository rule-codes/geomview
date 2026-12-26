extension Geomview.OFF {
    @frozen public struct Dimension: Hashable {
        public let value: Int32

        public init?(_ value: Int32) {
            guard (1..<Int32.max).contains(value) else { return nil }
            self.value = value
        }
    }
}
