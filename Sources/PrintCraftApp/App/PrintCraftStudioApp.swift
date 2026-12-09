import PrintCraftCore
import SwiftUI

@main
struct PrintCraftStudioApp: App {
    @State private var store = StudioAppStore()

    var body: some Scene {
        WindowGroup {
            NavigationShellView(store: store)
                .preferredColorScheme(store.preferredColorScheme)
                .environment(\.locale, AppL10n.locale(for: store.preferences.language))
                .frame(minWidth: 1120, minHeight: 720)
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(store.t("workflow.newOrder")) {
                    Task { await store.startDraftOrder() }
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(after: .newItem) {
                Button(store.t("toolbar.onboarding")) {
                    store.showOnboarding = true
                }
                .keyboardShortcut("/", modifiers: [.command, .shift])
            }
        }
    }
}
