import SwiftUI
import MWDATCore

@main
struct RayVisionApp: App {
    @StateObject private var appState = AppState()

    init() {
        do {
            try Wearables.configure()
        } catch {
            assertionFailure("Meta Wearables SDK 初始化失败: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .onOpenURL { url in
                    guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                          components.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true
                    else { return }
                    Task { @MainActor in
                        do {
                            _ = try await Wearables.shared.handleUrl(url)
                        } catch {
                            appState.errorMessage = error.localizedDescription
                        }
                    }
                }
        }
    }
}
