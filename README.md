# Pulse

Pulse is a native macOS system monitor built with SwiftUI. Its dashboard and menu bar show live CPU, memory, GPU, temperature, energy, network, storage, and process data. Available measurements depend on the machine and macOS version.

## Get Pulse

Pulse is free and open source under the MIT license. Get the source from [GitHub Releases](https://github.com/CurtCHhat/Pulse/releases) or clone the repository. Releases provide source archives for local builds.

## Screenshots

![Pulse CPU detail in dark mode](docs/screenshots/cpu.png)

![Pulse Memory detail in light mode at compact window size](docs/screenshots/memory.png)

## Build and run

You need an Apple Silicon Mac running macOS 14 or later and Xcode or the Xcode Command Line Tools with a macOS SDK.

```sh
git clone https://github.com/CurtCHhat/Pulse.git
cd Pulse
./build.sh
open .build/Pulse.app
```

The script compiles an arm64 app and signs it ad hoc for local use. Developer ID signing and Apple notarization are unavailable for this release. Keep Gatekeeper enabled. You can move the locally built `Pulse.app` from `.build/` to Applications.

Intel Macs are outside the build target. Apple Silicon sensor support varies by Mac and macOS version. GPU counters, temperature, and power may display N/A when compatible data is unavailable. The app has been tested on an M2 Max and built and tested on the GitHub Actions macOS 15 arm64 runner. macOS 14 is the deployment target.

The Swift package has no third-party package dependencies.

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
