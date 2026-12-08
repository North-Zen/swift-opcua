# swift-opcua

A small Swift wrapper around [open62541](https://www.open62541.org/) (OPC UA), with the C library
supplied by [Conan Center](https://conan.io/center/recipes/open62541) instead of vendored sources.

> Status: early. Scalar read/write, client and server. No arrays, structures, browse, subscriptions or security yet.

## How it fits together

```
conanfile.txt ──conan install──▶ open62541 (static) + .conan/open62541.pc
                                        │  pkg-config
Package.swift: COpen62541 (systemLibrary) ◀┘
               OPCUA (Swift API: Client, Server, NodeID, UAValue, UAError)
```

Conan has no SwiftPM generator, so we use `PkgConfigDeps` and let SwiftPM's `pkgConfig:` find the library.

## Build

Requires Swift 6, [Conan 2](https://conan.io), CMake and pkg-config (`brew install conan cmake pkgconf`).

```sh
./scripts/bootstrap.sh        # conan install (prebuilt binary if available, else builds from source)
source scripts/env.sh         # points PKG_CONFIG_PATH at .conan/
swift build
swift test
```

## Use

```swift
import OPCUA

let server = try Server(port: 4840)
try server.addVariable("temp", name: "Temperature", initial: .double(21.5))
Thread.detachNewThread { try? server.run() }

let client = try Client()
try client.connect(to: "opc.tcp://localhost:4840")
print(try client.read("temp") as Any)        // Optional(.double(21.5))
try client.write(.double(30), to: "temp")
```

`"temp"` as a `NodeID` literal means string id `temp` in namespace 1.

## Notes

- Tested on macOS (arm64). Linux is untested.
- `Client` and `Server` serialise calls with a lock; open62541 objects are not thread-safe.
- With only Command Line Tools installed, `swift test` may need `-Xswiftc -F<CLT>/Library/Developer/Frameworks` flags; CI uses full Xcode.

## License

MIT for this wrapper. open62541 is MPL-2.0.
