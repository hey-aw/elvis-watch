import XCTest
@testable import ElvisCore

final class FilmWatchProgressTests: XCTestCase {
    func testNextFilmSkipsWatchedEntriesInCatalogOrder() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        var progress = FilmWatchProgress()

        progress.markWatched(films[0])

        XCTAssertEqual(progress.nextFilm(in: films), films[1])
        XCTAssertEqual(progress.watchedCount(in: films), 1)
    }

    func testMarkUnwatchedPutsFilmBackAtFrontOfQueue() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        var progress = FilmWatchProgress(watchedFilmIDs: Set(films.map(\.id)))

        progress.markUnwatched(films[1])

        XCTAssertEqual(progress.nextFilm(in: films), films[1])
        XCTAssertFalse(progress.isWatched(films[1]))
    }

    func testNextFilmIsNilWhenEverythingIsWatched() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        let progress = FilmWatchProgress(watchedFilmIDs: Set(films.map(\.id)))

        XCTAssertNil(progress.nextFilm(in: films))
        XCTAssertEqual(progress.watchedCount(in: films), films.count)
    }

    func testPrioritizedFilmsKeepUnwatchedQueueBeforeWatchedTitles() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(4))
        let progress = FilmWatchProgress(watchedFilmIDs: [films[0].id, films[2].id])

        XCTAssertEqual(
            progress.prioritizedFilms(in: films),
            [films[1], films[3], films[0], films[2]]
        )
    }

    func testQueueSummaryReportsSingleRemainingFilm() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        let progress = FilmWatchProgress(watchedFilmIDs: [films[0].id, films[1].id])

        XCTAssertEqual(progress.queueSummary(in: films), "1 film left in the queue.")
    }

    func testQueueSummaryReportsCompletedCatalog() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(2))
        let progress = FilmWatchProgress(watchedFilmIDs: Set(films.map(\.id)))

        XCTAssertEqual(progress.queueSummary(in: films), "You've watched the whole Elvis run.")
    }
}
