import COpen62541
import Foundation

/// An OPC UA server hosting scalar variables.
public final class Server: @unchecked Sendable {
    private let raw: OpaquePointer                    // owned; freed in deinit
    private let lock = NSLock()
    private let running = ManagedFlag()

    public init(port: UInt16 = 4840) throws {
        guard let s = UA_Server_new() else { throw UAError(UInt32(UA_STATUSCODE_BADOUTOFMEMORY)) }
        raw = s
        do { try UAError.check(UA_ServerConfig_setMinimal(UA_Server_getConfig(s), port, nil)) }
        catch { UA_Server_delete(s); throw error }      // a failed init never reaches deinit, so free here
    }

    deinit { UA_Server_delete(raw) }

    /// Adds a writable variable under the Objects folder.
    public func addVariable(_ node: NodeID, name: String, initial: UAValue) throws {
        try locked { server in
            var attr = UA_VariableAttributes_default
            attr.accessLevel = UInt8(UA_ACCESSLEVELMASK_READ | UA_ACCESSLEVELMASK_WRITE)
            attr.displayName = UA_LOCALIZEDTEXT_ALLOC("en-US", name)
            defer { UA_LocalizedText_clear(&attr.displayName) }
            try initial.withVariant { variant in
                try UAError.check(UA_Variant_copy(&variant, &attr.value))
                // Pin the data type so writes of a different type are rejected (BadTypeMismatch).
                attr.dataType = attr.value.type.pointee.typeId
            }
            defer { UA_Variant_clear(&attr.value) }

            var qname = UA_QUALIFIEDNAME_ALLOC(node.namespace, name)
            defer { UA_QualifiedName_clear(&qname) }
            try node.withC { id in
                try NodeID.objectsFolder.withC { parent in
                    try UAError.check(UA_Server_addVariableNode(
                        server, id, parent, UA_NODEID_NUMERIC(0, UInt32(UA_NS0ID_ORGANIZES)),
                        qname, UA_NODEID_NUMERIC(0, UInt32(UA_NS0ID_BASEDATAVARIABLETYPE)),
                        attr, nil, nil))
                }
            }
        }
    }

    public func write(_ value: UAValue, to node: NodeID) throws {
        try locked { server in
            try node.withC { id in
                try value.withVariant { variant in
                    try UAError.check(UA_Server_writeValue(server, id, variant))
                }
            }
        }
    }

    public func read(_ node: NodeID) throws -> UAValue? {
        try locked { server in
            var variant = UA_Variant()
            UA_Variant_init(&variant)
            defer { UA_Variant_clear(&variant) }
            try node.withC { id in try UAError.check(UA_Server_readValue(server, id, &variant)) }
            return UAValue(variant: &variant)
        }
    }

    /// Runs the server loop on the calling thread until `stop()` is called.
    public func run() throws {
        try locked { try UAError.check(UA_Server_run_startup($0)) }
        running.set(true)
        while running.get() {
            // Non-blocking tick, then sleep *outside* the lock. NSLock is unfair, so blocking in
            // run_iterate while holding it would starve read/write calls from other threads.
            locked { _ = UA_Server_run_iterate($0, false) }
            usleep(1_000)
        }
        _ = try locked { try UAError.check(UA_Server_run_shutdown($0)) }
    }

    public func stop() { running.set(false) }

    private func locked<R>(_ body: (OpaquePointer) throws -> R) rethrows -> R {
        lock.lock(); defer { lock.unlock() }
        return try body(raw)
    }
}

private final class ManagedFlag: @unchecked Sendable {
    private let l = NSLock(); private var v = false
    func set(_ x: Bool) { l.lock(); v = x; l.unlock() }
    func get() -> Bool { l.lock(); defer { l.unlock() }; return v }
}
