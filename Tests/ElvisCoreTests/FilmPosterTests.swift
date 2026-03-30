import XCTest
@testable import ElvisCore

final class FilmPosterTests: XCTestCase {
    func testEmbeddedPosterPathBuildsPosterURLs() {
        let film = Film(
            title: "Blue Hawaii",
            year: 1961,
            letterboxdSlug: "blue-hawaii",
            tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )

        XCTAssertEqual(
            film.posterURL?.absoluteString,
            "https://image.tmdb.org/t/p/w500/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )
        XCTAssertEqual(
            film.thumbnailPosterURL?.absoluteString,
            "https://image.tmdb.org/t/p/w185/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )
    }

    func testPlaceholderUsesEmbeddedPosterArtwork() {
        let film = Film(
            title: "Blue Hawaii",
            year: 1961,
            letterboxdSlug: "blue-hawaii",
            tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg"
        )

        let availability = FilmAvailability.placeholder(for: film)

        XCTAssertEqual(availability.posterURL, film.posterURL)
        XCTAssertEqual(availability.thumbnailPosterURL, film.thumbnailPosterURL)
        XCTAssertNil(availability.logline)
    }

    func testPreferredArtworkUsesFullPosterBeforeThumbnail() {
        let film = Film(
            title: "King Creole",
            year: 1958,
            letterboxdSlug: "king-creole",
            tmdbPosterPath: "/k5WBAgKrI8OytCSxMd4oau5KXzn.jpg"
        )

        let availability = FilmAvailability.placeholder(for: film)

        XCTAssertEqual(availability.preferredArtworkURL, film.posterURL)
    }
}
