import COpen62541
import Foundation

/// A blocking OPC UA client. All calls are serialised internally because open62541 clients
/// are not thread-safe.
public final class Client: @unchecked Sendable {
    private var raw: OpaquePointer?
    private let lock = NSLock()

    /// open62541's default response timeout (`UA_ClientConfig.timeout`), in milliseconds.
    public static let defaultTimeoutMs: UInt32 = 5000

    /// - Parameter timeoutMs: `UA_ClientConfig.timeout`: how long a blocking call (connect, read, write) waits for
    ///   the server before failing with `BadTimeout`. Defaults to 5000 ms (the open62541 default). 0 means
    ///   "no timeout" in open62541 and is rejected here, because a hung server would block the caller forever.
    public init(timeoutMs: UInt32 = Client.defaultTimeoutMs) throws {
        guard timeoutMs > 0 else { throw UAError(UInt32(UA_STATUSCODE_BADINVALIDARGUMENT)) }
        guard let c = UA_Client_new() else { throw UAError(UInt32(UA_STATUSCODE_BADOUTOFMEMORY)) }
        raw = c
        let config = UA_Client_getConfig(c)
        try UAError.check(UA_ClientConfig_setDefault(config))
        config?.pointee.timeout = timeoutMs
    }

    /// The response timeout in effect, read back from the C configuration.
    public var timeoutMs: UInt32 {
        lock.lock(); defer { lock.unlock() }
        guard let raw, let config = UA_Client_getConfig(raw) else { return 0 }
        return config.pointee.timeout
    }

    deinit {
        if let raw {
            _ = UA_Client_disconnect(raw)
            UA_Client_delete(raw)
        }
    }

    public func connect(to endpoint: String) throws {
        try locked { try UAError.check(UA_Client_connect($0, endpoint)) }
    }

    public func disconnect() throws {
        try locked { try UAError.check(UA_Client_disconnect($0)) }
    }

    /// Reads the Value attribute of a variable node. Returns nil when the value is not a supported scalar.
    public func read(_ node: NodeID) throws -> UAValue? {
        try locked { client in
            var variant = UA_Variant()
            UA_Variant_init(&variant)
            defer { UA_Variant_clear(&variant) }
            try node.withC { id in try UAError.check(UA_Client_readValueAttribute(client, id, &variant)) }
            return UAValue(variant: &variant)
        }
    }

    public func write(_ value: UAValue, to node: NodeID) throws {
        try locked { client in
            try node.withC { id in
                try value.withVariant { variant in
                    try UAError.check(UA_Client_writeValueAttribute(client, id, &variant))
                }
            }
        }
    }

    private func locked<R>(_ body: (OpaquePointer) throws -> R) throws -> R {
        lock.lock(); defer { lock.unlock() }
        guard let raw else { throw UAError(UInt32(UA_STATUSCODE_BADINTERNALERROR)) }
        return try body(raw)
    }
}
