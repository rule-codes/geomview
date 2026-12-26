extension Geomview.OFF {
    @frozen public enum Prefix: String, Hashable, CaseIterable {
        case texture = "ST"
        case color = "C"
        case normal = "N"
        case homogeneous = "4"
    }
}
