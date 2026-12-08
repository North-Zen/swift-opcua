import COpen62541

/// An OPC UA status code that is not `Good`.
public struct UAError: Error, CustomStringConvertible, Equatable, Sendable {
    public let code: UInt32

    public var name: String { String(cString: UA_StatusCode_name(code)) }
    public var description: String { "OPC UA error 0x\(String(code, radix: 16)): \(name)" }

    init(_ code: UInt32) { self.code = code }

    /// Throws if `code` is not Good.
    static func check(_ code: UInt32) throws {
        if code != UA_STATUSCODE_GOOD { throw UAError(code) }
    }
}
