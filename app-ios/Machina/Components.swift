import SwiftUI
import WebKit
import AVFoundation

// MARK: - Image distante

/// Image chargée depuis internet, qui remplit son cadre (ou s'y ajuste).
struct RemoteImage: View {
    let url: URL?
    var contentMode: ContentMode = .fill

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
            switch phase {
            case .success(let image):
                image.resizable().aspectRatio(contentMode: contentMode)
            default:
                Rectangle().fill(Color.secondary.opacity(0.12))
            }
        }
    }
}

/// Bloc d'image aux proportions fixes, l'image étant agrandie depuis le centre pour le remplir.
struct FilledImage: View {
    let url: URL?
    var ratio: CGFloat = 4.0 / 3.0

    var body: some View {
        Color.clear
            .aspectRatio(ratio, contentMode: .fit)
            .overlay(RemoteImage(url: url))
            .clipped()
    }
}

/// Pastille « lecture » sur les miniatures de vidéos.
struct PlayBadge: View {
    var size: CGFloat = 30

    var body: some View {
        Image(systemName: "play.fill")
            .font(.system(size: size * 0.4))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(.black.opacity(0.55)))
    }
}

// MARK: - Logo texte (style Magazine)

struct Wordmark: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Text(store.theme.appName.uppercased())
            .font(store.theme.font(19, .light, relativeTo: .headline))
            .tracking(6)
            .lineLimit(1)
    }
}

/// En style Magazine, le nom de l'app s'affiche au centre de la barre du haut.
struct MagazineHeader: ViewModifier {
    let enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.toolbar {
                ToolbarItem(placement: .principal) { Wordmark() }
            }
        } else {
            content
        }
    }
}

// MARK: - Message d'erreur

struct ErrorBox: View {
    let text: String
    var retry: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Contenu non chargé").font(.headline)
            Text(text).font(.subheadline).foregroundStyle(.secondary)
            if let retry {
                Button("Réessayer", action: retry).buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.1))
        .padding(16)
    }
}

// MARK: - Contenu HTML d'un article

/// Affiche le texte HTML d'un article avec la typographie de l'app ; la hauteur s'adapte au contenu.
struct HTMLView: UIViewRepresentable {
    let html: String
    let magazine: Bool
    var baseURL: URL?
    @Binding var height: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.scrollView.isScrollEnabled = false
        web.isOpaque = false
        web.backgroundColor = .clear
        context.coordinator.lastHTML = html
        web.loadHTMLString(document, baseURL: baseURL)
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastHTML != html {
            context.coordinator.lastHTML = html
            web.loadHTMLString(document, baseURL: baseURL)
        }
    }

    private var document: String {
        let family = magazine ? "'HelveticaNeue-Light','Helvetica Neue',Arial,sans-serif" : "-apple-system,sans-serif"
        let weight = magazine ? "300" : "400"
        let css = "html{color-scheme:light dark}body{margin:0;font-family:" + family + ";font-weight:" + weight
            + ";font-size:17px;line-height:1.7;background:transparent;-webkit-text-size-adjust:100%}"
            + "img,video,iframe{max-width:100%;height:auto}figure{margin:0 0 16px}a{color:inherit}"
            + "h2,h3{font-weight:500;line-height:1.3}p{margin:0 0 14px}"
        return "<!doctype html><html><head><meta name='viewport' content='width=device-width,initial-scale=1'><style>"
            + css + "</style></head><body>" + html + "</body></html>"
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: HTMLView
        var lastHTML = ""

        init(_ parent: HTMLView) { self.parent = parent }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            measure(webView)
            // Les images arrivent après : on mesure de nouveau un peu plus tard.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in self?.measure(webView) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in self?.measure(webView) }
        }

        private func measure(_ webView: WKWebView) {
            webView.evaluateJavaScript("document.documentElement.scrollHeight") { [weak self] value, _ in
                guard let self, let number = value as? NSNumber else { return }
                let h = CGFloat(number.doubleValue)
                if abs(h - self.parent.height) > 1 {
                    DispatchQueue.main.async { self.parent.height = h }
                }
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if action.navigationType == .linkActivated, let url = action.request.url {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }
}

// MARK: - Page web

struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.allowsBackForwardNavigationGestures = true
        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}
}

// MARK: - Lecteur YouTube officiel

/// Lecteur YouTube officiel (youtube-nocookie), comme l'exigent les conditions de YouTube.
struct YouTubeView: UIViewRepresentable {
    let id: String
    var autoplay = false
    /// Adresse d'origine envoyée à YouTube (votre site) : sans elle, certaines vidéos refusent de se lancer.
    var origin: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        var params = "playsinline=1&rel=0"
        if autoplay { params += "&autoplay=1&mute=1&controls=0&loop=1&playlist=" + id }
        let html = "<!doctype html><html><head><meta name='viewport' content='width=device-width,initial-scale=1'>"
            + "<style>html,body{margin:0;height:100%;background:#000}iframe{position:absolute;inset:0;width:100%;height:100%;border:0}</style>"
            + "</head><body><iframe src='https://www.youtube-nocookie.com/embed/" + id + "?" + params
            + "' allow='autoplay; encrypted-media; picture-in-picture; fullscreen' allowfullscreen"
            + " referrerpolicy='strict-origin-when-cross-origin'></iframe></body></html>"
        web.loadHTMLString(html, baseURL: URL(string: origin))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}
}

/// Vidéo YouTube qui remplit tout l'écran, agrandie depuis le centre.
struct YouTubeCover: View {
    let id: String
    let vertical: Bool
    let origin: String

    var body: some View {
        GeometryReader { geo in
            let ratio: CGFloat = vertical ? 9.0 / 16.0 : 16.0 / 9.0
            let screen = geo.size.width / max(geo.size.height, 1)
            let w = screen > ratio ? geo.size.width : geo.size.height * ratio
            YouTubeView(id: id, autoplay: true, origin: origin)
                .frame(width: w, height: w / ratio)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                .allowsHitTesting(false)
        }
        .clipped()
    }
}

// MARK: - Vidéo en boucle (fichier .mp4 de l'article)

struct LoopingVideo: View {
    let url: URL
    let muted: Bool
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?

    var body: some View {
        PlayerLayerView(player: player)
            .onAppear {
                let p = AVQueuePlayer()
                looper = AVPlayerLooper(player: p, templateItem: AVPlayerItem(url: url))
                p.isMuted = muted
                p.play()
                player = p
            }
            .onDisappear {
                player?.pause()
                player = nil
                looper = nil
            }
            .onChange(of: muted) { _, newValue in player?.isMuted = newValue }
    }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer?

    func makeUIView(context: Context) -> PlayerUIView { PlayerUIView() }

    func updateUIView(_ view: PlayerUIView, context: Context) {
        view.playerLayer.player = player
    }

    final class PlayerUIView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        override init(frame: CGRect) {
            super.init(frame: frame)
            playerLayer.videoGravity = .resizeAspectFill
            backgroundColor = .black
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) non utilisé") }
    }
}

// MARK: - Visionneuse d'image plein écran

struct ImageViewer: View {
    let url: URL
    let caption: String
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var showUI = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image {
                // Fond : la même image, floutée.
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                    .clipped()
                    .blur(radius: 30)
                    .opacity(0.55)
                    .ignoresSafeArea()
                // Au moins 1 080 px de large : plein écran ; sinon, taille réelle (écran @3x).
                let pixels = image.size.width * image.scale
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: pixels >= 1080 ? .infinity : pixels / 3)
            } else {
                ProgressView().tint(.white)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { showUI.toggle() } }
        .overlay(alignment: .top) {
            if showUI {
                HStack(spacing: 14) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 20, weight: .light))
                    }
                    .accessibilityLabel("Fermer")
                    Text(title.uppercased())
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Color.black)
            }
        }
        .overlay(alignment: .bottom) {
            if showUI && !caption.isEmpty {
                Text(caption)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color.black)
            }
        }
        .statusBarHidden(!showUI)
        .task {
            if let result = try? await URLSession.shared.data(from: url) {
                image = UIImage(data: result.0)
            }
        }
    }
}

/// Adresse utilisable avec `.fullScreenCover(item:)`.
struct ViewerItem: Identifiable {
    let url: URL
    var caption = ""
    var title = ""
    var id: String { url.absoluteString }
}
