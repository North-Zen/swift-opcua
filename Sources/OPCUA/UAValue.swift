import COpen62541

/// A scalar OPC UA value. Arrays and structures are not supported yet.
public enum UAValue: Equatable, Sendable {
    case bool(Bool)
    case int32(Int32)
    case uint32(UInt32)
    case int64(Int64)
    case float(Float)
    case double(Double)
    case string(String)
}

extension UAValue {
    /// Calls `body` with a variant that borrows (or, for strings, temporarily owns) this value.
    func withVariant<R>(_ body: (inout UA_Variant) throws -> R) rethrows -> R {
        var variant = UA_Variant()
        UA_Variant_init(&variant)

        func scalar<T>(_ v: T, _ type: Int32, _ run: (inout UA_Variant) throws -> R) rethrows -> R {
            var copy = v
            return try withUnsafeMutablePointer(to: &copy) { ptr in
                UA_Variant_setScalar(&variant, ptr, nz_ua_type(type))
                return try run(&variant)
            }
        }

        switch self {
        case .bool(let v):   return try scalar(v, Int32(UA_TYPES_BOOLEAN), body)
        case .int32(let v):  return try scalar(v, Int32(UA_TYPES_INT32), body)
        case .uint32(let v): return try scalar(v, Int32(UA_TYPES_UINT32), body)
        case .int64(let v):  return try scalar(v, Int32(UA_TYPES_INT64), body)
        case .float(let v):  return try scalar(v, Int32(UA_TYPES_FLOAT), body)
        case .double(let v): return try scalar(v, Int32(UA_TYPES_DOUBLE), body)
        case .string(let s):
            var str = UA_String_fromChars(s)
            defer { UA_String_clear(&str) }
            return try scalar(str, Int32(UA_TYPES_STRING), body)
        }
    }

    /// Decodes a scalar variant; returns nil for empty, array, or unsupported types.
    init?(variant: UnsafePointer<UA_Variant>) {
        guard UA_Variant_isScalar(variant), let data = variant.pointee.data,
              let type = variant.pointee.type else { return nil }
        func matches(_ index: Int32) -> Bool { type == nz_ua_type(index) }

        if matches(Int32(UA_TYPES_BOOLEAN)) { self = .bool(data.load(as: Bool.self)) }
        else if matches(Int32(UA_TYPES_INT32)) { self = .int32(data.load(as: Int32.self)) }
        else if matches(Int32(UA_TYPES_UINT32)) { self = .uint32(data.load(as: UInt32.self)) }
        else if matches(Int32(UA_TYPES_INT64)) { self = .int64(data.load(as: Int64.self)) }
        else if matches(Int32(UA_TYPES_FLOAT)) { self = .float(data.load(as: Float.self)) }
        else if matches(Int32(UA_TYPES_DOUBLE)) { self = .double(data.load(as: Double.self)) }
        else if matches(Int32(UA_TYPES_STRING)) {
            let s = data.load(as: UA_String.self)
            if let p = s.data {
                self = .string(String(decoding: UnsafeBufferPointer(start: p, count: s.length), as: UTF8.self))
            } else { self = .string("") }
        } else { return nil }
    }
}

