import Dispatch
import Darwin
import Testing
@testable import OPCUA

@Suite(.serialized) struct RoundTripTests {
    /// Starts a server on a background thread and returns it once it is accepting connections.
    func startServer(port: UInt16) throws -> Server {
        let server = try Server(port: port)
        try server.addVariable("temp", name: "Temperature", initial: .double(21.5))
        try server.addVariable("label", name: "Label", initial: .string("boiler"))
        try server.addVariable("count", name: "Count", initial: .int32(7))
        DispatchQueue.global().async { try? server.run() }
        usleep(500_000)
        return server
    }

    @Test func readWriteScalars() throws {
        let server = try startServer(port: 48401)
        defer { server.stop() }
        let client = try Client()
        try client.connect(to: "opc.tcp://localhost:48401")

        #expect(try client.read("temp") == .double(21.5))
        #expect(try client.read("label") == .string("boiler"))
        #expect(try client.read("count") == .int32(7))

        try client.write(.double(99.25), to: "temp")
        try client.write(.string("héllo ✓"), to: "label")
        #expect(try client.read("temp") == .double(99.25))
        #expect(try client.read("label") == .string("héllo ✓"))
        #expect(try server.read("temp") == .double(99.25))   // server sees client's write
    }

    @Test func wrongTypeWriteIsRejected() throws {
        let server = try startServer(port: 48402)
        defer { server.stop() }
        let client = try Client()
        try client.connect(to: "opc.tcp://localhost:48402")
        #expect(throws: UAError.self) { try client.write(.string("nope"), to: "count") }
    }

    @Test func unknownNodeThrowsBadNodeIdUnknown() throws {
        let server = try startServer(port: 48403)
        defer { server.stop() }
        let client = try Client()
        try client.connect(to: "opc.tcp://localhost:48403")
        do { _ = try client.read("missing"); Issue.record("expected throw") }
        catch let e as UAError { #expect(e.name == "BadNodeIdUnknown") }
    }

    @Test func connectFailureThrows() throws {
        let client = try Client()
        #expect(throws: UAError.self) { try client.connect(to: "opc.tcp://localhost:48499") }
    }
}
