public import Index

extension Geomview.OFF.Face {
    @frozen public enum Color: Hashable, Sendable {
        case index(Index<Self>)
        case integers(red: UInt8, green: UInt8, blue: UInt8, alpha: UInt8? = nil)
        case reals(red: Double, green: Double, blue: Double, alpha: Double? = nil)
    }
}
