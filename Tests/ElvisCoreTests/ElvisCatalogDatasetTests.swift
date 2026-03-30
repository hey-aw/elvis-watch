import XCTest
@testable import ElvisCore

final class ElvisCatalogDatasetTests: XCTestCase {
    func testCatalogEmbedsTMDbDatasetFieldsForEveryFilm() {
        let films = ElvisCatalog.elvisFilms

        XCTAssertEqual(films.count, 31)
        XCTAssertTrue(films.allSatisfy { $0.tmdbMovieID > 0 })
        XCTAssertTrue(films.allSatisfy { !$0.tmdbReleaseDate.isEmpty })
        XCTAssertTrue(films.allSatisfy { $0.tmdbRuntimeMinutes ?? 0 > 0 })
        XCTAssertTrue(films.allSatisfy { !$0.tmdbGenres.isEmpty })
        XCTAssertTrue(films.allSatisfy { ($0.logline ?? "").isEmpty == false })
    }

    func testPlaceholderAvailabilityUsesEmbeddedLogline() {
        let film = Film(
            title: "Blue Hawaii",
            year: 1961,
            letterboxdSlug: "blue-hawaii",
            tmdbMovieID: 18228,
            tmdbPosterPath: "/kujIwcrOsgcyRLbs5xfwU1ADwHk.jpg",
            logline: "Chad Gates has just been discharged from the Army and is happy to be back in Hawaii."
        )

        let availability = FilmAvailability.placeholder(for: film)

        XCTAssertEqual(
            availability.logline,
            "Chad Gates has just been discharged from the Army and is happy to be back in Hawaii."
        )
    }
}
