# swift-opcua: Behavior Specification

Follows `IF1010` (Informatics Standard): ISO/IEC/IEEE 29148 (unique ID, one behavior per rule, verifiable),
EARS sentence patterns, RFC 2119 / RFC 8174 keywords, and Gherkin scenarios.
Only the capitalized words MUST, MUST NOT, and MAY carry normative meaning (RFC 8174). `SHOULD` is not used.

Scope: `OPCUA.Client` and `OPCUA.Server` (open62541 1.4.x). "The Client" and "the Server" mean those types.
A "scalar" is one of: `bool`, `int32`, `uint32`, `int64`, `float`, `double`, `string`.

## Requirements

| ID | EARS rule | Verified by test |
| :-- | :-- | :-- |
| REQ-OPCUA-001 | WHEN a Server listens on the endpoint, the Client MUST complete `connect`. | `REQ-OPCUA-001` |
| REQ-OPCUA-002 | IF no Server listens on the endpoint, THEN the Client MUST throw `UAError` from `connect`. | `REQ-OPCUA-002` |
| REQ-OPCUA-003 | WHEN the Client reads a scalar variable, the Client MUST return the value the Server holds. | `REQ-OPCUA-003` |
| REQ-OPCUA-004 | WHEN a Client write completes, the Client MUST read back the written value. | `REQ-OPCUA-004` |
| REQ-OPCUA-005 | WHEN a Client write completes, the Server MUST return the written value from `read`. | `REQ-OPCUA-005` |
| REQ-OPCUA-006 | WHEN the Client writes a UTF-8 string, the Client MUST read back the identical string. | `REQ-OPCUA-006` |
| REQ-OPCUA-007 | IF the written type differs from the variable type, THEN the Client MUST throw `UAError` `BadTypeMismatch`. | `REQ-OPCUA-007` |
| REQ-OPCUA-008 | IF the Server rejects a write, THEN the Server MUST keep the old value of the variable. | `REQ-OPCUA-008` |
| REQ-OPCUA-009 | IF the node does not exist, THEN `read` MUST throw `UAError` `BadNodeIdUnknown`. | `REQ-OPCUA-009` |
| REQ-OPCUA-010 | WHEN a variable holds any scalar type, the Client MUST read and write it without loss. | `REQ-OPCUA-010` |
| REQ-OPCUA-011 | WHEN no timeout is given, the Client MUST use the open62541 default of 5000 ms; WHEN `timeoutMs` is given, the Client MUST use it. | `REQ-OPCUA-011` |
| REQ-OPCUA-012 | IF the Server accepts the TCP connection but never answers, THEN `connect` MUST throw `UAError` within about `timeoutMs`. | `REQ-OPCUA-012` |
| REQ-OPCUA-013 | IF `timeoutMs` is 0 (open62541: no timeout), THEN `init` MUST throw `UAError` `BadInvalidArgument`. | `REQ-OPCUA-013` |

## Scenarios (Gherkin)

```gherkin
Scenario: REQ-OPCUA-003 Read initial values
  Given a Server with "temp" = 21.5, "label" = "boiler", and "count" = 7
  When a connected Client reads each node
  Then the Client gets double 21.5, string "boiler", and int32 7

Scenario: REQ-OPCUA-005 Server sees a Client write
  Given a connected Client and a Server variable "count" = 7
  When the Client writes int32 42 to "count"
  Then `Server.read("count")` returns int32 42

Scenario: REQ-OPCUA-007 and REQ-OPCUA-008 Reject a wrong type and keep the value
  Given a Server variable "count" of type int32 with value 7
  When the Client writes the string "nope" to "count"
  Then the Client throws `UAError` named "BadTypeMismatch"
  And a later read of "count" returns int32 7

Scenario: REQ-OPCUA-009 Unknown node
  Given a connected Client
  When the Client reads node "missing"
  Then the Client throws `UAError` named "BadNodeIdUnknown"

Scenario: REQ-OPCUA-010 Every scalar type
  Given Server variables of type bool, int32, uint32, int64, float, double, and string
  When the Client reads each, writes a new value, and reads it again
  Then each read returns exactly the value that was last set, including Int32.max, Int64.min, and ""

Scenario: REQ-OPCUA-002 No server
  Given no Server listens on "opc.tcp://localhost:48499"
  When the Client calls `connect`
  Then the Client throws `UAError`
```

The remaining rules (001, 004, 006) follow the same Given/When/Then shape; see the test named after each ID.
Test names list the IDs they cover; the table above uses the same IDs.

## Known gaps (not requirements)

These behaviors are **not specified and not tested**: arrays and structures, browse, subscriptions and monitored
items, method calls, security policies and certificates, user authentication, namespaces other than the default
test namespace, session timeout and reconnect, concurrent Client use from several threads, and Linux.

## Out of scope for this layer

`IF1010` Layer 4 (JSON Schema + AsyncAPI) describes fixed topics and payloads. This is a general-purpose client
and server with no fixed address space, so it has nothing to declare. Apply Layer 4 in the application that uses it.
