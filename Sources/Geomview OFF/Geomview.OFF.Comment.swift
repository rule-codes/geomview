public import Byte

extension Geomview.OFF {
    @frozen public struct Comment: Hashable, Sendable {
        public let bytes: [Byte]

        public init?(_ bytes: [Byte]) {
            guard bytes.allSatisfy({ $0.bitPattern != 0x0A && $0.bitPattern != 0x0D }) else { return nil }
            self.bytes = bytes
        }
    }
}

extension Geomview.OFF.Comment {
    public init?(_ text: String) {
        self.init(Array(utf8: text))
    }
}

extension Geomview.OFF.Comment: CustomStringConvertible {
    public var description: String { String(decoding: bytes.lazy.map(\.bitPattern), as: UTF8.self) }
}
