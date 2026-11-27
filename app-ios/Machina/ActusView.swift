import SwiftUI

/// Écran Actualités : rubriques en haut, une grande image pour ouvrir chaque jour, puis la liste.
struct ActusView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @State private var articles: [Article] = []
    @State private var errorText: String?
    @State private var loading = true
    @State private var rubrique = 0

    private var rubriques: [String] {
        var seen: [String] = []
        for a in articles {
            let c = firstCategory(a)
            if !c.isEmpty && !seen.contains(c) { seen.append(c) }
        }
        return ["À la une"] + seen
    }

    private var filtered: [Article] {
        guard rubrique > 0, rubrique < rubriques.count else { return articles }
        let name = rubriques[rubrique]
        return articles.filter { $0.categorie.components(separatedBy: ", ").contains(name) }
    }

    /// Un groupe par jour de publication.
    private var days: [DayGroup] {
        var groups: [DayGroup] = []
        for a in filtered {
            let key = a.date.map { Calendar.current.startOfDay(for: $0) }
            if let last = groups.last, last.day == key {
                groups[groups.count - 1].items.append(a)
            } else {
                groups.append(DayGroup(day: key, items: [a]))
            }
        }
        return groups
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if rubriques.count > 1 {
                    RubriquesBar(items: rubriques, selected: $rubrique)
                }
                if loading && articles.isEmpty {
                    ProgressView().frame(maxWidth: .infinity).padding(48)
                } else if let errorText, articles.isEmpty {
                    ErrorBox(text: errorText) { Task { await load() } }
                } else if filtered.isEmpty {
                    Text("Aucun article dans cette rubrique.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(40)
                } else {
                    ForEach(days) { group in
                        DaySection(group: group, all: articles)
                    }
                }
            }
        }
        .refreshable { await load() }
        .task { if articles.isEmpty { await load() } }
    }

    private func load() async {
        guard let config = store.config else { return }
        loading = true
        do {
            articles = try await FeedClient.load(FeedClient.candidates(for: ecran, in: config))
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
        loading = false
    }
}

struct DayGroup: Identifiable {
    var day: Date?
    var items: [Article]
    var id: String { (day.map { "\($0.timeIntervalSince1970)" } ?? "sans-date") + (items.first?.id ?? "") }
}

func firstCategory(_ a: Article) -> String {
    a.categorie.components(separatedBy: ", ").first ?? ""
}

/// Rubriques en haut : texte en capitales, la rubrique active soulignée.
struct RubriquesBar: View {
    let items: [String]
    @Binding var selected: Int
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, name in
                    Button {
                        selected = index
                    } label: {
                        Text(name.uppercased())
                            .font(store.theme.font(12, index == selected ? .bold : .light))
                            .tracking(0.8)
                            .padding(.vertical, 11)
                            .overlay(alignment: .bottom) {
                                Rectangle()
                                    .fill(index == selected ? Color.primary : .clear)
                                    .frame(height: 3)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .overlay(alignment: .bottom) { Divider() }
    }
}

/// Une journée : une grande image, puis les autres articles du jour.
struct DaySection: View {
    let group: DayGroup
    let all: [Article]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let first = group.items.first {
                NavigationLink {
                    ArticleView(article: first, others: all)
                } label: {
                    HeroCard(article: first, label: Fmt.dayLabel(group.day).isEmpty ? firstCategory(first) : Fmt.dayLabel(group.day))
                }
                .buttonStyle(.plain)
            }
            ForEach(group.items.dropFirst()) { a in
                NavigationLink {
                    ArticleView(article: a, others: all)
                } label: {
                    ArticleRow(article: a, timeOnly: true)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 22)
    }
}

/// Grande image pleine largeur, avec un encart blanc qui la chevauche.
struct HeroCard: View {
    let article: Article
    let label: String
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(spacing: 0) {
            FilledImage(url: article.image ?? article.vignette, ratio: 1 / 0.82)
                .overlay { if article.youtubeID != nil { PlayBadge(size: 50) } }
            VStack(spacing: 10) {
                Text(label.uppercased())
                    .font(store.theme.font(10, .bold))
                    .tracking(1)
                Text(article.titre)
                    .font(store.theme.titleFont(20))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: store.theme.corner))
            .shadow(color: .black.opacity(0.09), radius: 12, y: 6)
            .padding(.horizontal, 16)
            .offset(y: -40)
            .padding(.bottom, -40)
        }
    }
}

/// Ligne de liste : vignette à gauche, titre fin, catégorie et heure.
struct ArticleRow: View {
    let article: Article
    var timeOnly = false
    @EnvironmentObject var store: AppStore

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            RemoteImage(url: article.vignette ?? article.image)
                .frame(width: 88, height: 70)
                .clipShape(RoundedRectangle(cornerRadius: store.theme.magazine ? 0 : 8))
                .overlay { if article.youtubeID != nil { PlayBadge() } }
            VStack(alignment: .leading, spacing: 6) {
                Text(article.titre)
                    .font(store.theme.font(15))
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    if !firstCategory(article).isEmpty {
                        Text(firstCategory(article)).font(store.theme.font(10, .bold))
                    }
                    Text(timeOnly ? (article.date.map(Fmt.hhmm) ?? "") : Fmt.short(article.date))
                        .font(store.theme.font(10))
                        .foregroundStyle(.secondary)
                }
                .textCase(.uppercase)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) { Divider().padding(.horizontal, 16) }
        .contentShape(Rectangle())
    }
}
