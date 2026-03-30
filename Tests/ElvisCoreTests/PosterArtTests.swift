import XCTest
@testable import ElvisCore

final class PosterArtTests: XCTestCase {
    func testPreferredURLFallsBackToAvailabilityArtworkWhenFilmHasNoEmbeddedPoster() {
        let film = Film(
            title: "Test Film",
            year: 1965,
            letterboxdSlug: "test-film"
        )
        let posterURL = URL(string: "https://image.tmdb.org/t/p/w500/test-film.jpg")
        let thumbnailURL = URL(string: "https://image.tmdb.org/t/p/w185/test-film.jpg")
        let availability = FilmAvailability(
            film: film,
            posterURL: posterURL,
            thumbnailPosterURL: thumbnailURL,
            logline: nil,
            providers: [],
            playbackDestination: .appleTVSearch(for: film)
        )

        XCTAssertEqual(PosterArt.preferredURL(for: film, availability: availability), posterURL)
    }

    func testPrefetchCandidatesReturnsFirstUniquePreferredArtworkURLs() {
        let blueHawaii = Film(
            title: "Blue Hawaii",
            year: 1961,
            letterboxdSlug: "blue-hawaii",
            tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )
        let kingCreole = Film(
            title: "King Creole",
            year: 1958,
            letterboxdSlug: "king-creole",
            tmdbPosterPath: "/k5WBAgKrI8OytCSxMd4oau5KXzn.jpg"
        )
        let duplicateBlueHawaii = Film(
            title: "Blue Hawaii Again",
            year: 1961,
            letterboxdSlug: "blue-hawaii-again",
            tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )

        let urls = PosterArt.prefetchCandidates(
            for: [blueHawaii, kingCreole, duplicateBlueHawaii],
            limit: 3
        )

        XCTAssertEqual(urls, [blueHawaii.posterURL, kingCreole.posterURL].compactMap { $0 })
    }
}
