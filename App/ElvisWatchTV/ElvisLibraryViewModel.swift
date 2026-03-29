import Foundation
import Observation

@MainActor
@Observable
final class ElvisLibraryViewModel {
    let films: [Film]
    var selectedFilmID: Film.ID?
    var query = ""
    var availabilityByFilmID: [Film.ID: FilmAvailability] = [:]
    var loadingFilmIDs: Set<Film.ID> = []
    var errorMessage: String?

    private let client: TMDbClient?
    private let region: String

    init(
        films: [Film] = ElvisCatalog.elvisFilms,
        client: TMDbClient? = ElvisLibraryViewModel.makeClient(),
        region: String = ElvisLibraryViewModel.makeRegion()
    ) {
        self.films = films
        self.client = client
        self.region = region
        self.selectedFilmID = films.first?.id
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

    var selectedFilm: Film? {
        if let selectedFilmID {
            return films.first(where: { $0.id == selectedFilmID })
        }
        return filteredFilms.first
    }

    func loadIfNeeded(for film: Film) async {
        guard availabilityByFilmID[film.id]?.providers.isEmpty != false else { return }
        await refreshAvailability(for: film)
    }

    func refreshAvailability(for film: Film) async {
        guard !loadingFilmIDs.contains(film.id) else { return }
        loadingFilmIDs.insert(film.id)
        defer { loadingFilmIDs.remove(film.id) }

        guard let client else {
            availabilityByFilmID[film.id] = .placeholder(for: film)
            return
        }

        do {
            availabilityByFilmID[film.id] = try await client.availability(for: film, region: region)
            errorMessage = nil
        } catch {
            availabilityByFilmID[film.id] = .placeholder(for: film)
            errorMessage = "TMDb lookup failed. The app can still hand off to Apple TV search."
        }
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
