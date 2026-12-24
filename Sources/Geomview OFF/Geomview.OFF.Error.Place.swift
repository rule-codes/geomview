extension Geomview.OFF.Error {
    @frozen public enum Place: Hashable, Sendable {
        case header
        case line(Int)
        case byte(Int)
        case vertex(Int)
        case face(Int)
    }
}
