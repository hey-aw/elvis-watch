import XCTest
@testable import ElvisCore

final class TMDbPosterArtTests: XCTestCase {
    func testMovieMatchBuildsDetailAndThumbnailPosterURLs() {
        let match = TMDbMovieMatch(
            id: 42,
            title: "Blue Hawaii",
            releaseDate: "1961-11-22",
            posterPath: "/blue-hawaii.jpg",
            overview: "A singing ex-GI takes a tourism job in Hawaii and falls into romance."
        )

        XCTAssertEqual(
            match.posterURL?.absoluteString,
            "https://image.tmdb.org/t/p/w500/blue-hawaii.jpg"
        )
        XCTAssertEqual(
            match.thumbnailPosterURL?.absoluteString,
            "https://image.tmdb.org/t/p/w185/blue-hawaii.jpg"
        )
        XCTAssertEqual(
            match.overview,
            "A singing ex-GI takes a tourism job in Hawaii and falls into romance."
        )
    }
}
