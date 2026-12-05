import PrintCraft2DEngine
import PrintCraft3DBridge
import PrintCraftAI
import PrintCraftCore
import PrintCraftShop
import SwiftUI

@main
struct PrintCraftStudioApp: App {
    var body: some Scene {
        WindowGroup {
            Text(PrintCraftCoreVersion.identifier)
                .padding()
        }
    }
}
