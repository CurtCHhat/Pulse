# Pulse

Pulse is a native macOS system monitor built with SwiftUI. Its dashboard and menu bar show live CPU, memory, GPU, temperature, energy, network, storage, and process data. Available measurements depend on the machine and macOS version.

## Build and run

The app bundle build targets Apple Silicon and macOS 14 or later. Install Xcode or the Xcode Command Line Tools.

```sh
./build.sh
open .build/Pulse.app
```

The build produces a locally ad hoc signed app. The Swift package also defines an executable target for development. It has no third-party package dependencies.

## Checks

```sh
./check.sh
./check.sh Checks/Sleep.swift
```

The first check exercises local telemetry and view layout. The second injects sleep and wake notifications through an isolated notification center and uses a temporary history file. Pass `--long` after the test file to sample for two minutes before the simulated sleep.

## Documentation

- [Architecture](docs/architecture.md)
- [Telemetry sources and limitations](docs/telemetry.md)
- [Security](SECURITY.md)
- [Publication audit](SECURITY_AUDIT.md)

Pulse is available under the [MIT License](LICENSE).
