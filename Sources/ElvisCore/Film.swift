import Foundation

public struct Film: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let title: String
    public let year: Int
    public let letterboxdSlug: String
    public let tmdbPosterPath: String?

    public var id: String { letterboxdSlug }

    public var posterURL: URL? {
        TMDbImageURL.make(path: tmdbPosterPath, width: 500)
    }

    public var thumbnailPosterURL: URL? {
        TMDbImageURL.make(path: tmdbPosterPath, width: 185)
    }

    public init(title: String, year: Int, letterboxdSlug: String, tmdbPosterPath: String? = nil) {
        self.title = title
        self.year = year
        self.letterboxdSlug = letterboxdSlug
        self.tmdbPosterPath = tmdbPosterPath
    }
}

enum TMDbImageURL {
    static func make(path: String?, width: Int) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
        return URL(string: "https://image.tmdb.org/t/p/w\(width)\(normalizedPath)")
    }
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

    public func prioritizedFilms(in films: [Film]) -> [Film] {
        let unwatched = films.filter { !isWatched($0) }
        let watched = films.filter { isWatched($0) }
        return unwatched + watched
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

public enum ElvisCatalog {
    public static let elvisFilms: [Film] = [
        Film(title: "Love Me Tender", year: 1956, letterboxdSlug: "love-me-tender", tmdbPosterPath: "/4PdRIIrBN4q8H7f8yGbd0ScpTjh.jpg"),
        Film(title: "Loving You", year: 1957, letterboxdSlug: "loving-you", tmdbPosterPath: "/o4gUNoyTy3uh2qaHMK0InqvuF8o.jpg"),
        Film(title: "Jailhouse Rock", year: 1957, letterboxdSlug: "jailhouse-rock", tmdbPosterPath: "/iSlddodPAnPuRPr7Cc8AYvaNHSR.jpg"),
        Film(title: "King Creole", year: 1958, letterboxdSlug: "king-creole", tmdbPosterPath: "/k5WBAgKrI8OytCSxMd4oau5KXzn.jpg"),
        Film(title: "G.I. Blues", year: 1960, letterboxdSlug: "gi-blues", tmdbPosterPath: "/8vsi3ezokYXLxccEWJ2sbXj80sF.jpg"),
        Film(title: "Flaming Star", year: 1960, letterboxdSlug: "flaming-star", tmdbPosterPath: "/5OoB7NErxql4RfEimGIcSHCE3Ve.jpg"),
        Film(title: "Wild in the Country", year: 1961, letterboxdSlug: "wild-in-the-country", tmdbPosterPath: "/zZTKTY0lWrm07kdxPE6RjpG4EBp.jpg"),
        Film(title: "Blue Hawaii", year: 1961, letterboxdSlug: "blue-hawaii", tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"),
        Film(title: "Follow That Dream", year: 1962, letterboxdSlug: "follow-that-dream", tmdbPosterPath: "/fpTkjmDyjN8rsWwmoZsba8xZzMl.jpg"),
        Film(title: "Girls! Girls! Girls!", year: 1962, letterboxdSlug: "girls-girls-girls", tmdbPosterPath: "/41NoayYsUD4LPv586apJxl0iNzf.jpg"),
        Film(title: "Kid Galahad", year: 1962, letterboxdSlug: "kid-galahad-1962", tmdbPosterPath: "/9iyvjDZgbbMTgoAbsVk7B4GvTjR.jpg"),
        Film(title: "Fun in Acapulco", year: 1963, letterboxdSlug: "fun-in-acapulco", tmdbPosterPath: "/fCHQQ6EmhQshb80VPKzmOzLHke3.jpg"),
        Film(title: "It Happened at the World's Fair", year: 1963, letterboxdSlug: "it-happened-at-the-worlds-fair", tmdbPosterPath: "/2ZyMccwiHjf79pmd1Tw65XTyGVL.jpg"),
        Film(title: "Kissin' Cousins", year: 1964, letterboxdSlug: "kissin-cousins", tmdbPosterPath: "/lRn1a2J5FH7O3H5cycXWF7V5L53.jpg"),
        Film(title: "Viva Las Vegas", year: 1964, letterboxdSlug: "viva-las-vegas", tmdbPosterPath: "/7YEjLotGpVYVcGGKpqfHX8aDfNJ.jpg"),
        Film(title: "Roustabout", year: 1964, letterboxdSlug: "roustabout", tmdbPosterPath: "/nzB1aQauY8GTu1SCQV3EcGOqjXF.jpg"),
        Film(title: "Girl Happy", year: 1965, letterboxdSlug: "girl-happy", tmdbPosterPath: "/J8QebKJaB52o34sTXEfZ0bVYev.jpg"),
        Film(title: "Tickle Me", year: 1965, letterboxdSlug: "tickle-me", tmdbPosterPath: "/zj4wfziY4bUjGNvu8s08juSXtmD.jpg"),
        Film(title: "Harum Scarum", year: 1965, letterboxdSlug: "harum-scarum", tmdbPosterPath: "/9534MhbWoH3h4JttddrCqKhvIdL.jpg"),
        Film(title: "Frankie and Johnny", year: 1966, letterboxdSlug: "frankie-and-johnny", tmdbPosterPath: "/p0FXqTJ8fNASnJRxW8PYE5lfM6L.jpg"),
        Film(title: "Paradise, Hawaiian Style", year: 1966, letterboxdSlug: "paradise-hawaiian-style", tmdbPosterPath: "/6PLfdCgjqD3Gm9UeeaF3e8iTo3M.jpg"),
        Film(title: "Spinout", year: 1966, letterboxdSlug: "spinout", tmdbPosterPath: "/pgqKE56C74L0RdKcb0aq3EEGkpw.jpg"),
        Film(title: "Clambake", year: 1967, letterboxdSlug: "clambake", tmdbPosterPath: "/2d7E9eattf7dkFR16OVJmHBmBsr.jpg"),
        Film(title: "Easy Come, Easy Go", year: 1967, letterboxdSlug: "easy-come-easy-go-1967", tmdbPosterPath: "/fGh4D7pwfPPtQCgUxHrsEXl0Mqf.jpg"),
        Film(title: "Double Trouble", year: 1967, letterboxdSlug: "double-trouble-1967", tmdbPosterPath: "/16arir1nxX0CgoS9KpNwNGob4Y6.jpg"),
        Film(title: "Speedway", year: 1968, letterboxdSlug: "speedway", tmdbPosterPath: "/eWjGauqY2NIdZOCi7KW9ZNpHBxV.jpg"),
        Film(title: "Stay Away, Joe", year: 1968, letterboxdSlug: "stay-away-joe", tmdbPosterPath: "/zslRaj04IkzfrtPomJURHuClOqL.jpg"),
        Film(title: "Live a Little, Love a Little", year: 1968, letterboxdSlug: "live-a-little-love-a-little", tmdbPosterPath: "/2qiDzE7RcfNFBUHZKM5lV3cusfH.jpg"),
        Film(title: "Change of Habit", year: 1969, letterboxdSlug: "change-of-habit", tmdbPosterPath: "/bZx6oDV3LnhaDImYJj2tkgEtqI0.jpg"),
        Film(title: "Charro!", year: 1969, letterboxdSlug: "charro", tmdbPosterPath: "/xNokTbYDZf1FslFqFmPUjjytTjR.jpg"),
        Film(title: "The Trouble with Girls", year: 1969, letterboxdSlug: "the-trouble-with-girls", tmdbPosterPath: "/hMGjplBCvmnpFTielOBvbNx82ym.jpg"),
    ]
}
