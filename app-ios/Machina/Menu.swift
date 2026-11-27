import SwiftUI

/// Écran « Carte du restaurant » : rubriques en haut, plats avec description, photo et prix,
/// puis la fiche du plat quand on le touche.
struct MenuView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @State private var selected = 0   // 0 = toute la carte, sinon la rubrique n° selected - 1

    private var sections: [Ecran.MenuSection] { ecran.sections ?? [] }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if sections.count > 1 {
                    chips
                }
                if sections.isEmpty {
                    ContentUnavailableView("La carte est vide", systemImage: "fork.knife",
                                           description: Text("Ajoutez des plats dans Machina Studio."))
                }
                ForEach(Array(sections.enumerated()), id: \.offset) { index, section in
                    if selected == 0 || selected - 1 == index {
                        sectionTitle(section.titre)
                        ForEach(section.plats) { plat in
                            NavigationLink {
                                DishView(plat: plat, devise: ecran.devise ?? "€", section: section.titre)
                            } label: {
                                DishRow(plat: plat, devise: ecran.devise ?? "€")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array((["Tout"] + sections.map(\.titre)).enumerated()), id: \.offset) { index, name in
                    let on = index == selected
                    Button { withAnimation(.snappy) { selected = index } } label: {
                        Text(store.theme.magazine ? name.uppercased() : name)
                            .font(store.theme.font(13, on ? .semibold : .regular))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .foregroundStyle(on ? Color(.systemBackground) : Color.primary)
                            .background(
                                RoundedRectangle(cornerRadius: store.theme.magazine ? 0 : 20)
                                    .fill(on ? (store.theme.magazine ? Color.primary : store.theme.accent) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: store.theme.magazine ? 0 : 20)
                                    .stroke(Color.secondary.opacity(on ? 0 : 0.35))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    @ViewBuilder
    private func sectionTitle(_ title: String) -> some View {
        if store.theme.magazine {
            Text(title.uppercased())
                .font(store.theme.font(13, .light))
                .tracking(2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) { Divider() }
                .padding(.horizontal, 16)
                .padding(.top, 14)
        } else {
            Text(title)
                .font(store.theme.titleFont(22))
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 4)
        }
    }
}

/// Prix lisible : « 9 » devient « 9 € », « 12.5 » devient « 12,5 € ».
func formatPrix(_ prix: String?, devise: String) -> String {
    guard let prix, !prix.isEmpty else { return "" }
    let isNumber = prix.range(of: #"^\d+([.,]\d{1,2})?$"#, options: .regularExpression) != nil
    return isNumber ? prix.replacingOccurrences(of: ".", with: ",") + "\u{00a0}" + devise : prix
}

/// Un plat dans la carte : nom, description, étiquettes et prix à gauche, photo à droite.
struct DishRow: View {
    let plat: Ecran.Plat
    let devise: String
    @EnvironmentObject var store: AppStore

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(plat.nom).font(store.theme.titleFont(16, relativeTo: .headline))
                if let d = plat.description, !d.isEmpty {
                    Text(d).font(store.theme.font(13)).foregroundStyle(.secondary).lineLimit(2)
                }
                if let tags = plat.tags, !tags.isEmpty {
                    TagsView(tags: Array(tags.prefix(2)))
                }
                Text(formatPrix(plat.prix, devise: devise))
                    .font(store.theme.font(14, .bold))
                    .foregroundStyle(store.theme.magazine ? Color.primary : store.theme.accent)
            }
            Spacer(minLength: 0)
            if let url = plat.image.flatMap(URL.init(string:)) {
                RemoteImage(url: url)
                    .frame(width: 76, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: store.theme.magazine ? 0 : 14))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) { Divider().padding(.horizontal, 16) }
        .contentShape(Rectangle())
    }
}

struct TagsView: View {
    let tags: [String]
    @EnvironmentObject var store: AppStore

    var body: some View {
        HStack(spacing: 6) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(store.theme.accent.opacity(0.14)))
            }
        }
    }
}

/// Fiche d'un plat : grande photo, nom, prix, étiquettes et description.
struct DishView: View {
    let plat: Ecran.Plat
    let devise: String
    let section: String
    @EnvironmentObject var store: AppStore
    @State private var viewer: ViewerItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let url = plat.image.flatMap(URL.init(string:)) {
                    FilledImage(url: url, ratio: 4.0 / 3.5)
                        .contentShape(Rectangle())
                        .onTapGesture { viewer = ViewerItem(url: url, title: plat.nom) }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(store.theme.magazine ? section.uppercased() : section)
                        .font(store.theme.font(12, .semibold))
                        .foregroundStyle(.secondary)
                    Text(plat.nom).font(store.theme.titleFont(28))
                    Text(formatPrix(plat.prix, devise: devise))
                        .font(store.theme.font(20, .bold))
                        .foregroundStyle(store.theme.magazine ? Color.primary : store.theme.accent)
                    if let tags = plat.tags, !tags.isEmpty {
                        TagsView(tags: tags)
                    }
                    if let d = plat.description, !d.isEmpty {
                        Text(d).font(store.theme.font(17)).padding(.top, 4)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 24)
        }
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $viewer) { item in
            ImageViewer(url: item.url, caption: item.caption, title: item.title)
        }
    }
}
