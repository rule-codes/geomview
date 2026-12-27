import Byte
import File_System
import Geomview_OFF
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `assimp Tests` {
    @Test(.hang, arguments: `assimp Tests`.files)
    func `a sample is read, or refused for its listed reason`(_ file: String) throws {
        let bytes = try Self.bytes(of: file)
        var refusal: Geomview.OFF.Error?
        do throws(Geomview.OFF.Error) {
            _ = try Geomview.OFF.parse(bytes)
        } catch {
            refusal = error
        }
        #expect(refusal == Self.refused[file]?.error)
    }
}

extension `assimp Tests` {
    struct Refusal: Sendable {
        let error: Geomview.OFF.Error

        let reason: String
    }

    static let files = [
        "Cube.off",
        "Wuson.off",
        "formatDetection",
        "invalid.off",
    ]

    static let refused: [String: Refusal] = [
        "invalid.off": Refusal(
            error: Geomview.OFF.Error(.count, at: .line(3)),
            reason: "the counts line has no edge count, so a coordinate stands where an integer is due"
        )
    ]

    static func bytes(of file: String) throws -> [Byte] {
        let folder = #filePath.prefix(upTo: #filePath.lastIndex { $0 == "/" || $0 == "\\" } ?? #filePath.endIndex)
        return try File.System.Read.Full.bytes(at: try File.Path(validating: folder + "/Fixtures/assimp/" + file))
    }
}
