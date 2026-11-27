import SwiftUI

/// Choisit la navigation décrite dans config.json : onglets, accueil en tuiles ou menu latéral.
struct RootView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        if let config = store.config {
            switch config.navigation.type {
            case "tuiles":
                NavigationStack { TilesHome(config: config) }
            case "tiroir":
                DrawerNavigator(config: config)
            default:
                TabsNavigator(config: config)
            }
        } else {
            ContentUnavailableView(
                "Configuration manquante",
                systemImage: "doc.badge.gearshape",
                description: Text(store.loadError ?? "")
            )
        }
    }
}

/// Barre d'onglets. iOS ajoute seul l'onglet « Plus » au-delà de 5 écrans,
/// et affiche la barre flottante en verre (Liquid Glass) sur iOS 26.
struct TabsNavigator: View {
    let config: AppConfig

    var body: some View {
        TabView {
            ForEach(config.ecrans) { ecran in
                NavigationStack {
                    ScreenView(ecran: ecran)
                }
                .tabItem {
                    if let symbol = ecran.symbol {
                        Label(ecran.titre, systemImage: symbol)
                    } else {
                        Text(ecran.titre)
                    }
                }
            }
        }
    }
}

/// Accueil en tuiles, puis navigation avant / retour.
struct TilesHome: View {
    let config: AppConfig
    @EnvironmentObject var store: AppStore

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(config.ecrans) { ecran in
                    NavigationLink {
                        ScreenView(ecran: ecran)
                    } label: {
                        VStack(alignment: .leading, spacing: 18) {
                            if let symbol = ecran.symbol {
                                Image(systemName: symbol).font(.title2)
                            }
                            Text(ecran.titre)
                                .font(store.theme.font(15, .regular))
                                .textCase(store.theme.magazine ? .uppercase : nil)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: store.theme.corner)
                                .stroke(Color.secondary.opacity(0.3))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .navigationTitle(config.app.nom)
        .modifier(MagazineHeader(enabled: store.theme.magazine))
    }
}

/// Menu latéral (déconseillé en 2026, gardé pour les apps existantes).
struct DrawerNavigator: View {
    let config: AppConfig
    @EnvironmentObject var store: AppStore
    @State private var current = 0
    @State private var menuOpen = false

    var body: some View {
        NavigationStack {
            ScreenView(ecran: config.ecrans[min(current, config.ecrans.count - 1)])
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { menuOpen = true } label: { Image(systemName: "line.3.horizontal") }
                            .accessibilityLabel("Menu")
                    }
                }
        }
        .sheet(isPresented: $menuOpen) {
            NavigationStack {
                List(Array(config.ecrans.enumerated()), id: \.element.id) { index, ecran in
                    Button {
                        current = index
                        menuOpen = false
                    } label: {
                        HStack(spacing: 12) {
                            if let symbol = ecran.symbol { Image(systemName: symbol) }
                            Text(ecran.titre).font(store.theme.font(17))
                        }
                    }
                    .foregroundStyle(.primary)
                }
                .navigationTitle(config.app.nom)
                .navigationBarTitleDisplayMode(.inline)
            }
            .presentationDetents([.large])
        }
    }
}

/// Affiche un écran selon son type.
struct ScreenView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        content
            .navigationTitle(ecran.titre)
            .navigationBarTitleDisplayMode(store.theme.magazine ? .inline : .large)
            .modifier(MagazineHeader(enabled: store.theme.magazine && ecran.type != "story"))
    }

    @ViewBuilder
    private var content: some View {
        switch ecran.type {
        case "actus": ActusView(ecran: ecran)
        case "story": StoryScreen(ecran: ecran)
        case "presentation": PresentationView(ecran: ecran)
        case "web": WebScreen(ecran: ecran)
        case "contact": ContactView(ecran: ecran)
        case "liste": ListeView(ecran: ecran)
        case "sections": SectionsView(ecran: ecran)
        case "recherche": RechercheView(ecran: ecran)
        case "evenements": EvenementsView(ecran: ecran)
        case "pdf": DocumentsView(ecran: ecran)
        case "galerie": GalerieView(ecran: ecran)
        case "carte", "autour": CarteView(ecran: ecran)
        default:
            ContentUnavailableView("Écran non pris en charge", systemImage: "questionmark.square",
                                   description: Text("Type « \(ecran.type) »"))
        }
    }
}
