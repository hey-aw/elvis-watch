import Foundation

public struct Film: Identifiable, Codable, Equatable, Hashable, Sendable {
    public let title: String
    public let year: Int
    public let letterboxdSlug: String

    public var id: String { letterboxdSlug }

    public init(title: String, year: Int, letterboxdSlug: String) {
        self.title = title
        self.year = year
        self.letterboxdSlug = letterboxdSlug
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

    public mutating func markWatched(_ film: Film) {
        watchedFilmIDs.insert(film.id)
    }

    public mutating func markUnwatched(_ film: Film) {
        watchedFilmIDs.remove(film.id)
    }
}

public enum ElvisCatalog {
    public static let elvisFilms: [Film] = [
        Film(title: "Love Me Tender", year: 1956, letterboxdSlug: "love-me-tender"),
        Film(title: "Loving You", year: 1957, letterboxdSlug: "loving-you"),
        Film(title: "Jailhouse Rock", year: 1957, letterboxdSlug: "jailhouse-rock"),
        Film(title: "King Creole", year: 1958, letterboxdSlug: "king-creole"),
        Film(title: "G.I. Blues", year: 1960, letterboxdSlug: "gi-blues"),
        Film(title: "Flaming Star", year: 1960, letterboxdSlug: "flaming-star"),
        Film(title: "Wild in the Country", year: 1961, letterboxdSlug: "wild-in-the-country"),
        Film(title: "Blue Hawaii", year: 1961, letterboxdSlug: "blue-hawaii"),
        Film(title: "Follow That Dream", year: 1962, letterboxdSlug: "follow-that-dream"),
        Film(title: "Girls! Girls! Girls!", year: 1962, letterboxdSlug: "girls-girls-girls"),
        Film(title: "Kid Galahad", year: 1962, letterboxdSlug: "kid-galahad-1962"),
        Film(title: "Fun in Acapulco", year: 1963, letterboxdSlug: "fun-in-acapulco"),
        Film(title: "It Happened at the World's Fair", year: 1963, letterboxdSlug: "it-happened-at-the-worlds-fair"),
        Film(title: "Kissin' Cousins", year: 1964, letterboxdSlug: "kissin-cousins"),
        Film(title: "Viva Las Vegas", year: 1964, letterboxdSlug: "viva-las-vegas"),
        Film(title: "Roustabout", year: 1964, letterboxdSlug: "roustabout"),
        Film(title: "Girl Happy", year: 1965, letterboxdSlug: "girl-happy"),
        Film(title: "Tickle Me", year: 1965, letterboxdSlug: "tickle-me"),
        Film(title: "Harum Scarum", year: 1965, letterboxdSlug: "harum-scarum"),
        Film(title: "Frankie and Johnny", year: 1966, letterboxdSlug: "frankie-and-johnny"),
        Film(title: "Paradise, Hawaiian Style", year: 1966, letterboxdSlug: "paradise-hawaiian-style"),
        Film(title: "Spinout", year: 1966, letterboxdSlug: "spinout"),
        Film(title: "Clambake", year: 1967, letterboxdSlug: "clambake"),
        Film(title: "Easy Come, Easy Go", year: 1967, letterboxdSlug: "easy-come-easy-go-1967"),
        Film(title: "Double Trouble", year: 1967, letterboxdSlug: "double-trouble-1967"),
        Film(title: "Speedway", year: 1968, letterboxdSlug: "speedway"),
        Film(title: "Stay Away, Joe", year: 1968, letterboxdSlug: "stay-away-joe"),
        Film(title: "Live a Little, Love a Little", year: 1968, letterboxdSlug: "live-a-little-love-a-little"),
        Film(title: "Change of Habit", year: 1969, letterboxdSlug: "change-of-habit"),
        Film(title: "Charro!", year: 1969, letterboxdSlug: "charro"),
        Film(title: "The Trouble with Girls", year: 1969, letterboxdSlug: "the-trouble-with-girls"),
    ]
}
