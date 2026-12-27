# Architecture

`Sources/App.swift` creates the Dashboard window and the MenuBarExtra. Both use the same observable model. Dashboard views, menu bar views, and chart components render the model's readings and settings.

`SystemMonitor.swift` manages polling, preferences, chart history, and sleep handling. `SystemMonitorService.swift` coordinates native collectors. CPU, memory, process, and temperature collection live in their own source files. `Counters.swift` handles counter-based measurements and native lookups.

Pulse cancels polling on the NSWorkspace sleep notification. It creates a fresh collector on wake so rate calculations start with new baselines. Missing samples and session boundaries split the chart. The model saves timestamped history on sleep and normal termination and restores up to one hour at startup. Preferences use UserDefaults.

`Resources/` contains the icon and Info.plist for the app bundle. `build.sh` compiles the arm64 executable and assembles the signed bundle. `Package.swift` defines the source target and `Checks/` contains local checks.
