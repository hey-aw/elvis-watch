import Foundation

public struct Film: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let title: String
    public let year: Int
    public let letterboxdSlug: String
    public let tmdbMovieID: Int
    public let tmdbPosterPath: String?
    public let tmdbBackdropPath: String?
    public let tmdbReleaseDate: String
    public let tmdbRuntimeMinutes: Int?
    public let tmdbGenres: [String]
    public let tmdbTagline: String?
    public let logline: String?

    public var id: String { letterboxdSlug }

    public var posterURL: URL? {
        TMDbImageURL.make(path: tmdbPosterPath, width: 500)
    }

    public var thumbnailPosterURL: URL? {
        TMDbImageURL.make(path: tmdbPosterPath, width: 185)
    }

    public init(
        title: String,
        year: Int,
        letterboxdSlug: String,
        tmdbMovieID: Int = 0,
        tmdbPosterPath: String? = nil,
        tmdbBackdropPath: String? = nil,
        tmdbReleaseDate: String = "",
        tmdbRuntimeMinutes: Int? = nil,
        tmdbGenres: [String] = [],
        tmdbTagline: String? = nil,
        logline: String? = nil
    ) {
        self.title = title
        self.year = year
        self.letterboxdSlug = letterboxdSlug
        self.tmdbMovieID = tmdbMovieID
        self.tmdbPosterPath = tmdbPosterPath
        self.tmdbBackdropPath = tmdbBackdropPath
        self.tmdbReleaseDate = tmdbReleaseDate
        self.tmdbRuntimeMinutes = tmdbRuntimeMinutes
        self.tmdbGenres = tmdbGenres
        self.tmdbTagline = tmdbTagline
        self.logline = logline
    }
}

enum TMDbImageURL {
    static func make(path: String?, width: Int) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
        return URL(string: "https://image.tmdb.org/t/p/w\(width)\(normalizedPath)")
    }
}

public enum FilmBrowseFilter: String, CaseIterable, Codable, Hashable, Sendable {
    case allFilms
    case unwatched
    case watched
}

public struct FilmWatchProgress: Codable, Equatable, Sendable {
    public var watchedFilmIDs: Set<Film.ID>

    public init(watchedFilmIDs: Set<Film.ID> = []) {
        self.watchedFilmIDs = watchedFilmIDs
    }

    public func isWatched(_ film: Film) -> Bool {
        watchedFilmIDs.contains(film.id)
    }

    public func watchedCount(in films: [Film]) -> Int {
        films.reduce(into: 0) { count, film in
            if isWatched(film) {
                count += 1
            }
        }
    }

    public func nextFilm(in films: [Film]) -> Film? {
        films.first { !isWatched($0) }
    }

    public func prioritizedFilms(in films: [Film], filter: FilmBrowseFilter = .allFilms) -> [Film] {
        switch filter {
        case .allFilms:
            unwatchedFilms(in: films) + watchedFilms(in: films)
        case .unwatched:
            unwatchedFilms(in: films)
        case .watched:
            watchedFilms(in: films)
        }
    }

    public func unwatchedFilms(in films: [Film]) -> [Film] {
        films.filter { !isWatched($0) }
    }

    public func watchedFilms(in films: [Film]) -> [Film] {
        films.filter { isWatched($0) }
    }

    public func queueSummary(in films: [Film]) -> String {
        let remainingCount = films.count - watchedCount(in: films)
        if remainingCount == 0 {
            return "You've watched the whole Elvis run."
        }

        let noun = remainingCount == 1 ? "film" : "films"
        return "\(remainingCount) \(noun) left in the queue."
    }

    public mutating func markWatched(_ film: Film) {
        watchedFilmIDs.insert(film.id)
    }

    public mutating func markUnwatched(_ film: Film) {
        watchedFilmIDs.remove(film.id)
    }
}
