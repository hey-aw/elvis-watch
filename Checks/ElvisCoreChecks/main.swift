import Foundation
import ElvisCore

@discardableResult
func check(_ condition: @autoclosure () -> Bool, _ message: String) -> Bool {
    if condition() {
        print("PASS: \(message)")
        return true
    }

    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let films = ElvisCatalog.elvisFilms
check(films.count == 31, "Elvis catalog contains 31 films")
check(
    films.first == Film(title: "Love Me Tender", year: 1956, letterboxdSlug: "love-me-tender"),
    "Catalog starts with Love Me Tender (1956)"
)
check(
    films.last == Film(title: "The Trouble with Girls", year: 1969, letterboxdSlug: "the-trouble-with-girls"),
    "Catalog ends with The Trouble with Girls (1969)"
)

let appleTVURL = PlaybackDestination.appleTVSearch(
    for: Film(title: "G.I. Blues", year: 1960, letterboxdSlug: "gi-blues")
).url.absoluteString
check(
    appleTVURL == "https://tv.apple.com/search?term=G.I.%20Blues%201960",
    "Apple TV search URL is encoded correctly"
)

let rankedProviders = ProviderRanking.rank([
    StreamingProvider(id: 8, name: "Netflix", logoPath: nil),
    StreamingProvider(id: 15, name: "Hulu", logoPath: nil),
    StreamingProvider(id: 1899, name: "Max", logoPath: nil),
])
check(
    rankedProviders.map(\.name) == ["Max", "Hulu", "Netflix"],
    "Provider ranking prefers living-room subscription apps"
)

var progress = FilmWatchProgress()
progress.markWatched(films[0])
progress.markWatched(films[1])
check(progress.watchedCount(in: films) == 2, "Watch progress counts watched films")
check(
    progress.nextFilm(in: films) == films[2],
    "Watch progress queues the next unwatched film in catalog order"
)

let providersJSON = """
{
  "results": {
    "US": {
      "link": "https://www.themoviedb.org/movie/1",
      "flatrate": [
        { "provider_id": 8, "provider_name": "Netflix", "logo_path": "/netflix.png" },
        { "provider_id": 337, "provider_name": "Disney Plus", "logo_path": "/disney.png" }
      ]
    }
  }
}
"""

let decoded = try JSONDecoder().decode(TMDbWatchProvidersResponse.self, from: Data(providersJSON.utf8))
check(decoded.results["US"]?.flatrate?.count == 2, "TMDb provider response decodes")

print("All ElvisCore checks passed.")
