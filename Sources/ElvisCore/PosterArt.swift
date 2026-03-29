import Foundation

public enum PosterArt {
    public static func preferredURL(for film: Film, availability: FilmAvailability? = nil) -> URL? {
        film.posterURL ?? film.thumbnailPosterURL ?? availability?.preferredArtworkURL
    }

    public static func prefetchCandidates(
        for films: [Film],
        availabilityByFilmID: [Film.ID: FilmAvailability] = [:],
        limit: Int
    ) -> [URL] {
        guard limit > 0 else { return [] }

        var urls: [URL] = []
        var seenURLs = Set<URL>()

        for film in films.prefix(limit) {
            guard
                let url = preferredURL(for: film, availability: availabilityByFilmID[film.id]),
                seenURLs.insert(url).inserted
            else {
                continue
            }
            urls.append(url)
        }

        return urls
    }
}
