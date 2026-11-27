import SwiftUI

/// Point d'entrée de l'app modèle Machina.
/// Toute l'app est décrite par `config.json` (exporté par Machina Studio, étape 5).
@main
struct MachinaApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(store.theme.accent)
                .preferredColorScheme(store.theme.colorScheme)
        }
    }
}

/// Charge la configuration et fournit le thème à toute l'app.
@MainActor
final class AppStore: ObservableObject {
    @Published var config: AppConfig?
    @Published var loadError: String?

    init() {
        load()
    }

    func load() {
        guard let url = Bundle.main.url(forResource: "config", withExtension: "json") else {
            loadError = "Le fichier config.json est introuvable dans l’app. Glissez votre config.json dans le dossier Machina du projet Xcode."
            return
        }
        do {
            let data = try Data(contentsOf: url)
            config = try JSONDecoder().decode(AppConfig.self, from: data)
        } catch {
            loadError = "Le fichier config.json est illisible : \(error.localizedDescription)"
        }
    }

    var theme: Theme {
        Theme(config: config)
    }
}
