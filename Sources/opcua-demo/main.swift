import Foundation
import OPCUA

// Usage: opcua-demo [endpoint]   (default opc.tcp://localhost:4840)
// Reads the server's current time, which every OPC UA server exposes.
let endpoint = CommandLine.arguments.dropFirst().first ?? "opc.tcp://localhost:4840"
do {
    let client = try Client()
    try client.connect(to: endpoint)
    print("Connected to \(endpoint)")
    print("ns0;i=2258 ->", try client.read(.serverCurrentTime) as Any)
} catch {
    print("Error:", error)
    exit(1)
}
