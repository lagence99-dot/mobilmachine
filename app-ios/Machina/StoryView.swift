import SwiftUI

/// Écran « Flux vertical » : accueil en mosaïque (facultatif), puis un contenu par écran,
/// en plein écran, en glissant verticalement.
struct StoryScreen: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @State private var category: Categorie?
    @State private var showAll = false

    private var mosaic: Int { ecran.accueil?.vignettes ?? 0 }

    var body: some View {
        if mosaic > 0 && category == nil && !showAll {
            MosaicView(ecran: ecran, count: mosaic, onPick: { category = $0 }, onAll: { showAll = true })
        } else {
            StoryFeed(
                urls: urls,
                title: category?.nom ?? ecran.titre,
                filter: category?.flux == nil ? category?.nom : nil,
                onBack: mosaic > 0 ? { category = nil; showAll = false } : nil
            )
            .id(category?.id ?? "tout")
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var urls: [URL] {
        if let flux = category?.flux { return [flux] }
        guard let config = store.config else { return [] }
        return FeedClient.candidates(for: ecran, in: config)
    }
}

/// Accueil en mosaïque : une vignette par catégorie (photo et nom).
struct MosaicView: View {
    let ecran: Ecran
    let count: Int
    var onPick: (Categorie) -> Void
    var onAll: () -> Void
    @EnvironmentObject var store: AppStore
    @State private var tiles: [Categorie] = []
    @State private var loading = true

    var body: some View {
        ScrollView {
            if loading {
                ProgressView().frame(maxWidth: .infinity).padding(48)
            } else {
                let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: count == 9 ? 3 : 2)
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(tiles) { tile in
                        Button { onPick(tile) } label: {
                            Color.clear
                                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                                .overlay(RemoteImage(url: tile.image))
                                .overlay(LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom))
                                .overlay(alignment: .bottomLeading) {
                                    Text(tile.nom.uppercased())
                                        .font(store.theme.font(12, .medium))
                                        .tracking(1)
                                        .foregroundStyle(.white)
                                        .padding(10)
                                }
                                .clipped()
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button(action: onAll) {
                    Text("TOUT VOIR EN PLEIN ÉCRAN")
                        .font(store.theme.font(12, .medium))
                        .tracking(1)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .overlay(Rectangle().stroke(Color.primary))
                }
                .buttonStyle(.plain)
                .padding(20)
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let config = store.config else { return }
        // 1. Catégories du site, avec image (extension Machina Flux).
        if (ecran.fluxType ?? "wordpress").lowercased() == "wordpress",
           let src = ecran.fluxSource, let url = URL(string: src) {
            let cats = await FeedClient.categories(site: FeedClient.siteBase(url))
            if !cats.isEmpty {
                tiles = Array(cats.prefix(count))
                loading = false
                return
            }
        }
        // 2. Sinon : catégories présentes dans le flux lui-même.
        let items = (try? await FeedClient.load(FeedClient.candidates(for: ecran, in: config))) ?? []
        var seen: [Categorie] = []
        for a in items {
            let name = firstCategory(a)
            if !name.isEmpty && !seen.contains(where: { $0.nom == name }) {
                seen.append(Categorie(nom: name, flux: nil, image: a.image ?? a.vignette))
            }
        }
        tiles = Array(seen.prefix(count))
        loading = false
        if tiles.isEmpty { onAll() }
    }
}

/// Les contenus en plein écran, un par écran, qui défilent verticalement.
struct StoryFeed: View {
    let urls: [URL]
    let title: String
    var filter: String?
    var onBack: (() -> Void)?
    @EnvironmentObject var store: AppStore
    @State private var items: [Article] = []
    @State private var current: String?
    @State private var errorText: String?
    @State private var liked: Set<String> = []
    @State private var soundOn = false

    private var visible: [Article] {
        guard let filter else { return items }
        return items.filter { $0.categorie.components(separatedBy: ", ").contains(filter) }
    }

    private var origin: String {
        store.config.flatMap { FeedClient.wordpressOrigin(in: $0, except: nil) } ?? "https://machina.app"
    }

    var body: some View {
        GeometryReader { geo in
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(visible) { article in
                        StorySlide(
                            article: article,
                            active: current == article.id,
                            liked: liked.contains(article.id),
                            soundOn: soundOn,
                            origin: origin,
                            onLike: { toggleLike(article.id) },
                            onSound: { soundOn.toggle() }
                        )
                        .frame(width: geo.size.width, height: geo.size.height)
                        .id(article.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $current)
            .scrollIndicators(.hidden)
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .top) { topBar }
        .overlay {
            if items.isEmpty {
                if let errorText {
                    ErrorBox(text: errorText) { Task { await load() } }
                } else {
                    ProgressView().tint(.white)
                }
            }
        }
        .task { await load() }
    }

    private var topBar: some View {
        HStack {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold))
                }
                .accessibilityLabel("Retour à l’accueil")
            } else {
                Color.clear.frame(width: 20)
            }
            Spacer()
            Text(title).font(.system(size: 15, weight: .semibold))
            Spacer()
            Color.clear.frame(width: 20)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.4), radius: 2)
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private func toggleLike(_ id: String) {
        if liked.contains(id) { liked.remove(id) } else { liked.insert(id) }
    }

    private func load() async {
        do {
            items = try await FeedClient.load(urls)
            errorText = nil
            if current == nil { current = visible.first?.id }
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/// Un contenu : image ou vidéo plein écran, texte en bas, actions sur le côté.
struct StorySlide: View {
    let article: Article
    let active: Bool
    let liked: Bool
    let soundOn: Bool
    let origin: String
    var onLike: () -> Void
    var onSound: () -> Void
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Color.black
            RemoteImage(url: article.image ?? article.vignette)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            if active, let id = article.youtubeID {
                YouTubeCover(id: id, vertical: article.youtubeVertical, origin: origin)
            }
            if active, let video = article.video {
                LoopingVideo(url: video, muted: !soundOn)
            }
            LinearGradient(
                stops: [.init(color: .black.opacity(0.35), location: 0), .init(color: .clear, location: 0.18),
                        .init(color: .clear, location: 0.5), .init(color: .black.opacity(0.82), location: 1)],
                startPoint: .top, endPoint: .bottom
            )
            .allowsHitTesting(false)
            caption
        }
        .overlay(alignment: .bottomTrailing) { actions }
        .clipped()
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: 6) {
            (Text(store.theme.appName).bold() + Text(" · " + Fmt.ago(article.date)))
                .font(.system(size: 13))
            Text(article.titre)
                .font(.system(size: 18, weight: .bold))
                .multilineTextAlignment(.leading)
            if !article.extrait.isEmpty {
                Text(article.extrait).font(.system(size: 14)).lineLimit(2).opacity(0.92)
            }
            NavigationLink {
                ArticleView(article: article)
            } label: {
                Text("Lire la suite").font(.system(size: 14, weight: .bold))
            }
            if !firstCategory(article).isEmpty {
                Text(firstCategory(article).uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.ultraThinMaterial)
            }
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.45), radius: 3)
        .padding(.leading, 14)
        .padding(.trailing, 72)
        .padding(.bottom, 28)
    }

    private var actions: some View {
        VStack(spacing: 22) {
            Text(String(store.theme.appName.prefix(1)).uppercased())
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 42, height: 42)
                .background(Circle().fill(.white))
            Button(action: onLike) {
                Image(systemName: liked ? "heart.fill" : "heart").font(.system(size: 28))
                    .foregroundStyle(liked ? Color.red : Color.white)
            }
            .accessibilityLabel(liked ? "Retirer des favoris" : "Ajouter aux favoris")
            if article.video != nil {
                Button(action: onSound) {
                    Image(systemName: soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill").font(.system(size: 24))
                }
                .accessibilityLabel(soundOn ? "Couper le son" : "Activer le son")
            }
            if let link = article.lien {
                ShareLink(item: link) {
                    Image(systemName: "arrowshape.turn.up.right.fill").font(.system(size: 26))
                }
            }
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.5), radius: 2)
        .padding(.trailing, 12)
        .padding(.bottom, 40)
    }
}
