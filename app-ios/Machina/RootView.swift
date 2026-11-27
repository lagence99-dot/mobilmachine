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

/// Menu latéral qui glisse depuis la gauche (déconseillé en 2026, gardé pour les apps existantes).
/// Il s'ouvre avec le bouton ☰ ou en glissant depuis le bord gauche, et se ferme en touchant
/// l'ombre, en choisissant un écran ou en le repoussant vers la gauche.
struct DrawerNavigator: View {
    let config: AppConfig
    @EnvironmentObject var store: AppStore
    @State private var current = 0
    @State private var menuOpen = false
    @GestureState private var drag: CGFloat = 0

    private var ecran: Ecran { config.ecrans[min(current, config.ecrans.count - 1)] }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width * 0.82, 340)
            ZStack(alignment: .leading) {
                NavigationStack {
                    ScreenView(ecran: ecran)
                        // Un nouvel écran repart de zéro : il charge son propre flux.
                        .id("\(current)-\(ecran.id)")
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button { setMenu(true) } label: { Image(systemName: "line.3.horizontal") }
                                    .accessibilityLabel("Ouvrir le menu")
                            }
                        }
                }

                // Glisser depuis le bord gauche pour ouvrir.
                if !menuOpen {
                    Color.clear
                        .frame(width: 18)
                        .contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 15).onEnded { value in
                            if value.translation.width > 60 { setMenu(true) }
                        })
                }

                if menuOpen {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                        .onTapGesture { setMenu(false) }
                        .transition(.opacity)
                        .accessibilityLabel("Fermer le menu")
                        .accessibilityAddTraits(.isButton)

                    DrawerPanel(config: config, current: current) { index in
                        current = index
                        setMenu(false)
                    }
                    .frame(width: width)
                    .offset(x: min(0, drag))
                    .transition(.move(edge: .leading))
                    .gesture(
                        DragGesture()
                            .updating($drag) { value, state, _ in state = value.translation.width }
                            .onEnded { value in
                                if value.translation.width < -width / 3 { setMenu(false) }
                            }
                    )
                }
            }
        }
    }

    private func setMenu(_ open: Bool) {
        withAnimation(.snappy(duration: 0.3)) { menuOpen = open }
    }
}

/// Le panneau du menu latéral : nom de l'app, puis la liste des écrans.
struct DrawerPanel: View {
    let config: AppConfig
    let current: Int
    var onSelect: (Int) -> Void
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(config.app.nom.uppercased())
                .font(store.theme.font(18, .light, relativeTo: .headline))
                .tracking(store.theme.magazine ? 5 : 0)
                .lineLimit(2)
                .padding(.horizontal, 22)
                .padding(.top, 18)
                .padding(.bottom, 20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(config.ecrans.enumerated()), id: \.offset) { index, ecran in
                        Button { onSelect(index) } label: {
                            HStack(spacing: 14) {
                                if let symbol = ecran.symbol {
                                    Image(systemName: symbol).frame(width: 24)
                                }
                                Text(store.theme.magazine ? ecran.titre.uppercased() : ecran.titre)
                                    .font(store.theme.font(15, index == current ? .bold : .light))
                                    .tracking(store.theme.magazine ? 1 : 0)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 22)
                            .padding(.vertical, 16)
                            .contentShape(Rectangle())
                            .background(index == current && !store.theme.magazine ? Color.accentColor.opacity(0.12) : .clear)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(index == current ? .isSelected : [])
                        Divider().padding(.leading, 22)
                    }
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemBackground).ignoresSafeArea())
        .shadow(color: .black.opacity(0.18), radius: 16, x: 4)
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
        case "menu": MenuView(ecran: ecran)
        case "carte", "autour": CarteView(ecran: ecran)
        default:
            ContentUnavailableView("Écran non pris en charge", systemImage: "questionmark.square",
                                   description: Text("Type « \(ecran.type) »"))
        }
    }
}
