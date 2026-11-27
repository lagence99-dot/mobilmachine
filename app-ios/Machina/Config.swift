import Foundation

// Modèle du fichier config.json produit par Machina Studio.
// Tous les champs propres à un type d'écran sont facultatifs :
// chaque écran n'utilise que les siens.

struct AppConfig: Decodable {
    var app: AppInfo
    var design: Design?
    var navigation: Navigation
    var ecrans: [Ecran]
}

struct AppInfo: Decodable {
    var nom: String
    var identifiant: String?
    var couleurPrincipale: String?
    var apparence: String?
}

struct Design: Decodable {
    var style: String?
    /// Police des titres : "helvetica", "system", "serif" ou "rounded".
    var police: String?
}

struct Navigation: Decodable {
    /// "onglets", "tuiles" ou "tiroir".
    var type: String
}

struct Ecran: Decodable, Identifiable, Hashable {
    var id: String
    var type: String
    var titre: String
    var icone: String?

    // Présentation
    var source: String?
    var sousTitre: String?
    var texte: String?
    var image: String?
    var adresse: String?      // page WordPress (Présentation) ou adresse postale (Contact)
    var flux: String?

    // Actualités et flux vertical
    var fluxType: String?
    var fluxSource: String?
    var nombreArticles: Int?
    var accueil: Accueil?

    // Autres écrans
    var rubriques: [String]?
    var images: [String]?
    var lieux: [Lieu]?
    var rayonKm: Double?
    var elements: [Element]?
    var placeholder: String?
    var indexAlphabetique: Bool?
    var evenements: [Evenement]?
    var mail: String?
    var tel: String?
    var documents: [Document]?
    var url: String?

    // Carte du restaurant
    var devise: String?
    var sections: [MenuSection]?

    struct MenuSection: Decodable, Hashable, Identifiable {
        var titre: String
        var plats: [Plat]
        var id: String { titre }
    }

    struct Plat: Decodable, Hashable, Identifiable {
        var nom: String
        var prix: String?
        var description: String?
        var image: String?
        var tags: [String]?
        var id: String { nom + (prix ?? "") }
    }

    struct Accueil: Decodable, Hashable {
        var type: String?
        var vignettes: Int?
    }

    struct Lieu: Decodable, Hashable, Identifiable {
        var nom: String
        var lat: Double?
        var lng: Double?
        var id: String { "\(nom)-\(lat ?? 0)-\(lng ?? 0)" }
    }

    struct Element: Decodable, Hashable, Identifiable {
        var titre: String
        var detail: String?
        var id: String { titre + (detail ?? "") }
    }

    struct Evenement: Decodable, Hashable, Identifiable {
        var date: String
        var titre: String
        var lieu: String?
        var id: String { date + titre }
    }

    struct Document: Decodable, Hashable, Identifiable {
        var titre: String
        var url: String
        var id: String { url }
    }

    static func == (a: Ecran, b: Ecran) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// Nom du symbole SF Symbols correspondant à l'icône choisie dans Machina Studio (nil = sans icône).
    var symbol: String? {
        guard let icone, icone != "none" else { return nil }
        let map: [String: String] = [
            "home": "house", "news": "newspaper", "list": "list.bullet", "map": "map",
            "calendar": "calendar", "mail": "envelope", "doc": "doc.text", "pin": "mappin.and.ellipse",
            "globe": "globe", "image": "photo.on.rectangle", "search": "magnifyingglass", "info": "info.circle",
            "grid": "square.grid.2x2", "star": "star", "bike": "bicycle", "phone": "phone", "play": "play.rectangle",
            "fork": "fork.knife", "bag": "bag", "school": "graduationcap", "heart2": "heart"
        ]
        return map[icone] ?? "circle"
    }
}
