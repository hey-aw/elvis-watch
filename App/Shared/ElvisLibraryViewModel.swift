import Foundation
import Combine

@MainActor
final class ElvisLibraryViewModel: ObservableObject {
    let films: [Film]
    @Published var query = ""
    @Published var browseFilter: FilmBrowseFilter = .allFilms
    @Published var availabilityByFilmID: [Film.ID: FilmAvailability] = [:]
    @Published var loadingFilmIDs: Set<Film.ID> = []
    @Published var loadedFilmIDs: Set<Film.ID> = []
    @Published var errorMessageByFilmID: [Film.ID: String] = [:]
    @Published var watchProgress: FilmWatchProgress

    private let client: TMDbClient?
    private let region: String
    private let progressStore: any FilmWatchProgressStore

    init(
        films: [Film] = ElvisCatalog.elvisFilms,
        client: TMDbClient? = ElvisLibraryViewModel.makeClient(),
        region: String = ElvisLibraryViewModel.makeRegion(),
        progressStore: any FilmWatchProgressStore = UserDefaultsFilmWatchProgressStore()
    ) {
        self.films = films
        self.client = client
        self.region = region
        self.progressStore = progressStore
        self.watchProgress = progressStore.load(films: films)
        self.availabilityByFilmID = Dictionary(
            uniqueKeysWithValues: films.map { ($0.id, .placeholder(for: $0)) }
        )
    }

    var filteredFilms: [Film] {
        guard !query.isEmpty else { return films }
        return films.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || String($0.year).contains(query)
        }
    }

    var homeFilms: [Film] {
        watchProgress.prioritizedFilms(in: filteredFilms, filter: browseFilter)
    }

    var unwatchedFilms: [Film] {
        watchProgress.unwatchedFilms(in: filteredFilms)
    }

    var watchedFilms: [Film] {
        watchProgress.watchedFilms(in: filteredFilms)
    }

    var watchedCount: Int {
        watchProgress.watchedCount(in: films)
    }

    var remainingCount: Int {
        films.count - watchedCount
    }

    var nextUpFilm: Film? {
        watchProgress.nextFilm(in: films)
    }

    func isWatched(_ film: Film) -> Bool {
        watchProgress.isWatched(film)
    }

    func errorMessage(for film: Film) -> String? {
        errorMessageByFilmID[film.id]
    }

    func filmCount(for filter: FilmBrowseFilter) -> Int {
        switch filter {
        case .allFilms:
            filteredFilms.count
        case .unwatched:
            unwatchedFilms.count
        case .watched:
            watchedFilms.count
        }
    }

    func posterURL(for film: Film) -> URL? {
        let availability = availabilityByFilmID[film.id] ?? .placeholder(for: film)
        return PosterArt.preferredURL(for: film, availability: availability)
    }

    func toggleWatched(for film: Film) {
        var updatedProgress = watchProgress
        if updatedProgress.isWatched(film) {
            updatedProgress.markUnwatched(film)
        } else {
            updatedProgress.markWatched(film)
        }
        watchProgress = updatedProgress
        progressStore.save(updatedProgress)
    }

    func preloadHomeFilms(limit: Int = 6) async {
        let filmsToPreload = Array(homeFilms.prefix(limit))
        await PosterImageRepository.shared.prefetch(
            PosterArt.prefetchCandidates(
                for: filmsToPreload,
                availabilityByFilmID: availabilityByFilmID,
                limit: limit
            )
        )

        for film in filmsToPreload {
            await loadIfNeeded(for: film)
        }

        await PosterImageRepository.shared.prefetch(
            PosterArt.prefetchCandidates(
                for: filmsToPreload,
                availabilityByFilmID: availabilityByFilmID,
                limit: limit
            )
        )
    }

    func loadIfNeeded(for film: Film) async {
        guard !loadedFilmIDs.contains(film.id) else { return }
        await refreshAvailability(for: film)
    }

    func refreshAvailability(for film: Film) async {
        guard !loadingFilmIDs.contains(film.id) else { return }
        loadingFilmIDs.insert(film.id)
        defer { loadingFilmIDs.remove(film.id) }

        guard let client else {
            availabilityByFilmID[film.id] = .placeholder(for: film)
            loadedFilmIDs.insert(film.id)
            return
        }

        do {
            availabilityByFilmID[film.id] = try await client.availability(for: film, region: region)
            errorMessageByFilmID[film.id] = nil
        } catch {
            availabilityByFilmID[film.id] = .placeholder(for: film)
            errorMessageByFilmID[film.id] = "TMDb lookup failed. The app can still hand off to Apple TV search."
        }
        loadedFilmIDs.insert(film.id)
    }

    private static func makeClient() -> TMDbClient? {
        let token = Bundle.main.object(forInfoDictionaryKey: "TMDBReadAccessToken") as? String
        guard let token, !token.isEmpty else { return nil }
        return TMDbClient(token: token)
    }

    private static func makeRegion() -> String {
        (Bundle.main.object(forInfoDictionaryKey: "TMDBRegion") as? String) ?? "US"
    }
}

protocol FilmWatchProgressStore {
    func load(films: [Film]) -> FilmWatchProgress
    func save(_ progress: FilmWatchProgress)
}

struct UserDefaultsFilmWatchProgressStore: FilmWatchProgressStore {
    private static let watchedFilmIDsKey = "watchedFilmIDs"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load(films: [Film]) -> FilmWatchProgress {
        let knownFilmIDs = Set(films.map(\.id))
        let storedFilmIDs = Set(defaults.stringArray(forKey: Self.watchedFilmIDsKey) ?? [])
        return FilmWatchProgress(watchedFilmIDs: storedFilmIDs.intersection(knownFilmIDs))
    }

    func save(_ progress: FilmWatchProgress) {
        defaults.set(progress.watchedFilmIDs.sorted(), forKey: Self.watchedFilmIDsKey)
    }
}
