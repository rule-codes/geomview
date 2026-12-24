extension Geomview.OFF {
    @frozen public struct Error: Swift::Error, Hashable {
        public let reason: Reason
        public let place: Place

        public init(_ reason: Reason, at place: Place) {
            self.reason = reason
            self.place = place
        }
    }
}
