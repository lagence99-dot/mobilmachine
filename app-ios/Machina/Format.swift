import Foundation

/// Dates en français, au format de l'aperçu Machina Studio.
enum Fmt {
    static let fr = Locale(identifier: "fr_FR")

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = fr
        f.dateFormat = format
        return f
    }

    /// « 11H30 »
    static func hhmm(_ d: Date) -> String { formatter("HH'H'mm").string(from: d) }

    /// « 24 novembre » (avec l'année si ce n'est pas l'année en cours)
    static func dayMonth(_ d: Date) -> String {
        let sameYear = Calendar.current.isDate(d, equalTo: Date(), toGranularity: .year)
        return formatter(sameYear ? "d MMMM" : "d MMMM yyyy").string(from: d)
    }

    /// « Aujourd’hui », « Hier » ou « 24 novembre »
    static func dayLabel(_ d: Date?) -> String {
        guard let d else { return "" }
        if Calendar.current.isDateInToday(d) { return "Aujourd’hui" }
        if Calendar.current.isDateInYesterday(d) { return "Hier" }
        return dayMonth(d)
    }

    /// L'heure si c'est aujourd'hui, sinon la date.
    static func short(_ d: Date?) -> String {
        guard let d else { return "" }
        return Calendar.current.isDateInToday(d) ? hhmm(d) : dayMonth(d)
    }

    /// « 27 novembre 2026 à 11H30 »
    static func long(_ d: Date?) -> String {
        guard let d else { return "" }
        return formatter("d MMMM yyyy 'à' HH'H'mm").string(from: d)
    }

    /// « il y a 2 h »
    static func ago(_ d: Date?) -> String {
        guard let d else { return "" }
        let f = RelativeDateTimeFormatter()
        f.locale = fr
        f.unitsStyle = .short
        return f.localizedString(for: d, relativeTo: Date())
    }
}
