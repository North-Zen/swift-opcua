import Dispatch
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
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
    func connect(_ port: UInt16) throws -> Client {
        let c = try Client()
        try c.connect(to: "opc.tcp://localhost:\(port)")
        return c
    }

    @Test("REQ-OPCUA-001, REQ-OPCUA-003")
    func connectAndReadInitialValues() throws {
        let server = try startServer(port: 48401); defer { server.stop() }
        let client = try connect(48401)
        #expect(try client.read("temp") == .double(21.5))
        #expect(try client.read("label") == .string("boiler"))
        #expect(try client.read("count") == .int32(7))
    }

    @Test("REQ-OPCUA-004")
    func writtenValueReadsBack() throws {
        let server = try startServer(port: 48402); defer { server.stop() }
        let client = try connect(48402)
        try client.write(.double(99.25), to: "temp")
        #expect(try client.read("temp") == .double(99.25))
    }

    @Test("REQ-OPCUA-005")
    func serverSeesClientWrite() throws {
        let server = try startServer(port: 48403); defer { server.stop() }
        let client = try connect(48403)
        try client.write(.int32(42), to: "count")
        #expect(try server.read("count") == .int32(42))
    }

    @Test("REQ-OPCUA-006")
    func utf8StringIsPreserved() throws {
        let server = try startServer(port: 48404); defer { server.stop() }
        let client = try connect(48404)
        try client.write(.string("héllo ✓"), to: "label")
        #expect(try client.read("label") == .string("héllo ✓"))
    }

    @Test("REQ-OPCUA-007, REQ-OPCUA-008")
    func wrongTypeWriteIsRejectedAndValueUnchanged() throws {
        let server = try startServer(port: 48405); defer { server.stop() }
        let client = try connect(48405)
        do { try client.write(.string("nope"), to: "count"); Issue.record("expected throw") }
        catch let e as UAError { #expect(e.name == "BadTypeMismatch", "got \(e)") }
        #expect(try client.read("count") == .int32(7))          // value did not change
    }

    @Test("REQ-OPCUA-009")
    func unknownNodeThrowsBadNodeIdUnknown() throws {
        let server = try startServer(port: 48406); defer { server.stop() }
        let client = try connect(48406)
        do { _ = try client.read("missing"); Issue.record("expected throw") }
        catch let e as UAError { #expect(e.name == "BadNodeIdUnknown") }
    }

    @Test("REQ-OPCUA-010")
    func everyScalarTypeRoundTrips() throws {
        let values: [(NodeID, UAValue, UAValue)] = [
            ("b", .bool(true), .bool(false)),
            ("i32", .int32(-5), .int32(Int32.max)),
            ("u32", .uint32(5), .uint32(UInt32.max)),
            ("i64", .int64(-5), .int64(Int64.min)),
            ("f", .float(1.5), .float(-0.25)),
            ("d", .double(1.5), .double(1e300)),
            ("s", .string("a"), .string("")),
        ]
        let server = try Server(port: 48407); defer { server.stop() }
        for (id, initial, _) in values { try server.addVariable(id, name: "\(id)", initial: initial) }
        DispatchQueue.global().async { try? server.run() }
        usleep(500_000)
        let client = try connect(48407)
        for (id, initial, updated) in values {
            #expect(try client.read(id) == initial, "initial \(id)")
            try client.write(updated, to: id)
            #expect(try client.read(id) == updated, "updated \(id)")
        }
    }

    @Test("REQ-OPCUA-002")
    func connectFailureThrows() throws {
        let client = try Client()
        #expect(throws: UAError.self) { try client.connect(to: "opc.tcp://localhost:48499") }
    }

    @Test("REQ-OPCUA-011")
    func timeoutDefaultsToFiveSecondsAndIsConfigurable() throws {
        #expect(try Client().timeoutMs == 5000)
        #expect(try Client(timeoutMs: 1234).timeoutMs == 1234)
    }

    @Test("REQ-OPCUA-012")
    func connectToHungServerFailsWithinTimeout() throws {
        let (listener, port) = try silentListener()
        defer { close(listener) }
        let client = try Client(timeoutMs: 700)
        let t0 = DispatchTime.now()
        #expect(throws: UAError.self) { try client.connect(to: "opc.tcp://127.0.0.1:\(port)") }
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6
        #expect(elapsed >= 500 && elapsed < 2500, "connect took \(elapsed) ms with a 700 ms timeout")
    }

    @Test("REQ-OPCUA-013")
    func zeroTimeoutIsRejected() {
        #expect(throws: UAError.self) { try Client(timeoutMs: 0) }
    }

    /// A listening socket nobody accepts on: the kernel completes the TCP handshake, and nothing ever answers.
    func silentListener() throws -> (Int32, UInt16) {
        #if canImport(Darwin)
        let s = socket(AF_INET, SOCK_STREAM, 0)
        #else
        let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
        #endif
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")   // port 0: the kernel picks a free one
        let bound = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard bound == 0, listen(s, 16) == 0 else { close(s); throw UAError(0x8002_0000) }
        var len = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withUnsafeMutablePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(s, $0, &len) }
        }
        return (s, UInt16(bigEndian: addr.sin_port))
    }
}
