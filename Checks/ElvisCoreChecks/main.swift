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
    films.first?.title == "Love Me Tender"
        && films.first?.year == 1956
        && films.first?.letterboxdSlug == "love-me-tender"
        && (films.first?.tmdbMovieID ?? 0) > 0
        && ((films.first?.logline?.isEmpty) == false),
    "Catalog starts with Love Me Tender (1956)"
)
check(
    films.last?.title == "The Trouble with Girls"
        && films.last?.year == 1969
        && films.last?.letterboxdSlug == "the-trouble-with-girls"
        && (films.last?.tmdbMovieID ?? 0) > 0
        && ((films.last?.logline?.isEmpty) == false),
    "Catalog ends with The Trouble with Girls (1969)"
)
check(
    films.allSatisfy { film in
        film.tmdbMovieID > 0
            && !film.tmdbReleaseDate.isEmpty
            && (film.tmdbRuntimeMinutes ?? 0) > 0
            && !film.tmdbGenres.isEmpty
            && ((film.logline?.isEmpty) == false)
    },
    "Catalog embeds TMDb dataset fields for every film"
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
check(
    progress.prioritizedFilms(in: Array(films.prefix(4))).map(\.title)
        == [films[2], films[3], films[0], films[1]].map(\.title),
    "Watch progress prioritizes unwatched films ahead of watched titles"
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
check(
    FilmAvailability.placeholder(for: films[0]).thumbnailPosterURL != nil,
    "Placeholder availability includes embedded poster art when present in the catalog"
)
check(
    FilmAvailability.placeholder(for: films[0]).logline == films[0].logline,
    "Placeholder availability carries the embedded catalog logline"
)

let match = TMDbMovieMatch(
    id: 7,
    title: "Blue Hawaii",
    releaseDate: "1961-11-22",
    posterPath: "/blue-hawaii.jpg"
)
check(
    match.thumbnailPosterURL?.absoluteString == "https://image.tmdb.org/t/p/w185/blue-hawaii.jpg",
    "TMDb movie matches expose thumbnail poster art URLs"
)

struct MockHTTPSession: HTTPDataLoading {
    let responses: [String: Data]

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        guard let url = request.url else {
            throw URLError(.badURL)
        }

        let key = [url.path, url.query].compactMap { $0 }.joined(separator: "?")
        guard let data = responses[key] else {
            throw URLError(.fileDoesNotExist)
        }

        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
        return (data, response)
    }
}

let fallbackFilm = ElvisCatalog.elvisFilms[22]
let fallbackClient = TMDbClient(
    token: "test-token",
    session: MockHTTPSession(
        responses: [
            "/3/search/movie?query=Clambake&year=1967&include_adult=false": Data(
                """
                {
                  "results": [
                    {
                      "id": 42,
                      "title": "Clambake",
                      "release_date": "1967-12-20",
                      "poster_path": null
                    }
                  ]
                }
                """.utf8
            ),
            "/3/movie/42/watch/providers": Data(providersJSON.utf8),
        ]
    )
)

let fallbackAvailability = try await fallbackClient.availability(for: fallbackFilm, region: "US")
check(
    fallbackAvailability.posterURL == fallbackFilm.posterURL,
    "TMDb availability falls back to the catalog poster when TMDb search returns no poster"
)
check(
    fallbackAvailability.thumbnailPosterURL == fallbackFilm.thumbnailPosterURL,
    "TMDb availability keeps the catalog thumbnail when TMDb search returns no poster"
)

print("All ElvisCore checks passed.")
