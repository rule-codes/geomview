import Testing

@testable import Geomview_OFF

@Suite
struct `Geomview.OFF.Header Tests` {
    @Test
    func `A document holds as many vertices and faces as the count of the format can say`() {
        let header = Geomview.OFF.Header()
        let last = Int(Int32.max) - 1
        #expect(header.refusal(of: Geomview.OFF.Vertex([0, 0, 0]), at: last) == nil)
        #expect(header.refusal(of: Geomview.OFF.Vertex([0, 0, 0]), at: last + 1) == .count)
        #expect(header.refusal(of: Geomview.OFF.Face([0]), at: last, among: 1) == nil)
        #expect(header.refusal(of: Geomview.OFF.Face([0]), at: last + 1, among: 1) == .count)
    }
}
