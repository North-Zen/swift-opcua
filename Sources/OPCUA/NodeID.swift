import COpen62541

/// Identifies a node in the server address space.
public struct NodeID: Hashable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    public enum Identifier: Hashable, Sendable {
        case numeric(UInt32)
        case string(String)
    }
    public var namespace: UInt16
    public var identifier: Identifier

    public init(namespace: UInt16 = 0, numeric: UInt32) { self.namespace = namespace; identifier = .numeric(numeric) }
    public init(namespace: UInt16 = 1, string: String) { self.namespace = namespace; identifier = .string(string) }
    /// `"MyNode"` means string id "MyNode" in namespace 1.
    public init(stringLiteral value: String) { self.init(namespace: 1, string: value) }

    public var description: String {
        switch identifier {
        case .numeric(let n): "ns=\(namespace);i=\(n)"
        case .string(let s): "ns=\(namespace);s=\(s)"
        }
    }

    /// Well-known nodes.
    public static let objectsFolder = NodeID(namespace: 0, numeric: 85)
    public static let serverCurrentTime = NodeID(namespace: 0, numeric: 2258)

    /// Runs `body` with a C node id. Strings are only borrowed for the duration of the call.
    func withC<R>(_ body: (UA_NodeId) throws -> R) rethrows -> R {
        switch identifier {
        case .numeric(let n):
            return try body(UA_NODEID_NUMERIC(namespace, n))
        case .string(let s):
            var id = UA_NODEID_STRING_ALLOC(namespace, s)
            defer { UA_NodeId_clear(&id) }
            return try body(id)
        }
    }
}
