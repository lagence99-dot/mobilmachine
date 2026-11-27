import SwiftUI

/// Article complet : image ou vidéo, titre, date, auteur, chapô, texte, « À lire également ».
struct ArticleView: View {
    let article: Article
    var others: [Article] = []
    @EnvironmentObject var store: AppStore
    @State private var htmlHeight: CGFloat = 120
    @State private var viewer: ViewerItem?

    private var origin: String {
        store.config.flatMap { FeedClient.wordpressOrigin(in: $0, except: nil) } ?? "https://machina.app"
    }

    private var related: [Article] {
        Array(others.filter { $0.id != article.id }.prefix(4))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                media
                VStack(alignment: .leading, spacing: 10) {
                    if !firstCategory(article).isEmpty {
                        Text(firstCategory(article).uppercased())
                            .font(store.theme.font(11, .bold))
                            .tracking(1)
                    }
                    Text(article.titre)
                        .font(store.theme.titleFont(27))
                    if article.date != nil {
                        meta(label: "Publié le", value: Fmt.long(article.date))
                    }
                    if !article.auteur.isEmpty {
                        meta(label: "Par", value: article.auteur)
                    }
                    if !article.extrait.isEmpty {
                        Text(article.extrait)
                            .font(store.theme.font(16, .medium))
                            .padding(.leading, 12)
                            .overlay(alignment: .leading) { Rectangle().frame(width: 3) }
                            .padding(.vertical, 8)
                    }
                    if !article.contenu.isEmpty {
                        HTMLView(html: article.contenu, magazine: store.theme.magazine,
                                 baseURL: URL(string: origin), height: $htmlHeight)
                            .frame(height: htmlHeight)
                    }
                }
                .padding(16)

                if !related.isEmpty {
                    Text("À LIRE ÉGALEMENT")
                        .font(store.theme.font(13, .bold))
                        .tracking(1)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 10)
                        .overlay(alignment: .bottom) { Rectangle().frame(height: 3) }
                        .padding(.horizontal, 24)
                        .padding(.top, 12)
                    ForEach(related) { a in
                        NavigationLink {
                            ArticleView(article: a, others: others)
                        } label: {
                            ArticleRow(article: a)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let link = article.lien {
                    ShareLink(item: link)
                }
            }
        }
        .fullScreenCover(item: $viewer) { item in
            ImageViewer(url: item.url, caption: item.caption, title: item.title)
        }
    }

    @ViewBuilder
    private var media: some View {
        if let id = article.youtubeID {
            YouTubeView(id: id, origin: origin)
                .aspectRatio(article.youtubeVertical ? 9.0 / 16.0 : 16.0 / 9.0, contentMode: .fit)
                .frame(maxWidth: article.youtubeVertical ? 260 : .infinity)
                .frame(maxWidth: .infinity)
        } else if let url = article.image {
            FilledImage(url: url, ratio: 4.0 / 3.0)
                .contentShape(Rectangle())
                .onTapGesture { viewer = ViewerItem(url: url, caption: article.legende, title: article.titre) }
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Agrandir l’image")
        }
    }

    private func meta(label: String, value: String) -> some View {
        (Text(label.uppercased() + " ").foregroundStyle(.secondary) + Text(value.uppercased()).bold())
            .font(store.theme.font(10))
            .tracking(0.6)
    }
}
