import Foundation

public struct StreamingProvider: Codable, Equatable, Hashable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let logoPath: String?

    public init(id: Int, name: String, logoPath: String?) {
        self.id = id
        self.name = name
        self.logoPath = logoPath
    }

    public var logoURL: URL? {
        guard let logoPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w185\(logoPath)")
    }
}

public enum ProviderRanking {
    private static let priority: [String] = [
        "Max",
        "Hulu",
        "Disney Plus",
        "Prime Video",
        "Criterion Channel",
        "Netflix",
        "Paramount Plus",
        "Apple TV Plus",
        "Peacock Premium",
        "Tubi TV",
    ]

    public static func rank(_ providers: [StreamingProvider]) -> [StreamingProvider] {
        providers.sorted { lhs, rhs in
            let lhsIndex = priority.firstIndex(of: lhs.name) ?? Int.max
            let rhsIndex = priority.firstIndex(of: rhs.name) ?? Int.max
            if lhsIndex != rhsIndex {
                return lhsIndex < rhsIndex
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}

public struct PlaybackDestination: Equatable, Sendable {
    public let label: String
    public let url: URL

    public init(label: String, url: URL) {
        self.label = label
        self.url = url
    }

    public static func appleTVSearch(for film: Film) -> PlaybackDestination {
        var components = URLComponents(string: "https://tv.apple.com/search")!
        components.queryItems = [
            URLQueryItem(name: "term", value: "\(film.title) \(film.year)")
        ]

        return PlaybackDestination(label: "Open in Apple TV", url: components.url!)
    }
}

public struct FilmAvailability: Equatable, Sendable {
    public let film: Film
    public let posterURL: URL?
    public let thumbnailPosterURL: URL?
    public let logline: String?
    public let providers: [StreamingProvider]
    public let playbackDestination: PlaybackDestination

    public var preferredArtworkURL: URL? {
        posterURL ?? thumbnailPosterURL
    }

    public init(
        film: Film,
        posterURL: URL?,
        thumbnailPosterURL: URL?,
        logline: String? = nil,
        providers: [StreamingProvider],
        playbackDestination: PlaybackDestination
    ) {
        self.film = film
        self.posterURL = posterURL
        self.thumbnailPosterURL = thumbnailPosterURL
        self.logline = logline
        self.providers = providers
        self.playbackDestination = playbackDestination
    }

    public static func placeholder(for film: Film) -> FilmAvailability {
        FilmAvailability(
            film: film,
            posterURL: film.posterURL,
            thumbnailPosterURL: film.thumbnailPosterURL,
            logline: film.logline,
            providers: [],
            playbackDestination: .appleTVSearch(for: film)
        )
    }
}
