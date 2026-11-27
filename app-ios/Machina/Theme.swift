import SwiftUI

/// Style visuel de l'app, tiré de config.json.
/// « Magazine » : Helvetica Neue Light, noir et blanc, coins carrés, images pleine largeur.
struct Theme {
    var magazine: Bool
    var accent: Color
    var colorScheme: ColorScheme?
    var appName: String
    /// Police des titres choisie dans Machina Studio.
    var police: String

    init(config: AppConfig?) {
        magazine = (config?.design?.style ?? "magazine") == "magazine"
        let hex = config?.app.couleurPrincipale ?? "#000000"
        accent = magazine ? Color.primary : Color(hex: hex)
        switch config?.app.apparence {
        case "light": colorScheme = .light
        case "dark": colorScheme = .dark
        default: colorScheme = nil
        }
        appName = config?.app.nom ?? "Machina"
        police = config?.design?.police ?? (magazine ? "helvetica" : "system")
    }

    /// Police des titres (noms d'écrans, grands titres, plats).
    func titleFont(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        if magazine { return font(size, .light, relativeTo: style) }
        switch police {
        case "serif": return .system(size: size, weight: .medium, design: .serif)
        case "rounded": return .system(size: size, weight: .bold, design: .rounded)
        case "helvetica": return .custom("HelveticaNeue-Light", size: size, relativeTo: style)
        default: return .system(size: size, weight: .semibold)
        }
    }

    var corner: CGFloat { magazine ? 0 : 14 }

    /// Police du texte. En style Magazine : Helvetica Neue (fine par défaut), qui suit la taille de texte choisie par l'utilisateur.
    func font(_ size: CGFloat, _ weight: Font.Weight = .light, relativeTo style: Font.TextStyle = .body) -> Font {
        guard magazine else { return .system(size: size, weight: weight == .light ? .regular : weight) }
        let name: String
        switch weight {
        case .ultraLight, .thin: name = "HelveticaNeue-Thin"
        case .light: name = "HelveticaNeue-Light"
        case .regular: name = "HelveticaNeue"
        case .medium, .semibold: name = "HelveticaNeue-Medium"
        default: name = "HelveticaNeue-Bold"
        }
        return .custom(name, size: size, relativeTo: style)
    }
}

extension Color {
    /// Couleur à partir d'un code hexadécimal « #RRGGBB ».
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
