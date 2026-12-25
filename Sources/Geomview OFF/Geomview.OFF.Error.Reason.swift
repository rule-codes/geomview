extension Geomview.OFF.Error {
    @frozen public enum Reason: Hashable, Sendable {
        case keyword
        case dimension
        case count
        case number
        case form
        case corners
        case index
        case color
        case divisor
        case truncated
        case excess
        case cancelled
    }
}
