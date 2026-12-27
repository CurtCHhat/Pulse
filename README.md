# Pulse

Pulse is a native macOS system monitor built with SwiftUI. Its dashboard and menu bar show live CPU, memory, GPU, temperature, energy, network, storage, and process data. Available measurements depend on the machine and macOS version.

## Download

[Pulse 1.0.1 for Apple Silicon (DMG)](https://github.com/CurtCHhat/Pulse/releases/download/v1.0.1/Pulse-1.0.1-arm64.dmg) · [ZIP](https://github.com/CurtCHhat/Pulse/releases/download/v1.0.1/Pulse-1.0.1-arm64.zip) · [SHA-256](https://github.com/CurtCHhat/Pulse/releases/download/v1.0.1/SHA256SUMS.txt)

Download access currently requires permission to the repository. Open the DMG and drag Pulse to Applications, or extract the ZIP and move Pulse.app there. The build is ad hoc signed. It has no Developer ID Application signature and has not been notarized by Apple. With Gatekeeper enabled and the Mac set to allow only App Store apps, macOS blocked the test launch of the downloaded v1.0.1 bundle. Keep Gatekeeper enabled. A Developer ID–signed, notarized build is pending for public distribution. Apple Silicon and macOS 14 or later are required. GPU, temperature and power readings depend on available system counters and sensors.

## Screenshots

![Pulse CPU detail in dark mode](docs/screenshots/cpu.png)

![Pulse Memory detail in light mode at compact window size](docs/screenshots/memory.png)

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
