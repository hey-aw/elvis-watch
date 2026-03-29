import XCTest
@testable import ElvisCore

final class FilmWatchProgressStoreTests: XCTestCase {
    func testLoadPrefersCloudHistoryWhenAvailable() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        let localStore = InMemoryKeyValueStore()
        let cloudStore = InMemoryKeyValueStore()
        localStore.storage["watchedFilmIDs"] = [films[0].id]
        cloudStore.storage["watchedFilmIDs"] = [films[1].id, "unknown-film"]

        let progressStore = FilmWatchProgressStore(
            localStore: localStore,
            cloudStore: cloudStore
        )

        XCTAssertEqual(progressStore.load(films: films), FilmWatchProgress(watchedFilmIDs: [films[1].id]))
        XCTAssertEqual(localStore.storage["watchedFilmIDs"] as? [String], [films[1].id])
    }

    func testLoadMigratesLocalHistoryIntoCloudWhenCloudIsEmpty() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(3))
        let localStore = InMemoryKeyValueStore()
        let cloudStore = InMemoryKeyValueStore()
        localStore.storage["watchedFilmIDs"] = [films[0].id, films[2].id]

        let progressStore = FilmWatchProgressStore(
            localStore: localStore,
            cloudStore: cloudStore
        )

        XCTAssertEqual(
            progressStore.load(films: films),
            FilmWatchProgress(watchedFilmIDs: [films[0].id, films[2].id])
        )
        XCTAssertEqual(cloudStore.storage["watchedFilmIDs"] as? [String], [films[2].id, films[0].id].sorted())
        XCTAssertEqual(cloudStore.synchronizeCallCount, 1)
    }

    func testSaveWritesToBothLocalAndCloudStores() {
        let films = Array(ElvisCatalog.elvisFilms.prefix(2))
        let localStore = InMemoryKeyValueStore()
        let cloudStore = InMemoryKeyValueStore()
        let progressStore = FilmWatchProgressStore(
            localStore: localStore,
            cloudStore: cloudStore
        )
        let progress = FilmWatchProgress(watchedFilmIDs: [films[1].id, films[0].id])

        progressStore.save(progress)

        XCTAssertEqual(localStore.storage["watchedFilmIDs"] as? [String], [films[0].id, films[1].id])
        XCTAssertEqual(cloudStore.storage["watchedFilmIDs"] as? [String], [films[0].id, films[1].id])
        XCTAssertEqual(cloudStore.synchronizeCallCount, 1)
    }
}

private final class InMemoryKeyValueStore: KeyValueStore {
    var storage: [String: Any] = [:]
    var synchronizeCallCount = 0

    func stringArray(forKey key: String) -> [String]? {
        storage[key] as? [String]
    }

    func set(_ value: Any?, forKey key: String) {
        storage[key] = value
    }

    func synchronize() -> Bool {
        synchronizeCallCount += 1
        return true
    }
}
