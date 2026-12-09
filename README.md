<p align="center"><img src="docs/swift.png" width="280" alt="Swift"></p>

<h1 align="center">-ོ Swift OPC UA</h1>

<p align="center"><b>Wrapped</b> · C library: <a href="https://www.open62541.org/">open62541</a> (via Conan)</p>

<p align="center"><sub>Not affiliated with Apple. Swift and the Swift logo are trademarks of Apple Inc.</sub></p>

A small Swift wrapper around [open62541](https://www.open62541.org/) (OPC UA), with the C library
supplied by [Conan Center](https://conan.io/center/recipes/open62541) instead of vendored sources.

> Status: early. Scalar read/write, client and server. No arrays, structures, browse, subscriptions or security yet.
> Behavior is defined in [SPEC.md](SPEC.md) (EARS + RFC 2119); every requirement ID appears in a test name, checked by `scripts/check-spec.sh`.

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

- Tested on macOS (arm64) and Linux (aarch64, Swift 6.2, Ubuntu 24.04 container). On Linux you need `build-essential`,
  `cmake` and `pkg-config`; Conan builds open62541 from source, and `bootstrap.sh` switches off its LTO there because
  GCC's LTO objects cannot be linked by SwiftPM's clang.
- `Client` and `Server` serialise calls with a lock; open62541 objects are not thread-safe.
- VS Code: open the folder with the Swift extension; `.vscode/settings.json` sets `PKG_CONFIG_PATH` and the Testing flags needed on Command Line Tools (no Xcode). Run `./scripts/bootstrap.sh` once first.
- On the command line with only Command Line Tools, `swift test` needs the same flags: `-Xswiftc -F<CLT>/Library/Developer/Frameworks -Xlinker -F<CLT>/Library/Developer/Frameworks -Xlinker -rpath -Xlinker <CLT>/Library/Developer/Frameworks`.

## License

MIT for this wrapper. open62541 is MPL-2.0.
