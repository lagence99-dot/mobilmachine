import Foundation

/// Un contenu affiché par l'app : article WordPress, page, élément RSS ou vidéo YouTube.
struct Article: Identifiable, Hashable {
    var id: String
    var titre: String
    var extrait: String
    var contenu: String
    var lien: URL?
    var auteur: String
    var categorie: String
    var date: Date?
    var image: URL?
    var vignette: URL?
    var legende: String
    var video: URL?
    var youtubeID: String?
    var youtubeVertical: Bool
}

/// Une catégorie du site (accueil en mosaïque du flux vertical).
struct Categorie: Identifiable, Hashable {
    var nom: String
    var flux: URL?
    var image: URL?
    var id: String { nom }
}

enum FeedError: LocalizedError {
    case noAddress, http(Int), format, unreachable

    var errorDescription: String? {
        switch self {
        case .noAddress: return "Aucune adresse de flux n’est indiquée pour cet écran."
        case .http(404): return "Aucun flux à cette adresse (erreur 404). Vérifiez l’adresse et que l’extension Machina Flux est activée."
        case .http(let code) where code == 401 || code == 403: return "Accès refusé (\(code)) : une extension de sécurité bloque l’API du site."
        case .http(let code): return "Le site répond avec une erreur \(code)."
        case .format: return "La réponse n’est ni un flux WordPress ni un flux RSS."
        case .unreachable: return "Impossible de joindre le site. Vérifiez votre connexion internet."
        }
    }
}

enum FeedClient {

    // MARK: Adresses à essayer (mêmes règles que Machina Studio)

    static func candidates(for e: Ecran, in config: AppConfig) -> [URL] {
        let n = min(50, max(1, e.nombreArticles ?? 10))
        let src = (e.fluxSource ?? "").trimmingCharacters(in: .whitespaces)
        let type = (e.fluxType ?? "wordpress").lowercased()

        if type == "youtube" {
            if src.contains("/machina/v1/youtube"), let u = URL(string: src) { return [u] }
            guard !src.isEmpty, let origin = wordpressOrigin(in: config, except: e),
                  var c = URLComponents(string: origin + "/wp-json/machina/v1/youtube") else { return [] }
            c.queryItems = [URLQueryItem(name: "chaine", value: src), URLQueryItem(name: "par_page", value: String(min(15, n)))]
            return c.url.map { [$0] } ?? []
        }
        guard let url = URL(string: src), url.scheme == "https" else { return [] }
        if type == "rss" { return [url] }
        return wordpressCandidates(url, perPage: n)
    }

    static func wordpressCandidates(_ url: URL, perPage n: Int) -> [URL] {
        let full = url.absoluteString
        if full.contains("machina/v1/articles") { return [adding(url, ["par_page": String(n)])] }
        if full.contains("wp/v2/") { return [adding(url, ["_embed": "1", "per_page": String(n)])] }
        if full.contains("rest_route=") || full.hasSuffix("/feed") || full.hasSuffix("/feed/") { return [url] }
        let base = siteBase(url)
        return [
            URL(string: base + "/wp-json/machina/v1/articles?par_page=\(n)"),
            URL(string: base + "/wp-json/wp/v2/posts?_embed=1&per_page=\(n)")
        ].compactMap { $0 }
    }

    /// Adresses pour un écran Présentation relié à un article ou une page WordPress.
    static func pageCandidates(for e: Ecran) -> [URL] {
        if let f = e.flux, let u = URL(string: f) {
            var list = [u]
            if let page = e.adresse.flatMap(URL.init(string:)) { list += slugCandidates(page) }
            return list
        }
        guard let page = e.adresse.flatMap(URL.init(string:)) else { return [] }
        var c = URLComponents(string: siteBase(page) + "/wp-json/machina/v1/contenu")
        c?.queryItems = [URLQueryItem(name: "url", value: page.absoluteString)]
        return ([c?.url].compactMap { $0 }) + slugCandidates(page)
    }

    private static func slugCandidates(_ page: URL) -> [URL] {
        let slug = page.path.split(separator: "/").last.map(String.init) ?? ""
        guard !slug.isEmpty else { return [] }
        let base = siteBase(page)
        return [
            URL(string: base + "/wp-json/wp/v2/pages?slug=\(slug)&_embed=1"),
            URL(string: base + "/wp-json/wp/v2/posts?slug=\(slug)&_embed=1")
        ].compactMap { $0 }
    }

    /// Adresse du site WordPress (tout ce qui précède /wp-json).
    static func siteBase(_ url: URL) -> String {
        let s = url.absoluteString
        if let r = s.range(of: "/wp-json") { return String(s[..<r.lowerBound]) }
        var c = URLComponents(url: url, resolvingAgainstBaseURL: false)
        c?.query = nil
        c?.fragment = nil
        var out = c?.string ?? s
        while out.hasSuffix("/") { out.removeLast() }
        return out
    }

    /// Site WordPress d'un autre écran : sert de relais pour YouTube.
    static func wordpressOrigin(in config: AppConfig, except: Ecran?) -> String? {
        for e in config.ecrans where e.id != except?.id {
            guard e.type == "actus" || e.type == "story" else { continue }
            guard (e.fluxType ?? "wordpress").lowercased() == "wordpress",
                  let src = e.fluxSource, let u = URL(string: src), u.scheme == "https" else { continue }
            return siteBase(u)
        }
        return nil
    }

    private static func adding(_ url: URL, _ params: [String: String]) -> URL {
        guard var c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        var items = c.queryItems ?? []
        for (k, v) in params where !items.contains(where: { $0.name == k }) {
            items.append(URLQueryItem(name: k, value: v))
        }
        c.queryItems = items
        return c.url ?? url
    }

    // MARK: Chargement

    /// Essaie les adresses dans l'ordre et renvoie le premier flux lisible.
    static func load(_ urls: [URL]) async throws -> [Article] {
        guard !urls.isEmpty else { throw FeedError.noAddress }
        var lastError: Error = FeedError.unreachable
        for url in urls {
            do {
                var request = URLRequest(url: url, timeoutInterval: 15)
                request.setValue("application/json, application/rss+xml, text/xml", forHTTPHeaderField: "Accept")
                let (data, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                    lastError = FeedError.http(http.statusCode)
                    continue
                }
                return try parse(data)
            } catch let e as FeedError {
                lastError = e
            } catch {
                lastError = FeedError.unreachable
            }
        }
        throw lastError
    }

    /// Catalogue des catégories (extension Machina Flux), pour la mosaïque.
    static func categories(site: String) async -> [Categorie] {
        guard let url = URL(string: site + "/wp-json/machina/v1/flux"),
              let result = try? await URLSession.shared.data(from: url),
              let json = try? JSONSerialization.jsonObject(with: result.0) as? [String: Any],
              let cats = json["categories"] as? [[String: Any]] else { return [] }
        return cats
            .filter { ($0["nombre"] as? Int ?? 0) > 0 }
            .sorted { ($0["nombre"] as? Int ?? 0) > ($1["nombre"] as? Int ?? 0) }
            .map { Categorie(nom: plain($0["nom"] as? String ?? ""),
                             flux: ($0["machina"] as? String).flatMap(URL.init(string:)),
                             image: ($0["image"] as? String).flatMap(URL.init(string:))) }
    }

    // MARK: Lecture des formats

    static func parse(_ data: Data) throws -> [Article] {
        if let json = try? JSONSerialization.jsonObject(with: data) {
            if let dict = json as? [String: Any], let items = dict["articles"] as? [[String: Any]] {
                return items.map(machinaArticle)
            }
            if let items = json as? [[String: Any]] {
                return items.map(wordpressArticle)
            }
            throw FeedError.format
        }
        let rss = RSSParser(data: data).parse()
        if rss.isEmpty { throw FeedError.format }
        return rss
    }

    private static func machinaArticle(_ a: [String: Any]) -> Article {
        let image = a["image"] as? [String: Any]
        let cats = (a["categories"] as? [[String: Any]] ?? []).compactMap { $0["nom"] as? String }
        let yt = a["youtube"] as? [String: Any]
        return Article(
            id: "\(a["id"] ?? UUID().uuidString)",
            titre: plain(a["titre"] as? String ?? ""),
            extrait: plain(a["extrait"] as? String ?? ""),
            contenu: a["contenu"] as? String ?? "",
            lien: (a["lien"] as? String).flatMap(URL.init(string:)),
            auteur: a["auteur"] as? String ?? "",
            categorie: cats.joined(separator: ", "),
            date: parseDate(a["date"] as? String),
            image: ((image?["grande"] ?? image?["url"]) as? String).flatMap(URL.init(string:)),
            vignette: ((image?["vignette"] ?? image?["url"]) as? String).flatMap(URL.init(string:)),
            legende: image?["legende"] as? String ?? "",
            video: (a["video"] as? String).flatMap(URL.init(string:)),
            youtubeID: yt?["id"] as? String,
            youtubeVertical: (yt?["format"] as? String) == "vertical"
        )
    }

    private static func wordpressArticle(_ p: [String: Any]) -> Article {
        func rendered(_ key: String) -> String { (p[key] as? [String: Any])?["rendered"] as? String ?? "" }
        let embedded = p["_embedded"] as? [String: Any]
        let media = (embedded?["wp:featuredmedia"] as? [[String: Any]])?.first
        let sizes = (media?["media_details"] as? [String: Any])?["sizes"] as? [String: Any]
        func size(_ names: [String]) -> URL? {
            for n in names {
                if let s = (sizes?[n] as? [String: Any])?["source_url"] as? String { return URL(string: s) }
            }
            return (media?["source_url"] as? String).flatMap(URL.init(string:))
        }
        let terms = (embedded?["wp:term"] as? [[[String: Any]]])?.first ?? []
        let author = (embedded?["author"] as? [[String: Any]])?.first?["name"] as? String
        var dateString = p["date_gmt"] as? String ?? p["date"] as? String
        if let d = dateString, !d.hasSuffix("Z"), p["date_gmt"] != nil { dateString = d + "Z" }
        return Article(
            id: "\(p["id"] ?? UUID().uuidString)",
            titre: plain(rendered("title")),
            extrait: plain(rendered("excerpt")),
            contenu: rendered("content"),
            lien: (p["link"] as? String).flatMap(URL.init(string:)),
            auteur: author ?? "",
            categorie: terms.compactMap { $0["name"] as? String }.map(plain).joined(separator: ", "),
            date: parseDate(dateString),
            image: size(["large", "full"]),
            vignette: size(["medium", "thumbnail"]),
            legende: plain(((media?["caption"] as? [String: Any])?["rendered"] as? String) ?? ""),
            video: nil,
            youtubeID: nil,
            youtubeVertical: false
        )
    }

    // MARK: Outils

    static func parseDate(_ s: String?) -> Date? {
        guard let s, !s.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: s) { return d }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: s) { return d }
        let rfc = DateFormatter()
        rfc.locale = Locale(identifier: "en_US_POSIX")
        rfc.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return rfc.date(from: s)
    }

    /// Texte brut : retire les balises HTML et décode les entités courantes.
    static func plain(_ html: String) -> String {
        var s = html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let entities = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#039;": "’", "&#39;": "’",
                        "&nbsp;": " ", "&hellip;": "…", "&rsquo;": "’", "&lsquo;": "‘", "&laquo;": "«", "&raquo;": "»",
                        "&ndash;": "–", "&mdash;": "—"]
        for (k, v) in entities { s = s.replacingOccurrences(of: k, with: v) }
        // Entités numériques : &#8217; ou &#x2019;
        if let re = try? NSRegularExpression(pattern: "&#(x?)([0-9a-fA-F]+);") {
            let ns = s as NSString
            var out = ""
            var last = 0
            for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
                out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                let hex = ns.substring(with: m.range(at: 1)) == "x"
                let num = ns.substring(with: m.range(at: 2))
                if let code = UInt32(num, radix: hex ? 16 : 10), let scalar = Unicode.Scalar(code) {
                    out += String(Character(scalar))
                }
                last = m.range.location + m.range.length
            }
            out += ns.substring(from: last)
            s = out
        }
        return s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Lecture d'un flux RSS ou Atom.
final class RSSParser: NSObject, XMLParserDelegate {
    private let data: Data
    private var items: [Article] = []
    private var current: [String: String]?
    private var text = ""
    private var imageURL: String?
    private var linkHref: String?

    init(data: Data) { self.data = data }

    func parse() -> [Article] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return items
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        if name == "item" || name == "entry" {
            current = [:]
            imageURL = nil
            linkHref = nil
        }
        if current != nil {
            if (name == "enclosure" || name == "media:content" || name == "media:thumbnail"), imageURL == nil, let u = attributes["url"] {
                imageURL = u
            }
            if name == "link", let href = attributes["href"] { linkHref = href }
        }
        text = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    func parser(_ parser: XMLParser, foundCDATA block: Data) {
        text += String(data: block, encoding: .utf8) ?? ""
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard current != nil else { return }
        if name == "item" || name == "entry", let c = current {
            let html = c["content:encoded"] ?? c["description"] ?? c["summary"] ?? c["content"] ?? ""
            let link = c["link"].flatMap { $0.isEmpty ? nil : $0 } ?? linkHref
            items.append(Article(
                id: link ?? UUID().uuidString,
                titre: FeedClient.plain(c["title"] ?? ""),
                extrait: String(FeedClient.plain(html).prefix(220)),
                contenu: html,
                lien: link.flatMap(URL.init(string:)),
                auteur: FeedClient.plain(c["dc:creator"] ?? c["name"] ?? ""),
                categorie: FeedClient.plain(c["category"] ?? ""),
                date: FeedClient.parseDate(c["pubDate"] ?? c["published"] ?? c["updated"]),
                image: imageURL.flatMap(URL.init(string:)),
                vignette: imageURL.flatMap(URL.init(string:)),
                legende: "",
                video: nil,
                youtubeID: nil,
                youtubeVertical: false
            ))
            current = nil
            return
        }
        if current?[name] == nil {
            current?[name] = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
