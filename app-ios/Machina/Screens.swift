import SwiftUI
import MapKit
import CoreLocation

// MARK: - Présentation (saisie manuelle ou article / page WordPress)

struct PresentationView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @State private var page: Article?
    @State private var errorText: String?

    var body: some View {
        if ecran.source == "wordpress" {
            Group {
                if let page {
                    ArticleView(article: page)
                } else if let errorText {
                    ScrollView { ErrorBox(text: errorText) { Task { await load() } } }
                } else {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .task { if page == nil { await load() } }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let image = ecran.image.flatMap(URL.init(string:)) {
                        FilledImage(url: image, ratio: 4.0 / 3.0)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        if let sousTitre = ecran.sousTitre, !sousTitre.isEmpty {
                            Text(sousTitre).font(store.theme.font(20, .medium))
                        }
                        Text(ecran.texte ?? "").font(store.theme.font(17))
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 24)
            }
        }
    }

    private func load() async {
        do {
            let items = try await FeedClient.load(FeedClient.pageCandidates(for: ecran))
            if let first = items.first {
                page = first
            } else {
                errorText = "Aucun article ni page publié ne correspond à cette adresse."
            }
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Listes

struct ListeView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        List(ecran.elements ?? []) { item in
            VStack(alignment: .leading, spacing: 3) {
                Text(item.titre).font(store.theme.font(16, .regular))
                if let detail = item.detail, !detail.isEmpty {
                    Text(detail).font(store.theme.font(13)).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .listStyle(.plain)
    }
}

struct SectionsView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        List(ecran.rubriques ?? [], id: \.self) { name in
            Text(name).font(store.theme.font(17))
        }
        .listStyle(.plain)
    }
}

struct RechercheView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @State private var query = ""

    private var results: [Ecran.Element] {
        let all = (ecran.elements ?? []).sorted { $0.titre.localizedCompare($1.titre) == .orderedAscending }
        guard !query.isEmpty else { return all }
        return all.filter {
            $0.titre.localizedCaseInsensitiveContains(query) || ($0.detail ?? "").localizedCaseInsensitiveContains(query)
        }
    }

    private var letters: [String] {
        var out: [String] = []
        for item in results {
            let l = String(item.titre.prefix(1)).uppercased()
            if !out.contains(l) { out.append(l) }
        }
        return out
    }

    var body: some View {
        List {
            if ecran.indexAlphabetique == true {
                ForEach(letters, id: \.self) { letter in
                    Section(letter) {
                        ForEach(results.filter { String($0.titre.prefix(1)).uppercased() == letter }) { row($0) }
                    }
                }
            } else {
                ForEach(results) { row($0) }
            }
        }
        .listStyle(.plain)
        .searchable(text: $query, prompt: ecran.placeholder ?? "Rechercher")
    }

    private func row(_ item: Ecran.Element) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(item.titre).font(store.theme.font(16, .regular))
            if let detail = item.detail, !detail.isEmpty {
                Text(detail).font(store.theme.font(13)).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Événements

struct EvenementsView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        List(ecran.evenements ?? []) { event in
            HStack(spacing: 14) {
                VStack(spacing: 0) {
                    Text(day(event.date)).font(store.theme.font(20, .regular))
                    Text(month(event.date)).font(.caption2).textCase(.uppercase).foregroundStyle(.secondary)
                }
                .frame(width: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(event.titre).font(store.theme.font(16, .regular))
                    if let lieu = event.lieu, !lieu.isEmpty {
                        Text(lieu).font(store.theme.font(13)).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .listStyle(.plain)
    }

    private func parsed(_ s: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: s)
    }

    private func day(_ s: String) -> String {
        guard let d = parsed(s) else { return "?" }
        return String(Calendar.current.component(.day, from: d))
    }

    private func month(_ s: String) -> String {
        guard let d = parsed(s) else { return "" }
        let f = DateFormatter()
        f.locale = Fmt.fr
        f.dateFormat = "MMM"
        return f.string(from: d)
    }
}

// MARK: - Contact

struct ContactView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let texte = ecran.texte, !texte.isEmpty {
                    Text(texte).font(store.theme.font(17)).foregroundStyle(.secondary)
                }
                if let tel = ecran.tel, !tel.isEmpty,
                   let url = URL(string: "tel:" + tel.filter { $0.isNumber || $0 == "+" }) {
                    Link(destination: url) { actionLabel("Appeler", system: "phone") }
                }
                if let mail = ecran.mail, !mail.isEmpty, let url = URL(string: "mailto:" + mail) {
                    Link(destination: url) { actionLabel("Écrire un e-mail", system: "envelope") }
                }
                VStack(alignment: .leading, spacing: 12) {
                    if let tel = ecran.tel, !tel.isEmpty { info("Téléphone", tel) }
                    if let mail = ecran.mail, !mail.isEmpty { info("E-mail", mail) }
                    if let adresse = ecran.adresse, !adresse.isEmpty {
                        let query = adresse.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        if let maps = URL(string: "https://maps.apple.com/?q=" + query) {
                            Link(destination: maps) { info("Adresse", adresse) }
                        }
                    }
                }
                .padding(.top, 8)
            }
            .padding(16)
        }
    }

    private func actionLabel(_ title: String, system: String) -> some View {
        Label(title.uppercased(), systemImage: system)
            .font(store.theme.font(14, .medium))
            .tracking(0.8)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(Color(.systemBackground))
            .background(RoundedRectangle(cornerRadius: store.theme.corner).fill(Color.primary))
    }

    private func info(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(store.theme.font(16, .regular)).foregroundStyle(.primary)
        }
    }
}

// MARK: - Documents PDF et page web

struct DocumentsView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore

    var body: some View {
        List(ecran.documents ?? []) { doc in
            if let url = URL(string: doc.url) {
                NavigationLink {
                    WebView(url: url).navigationTitle(doc.titre).navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label(doc.titre, systemImage: "doc.text").font(store.theme.font(16, .regular))
                }
            }
        }
        .listStyle(.plain)
    }
}

struct WebScreen: View {
    let ecran: Ecran

    var body: some View {
        if let url = ecran.url.flatMap(URL.init(string:)) {
            WebView(url: url).ignoresSafeArea(edges: .bottom)
        } else {
            ContentUnavailableView("Adresse manquante", systemImage: "globe")
        }
    }
}

// MARK: - Galerie

struct GalerieView: View {
    let ecran: Ecran
    @State private var viewer: ViewerItem?
    private let columns = [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach((ecran.images ?? []).compactMap(URL.init(string:)), id: \.self) { url in
                    FilledImage(url: url, ratio: 1)
                        .contentShape(Rectangle())
                        .onTapGesture { viewer = ViewerItem(url: url, title: ecran.titre) }
                }
            }
        }
        .fullScreenCover(item: $viewer) { item in
            ImageViewer(url: item.url, caption: item.caption, title: item.title)
        }
    }
}

// MARK: - Carte et « Autour de moi »

final class LocationModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var location: CLLocation?
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
    }

    func start() {
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        DispatchQueue.main.async { self.location = locations.last }
    }
}

struct CarteView: View {
    let ecran: Ecran
    @EnvironmentObject var store: AppStore
    @StateObject private var locator = LocationModel()

    private var autour: Bool { ecran.type == "autour" }

    private var places: [Ecran.Lieu] {
        let list = (ecran.lieux ?? []).filter { $0.lat != nil && $0.lng != nil }
        guard autour, let here = locator.location else { return list }
        return list.sorted { distance($0, from: here) < distance($1, from: here) }
    }

    var body: some View {
        VStack(spacing: 0) {
            Map(initialPosition: .automatic) {
                ForEach(places) { place in
                    Marker(place.nom, coordinate: CLLocationCoordinate2D(latitude: place.lat ?? 0, longitude: place.lng ?? 0))
                }
                if autour {
                    UserAnnotation()
                }
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .frame(height: 300)
            List(places) { place in
                VStack(alignment: .leading, spacing: 3) {
                    Text(place.nom).font(store.theme.font(16, .regular))
                    Text(subtitle(place)).font(store.theme.font(13)).foregroundStyle(.secondary)
                }
            }
            .listStyle(.plain)
        }
        .onAppear { if autour { locator.start() } }
    }

    private func distance(_ place: Ecran.Lieu, from here: CLLocation) -> CLLocationDistance {
        CLLocation(latitude: place.lat ?? 0, longitude: place.lng ?? 0).distance(from: here)
    }

    private func subtitle(_ place: Ecran.Lieu) -> String {
        if autour, let here = locator.location {
            let km = distance(place, from: here) / 1000
            return String(format: "à %.1f km", km).replacingOccurrences(of: ".", with: ",")
        }
        return String(format: "%.3f, %.3f", place.lat ?? 0, place.lng ?? 0)
    }
}
