import SwiftUI

@main
struct PulseApp: App {
  @StateObject private var model = Model()
  var body: some Scene {
    Window("Pulse", id: "dashboard") {
      DashboardView().environmentObject(model).preferredColorScheme(model.scheme)
    }
    .windowStyle(.hiddenTitleBar).defaultSize(width: 1160, height: 800)
    .commands {
      CommandGroup(replacing: .appSettings) {
        Button("Settings…") {
          model.page = .settings
          NSApp.windows.first(where: { $0.title == "Pulse" })?.makeKeyAndOrderFront(nil)
        }.keyboardShortcut(",")
      }
    }
    MenuBarExtra {
      MenuBarPopover().environmentObject(model).preferredColorScheme(model.scheme)
    } label: {
      MenuBarView().environmentObject(model)
    }
    .menuBarExtraStyle(.window)
  }
}
