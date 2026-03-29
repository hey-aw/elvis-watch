import Foundation

public protocol FilmWatchProgressStoring {
    func load(films: [Film]) -> FilmWatchProgress
    func save(_ progress: FilmWatchProgress)
}

public protocol KeyValueStore {
    func stringArray(forKey key: String) -> [String]?
    func set(_ value: Any?, forKey key: String)
    @discardableResult
    func synchronize() -> Bool
}

public struct FilmWatchProgressStore: FilmWatchProgressStoring {
    private static let watchedFilmIDsKey = "watchedFilmIDs"

    private let localStore: any KeyValueStore
    private let cloudStore: (any KeyValueStore)?

    public init(localStore: any KeyValueStore, cloudStore: (any KeyValueStore)? = nil) {
        self.localStore = localStore
        self.cloudStore = cloudStore
    }

    public static func make(
        localStore: any KeyValueStore = UserDefaultsKeyValueStore(),
        cloudStore: (any KeyValueStore)? = UbiquitousKeyValueStore()
    ) -> FilmWatchProgressStore {
        FilmWatchProgressStore(localStore: localStore, cloudStore: cloudStore)
    }

    public func load(films: [Film]) -> FilmWatchProgress {
        let knownFilmIDs = Set(films.map(\.id))

        if let cloudFilmIDs = cloudStore?.stringArray(forKey: Self.watchedFilmIDsKey) {
            let progress = FilmWatchProgress(
                watchedFilmIDs: Set(cloudFilmIDs).intersection(knownFilmIDs)
            )
            persist(progress, to: localStore, synchronize: false)
            return progress
        }

        let localProgress = FilmWatchProgress(
            watchedFilmIDs: Set(localStore.stringArray(forKey: Self.watchedFilmIDsKey) ?? [])
                .intersection(knownFilmIDs)
        )

        if !localProgress.watchedFilmIDs.isEmpty {
            save(localProgress)
        }

        return localProgress
    }

    public func save(_ progress: FilmWatchProgress) {
        persist(progress, to: localStore, synchronize: false)

        if let cloudStore {
            persist(progress, to: cloudStore, synchronize: true)
        }
    }

    private func persist(
        _ progress: FilmWatchProgress,
        to store: any KeyValueStore,
        synchronize: Bool
    ) {
        store.set(progress.watchedFilmIDs.sorted(), forKey: Self.watchedFilmIDsKey)
        if synchronize {
            _ = store.synchronize()
        }
    }
}

public struct UserDefaultsKeyValueStore: KeyValueStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func stringArray(forKey key: String) -> [String]? {
        defaults.stringArray(forKey: key)
    }

    public func set(_ value: Any?, forKey key: String) {
        defaults.set(value, forKey: key)
    }

    @discardableResult
    public func synchronize() -> Bool {
        defaults.synchronize()
    }
}

public struct UbiquitousKeyValueStore: KeyValueStore {
    private let store: NSUbiquitousKeyValueStore

    public init(store: NSUbiquitousKeyValueStore = .default) {
        self.store = store
    }

    public func stringArray(forKey key: String) -> [String]? {
        store.array(forKey: key) as? [String]
    }

    public func set(_ value: Any?, forKey key: String) {
        store.set(value, forKey: key)
    }

    @discardableResult
    public func synchronize() -> Bool {
        store.synchronize()
    }
}
