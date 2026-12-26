extension Geomview.OFF.Error {
    @frozen public enum Place: Hashable {
        case header
        case line(Int)
        case byte(Int)
        case vertex(Int)
        case face(Int)
    }
}
