import SwiftUI

@main
struct ZyraApp: App {
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(router)
                .environmentObject(StudySettingsStore.shared)
                .onAppear {
                    ZyraFontLoader.registerBundledFontsIfNeeded()
                    CharacterTemplateStore.shared.preloadIfNeeded()
                }
        }
    }
}

final class AppRouter: ObservableObject {
    enum Screen {
        case home
        case battle
    }

    @Published var screen: Screen = .home

    func goHome() { screen = .home }
    func startBattle() { screen = .battle }
}

struct RootView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        Group {
            switch router.screen {
            case .home:
                HomeView()
            case .battle:
                BattleView(onExit: { router.goHome() })
            }
        }
        .statusBar(hidden: true)
    }
}
