import Foundation

public struct TMDbMovieMatch: Codable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let releaseDate: String?
    public let posterPath: String?
    public let overview: String?

    public init(id: Int, title: String, releaseDate: String?, posterPath: String?, overview: String? = nil) {
        self.id = id
        self.title = title
        self.releaseDate = releaseDate
        self.posterPath = posterPath
        self.overview = overview
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case releaseDate = "release_date"
        case posterPath = "poster_path"
        case overview
    }

    public func posterURL(width: Int) -> URL? {
        TMDbImageURL.make(path: posterPath, width: width)
    }

    public var posterURL: URL? {
        posterURL(width: 500)
    }

    public var thumbnailPosterURL: URL? {
        posterURL(width: 185)
    }
}

public struct TMDbSearchResponse: Codable, Sendable {
    public let results: [TMDbMovieMatch]
}

public struct TMDbWatchProvidersResponse: Codable, Sendable {
    public struct RegionResult: Codable, Sendable {
        public let link: String?
        public let flatrate: [ProviderDTO]?
    }

    public struct ProviderDTO: Codable, Sendable {
        public let providerID: Int
        public let name: String
        public let logoPath: String?

        enum CodingKeys: String, CodingKey {
            case providerID = "provider_id"
            case name = "provider_name"
            case logoPath = "logo_path"
        }
    }

    public let results: [String: RegionResult]
}

public protocol HTTPDataLoading: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPDataLoading {
    public func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        if #available(iOS 15.0, tvOS 15.0, macOS 12.0, watchOS 8.0, *) {
            return try await self.data(for: request, delegate: nil)
        } else if #available(iOS 13.0, tvOS 13.0, macOS 10.15, watchOS 6.0, *) {
            // Fallback for iOS/tvOS 13, macOS 10.15, watchOS 6 using a continuation to bridge the completion-handler API
            return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<(Data, URLResponse), Error>) in
                let task = self.dataTask(with: request) { data, response, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }
                    if let data = data, let response = response {
                        continuation.resume(returning: (data, response))
                    } else {
                        continuation.resume(throwing: URLError(.badServerResponse))
                    }
                }
                task.resume()
            }
        } else {
            // Concurrency back-deployment is only available on iOS/tvOS 13, macOS 10.15, watchOS 6 and newer.
            // For older OS versions, this async API isn't supported.
            throw URLError(.unsupportedURL)
        }
    }
}

public struct TMDbClient: Sendable {
    public enum ClientError: Error, Equatable {
        case missingToken
        case invalidResponse
    }

    private let token: String?
    private let session: HTTPDataLoading
    private let decoder: JSONDecoder

    public init(token: String?, session: HTTPDataLoading = URLSession.shared) {
        self.token = token
        self.session = session
        self.decoder = JSONDecoder()
    }

    public func availability(for film: Film, region: String = "US") async throws -> FilmAvailability {
        guard let match = try await searchMatch(for: film) else {
            return .placeholder(for: film)
        }

        let providers = try await watchProviders(forMovieID: match.id, region: region)
        return FilmAvailability(
            film: film,
            posterURL: match.posterURL ?? film.posterURL,
            thumbnailPosterURL: match.thumbnailPosterURL ?? film.thumbnailPosterURL,
            logline: match.overview?.nilIfBlank ?? film.logline?.nilIfBlank,
            providers: ProviderRanking.rank(providers),
            playbackDestination: .appleTVSearch(for: film)
        )
    }

    private func searchMatch(for film: Film) async throws -> TMDbMovieMatch? {
        let response: TMDbSearchResponse = try await load(
            path: "/3/search/movie",
            queryItems: [
                URLQueryItem(name: "query", value: film.title),
                URLQueryItem(name: "year", value: String(film.year)),
                URLQueryItem(name: "include_adult", value: "false"),
            ]
        )

        return response.results.first { result in
            guard let releaseDate = result.releaseDate else { return true }
            return releaseDate.hasPrefix(String(film.year))
        } ?? response.results.first
    }

    private func watchProviders(forMovieID movieID: Int, region: String) async throws -> [StreamingProvider] {
        let response: TMDbWatchProvidersResponse = try await load(
            path: "/3/movie/\(movieID)/watch/providers"
        )

        let regionProviders = response.results[region]?.flatrate ?? []
        return regionProviders.map { dto in
            StreamingProvider(id: dto.providerID, name: dto.name, logoPath: dto.logoPath)
        }
    }

    private func load<Response: Decodable>(
        path: String,
        queryItems: [URLQueryItem] = []
    ) async throws -> Response {
        guard let token, !token.isEmpty else {
            throw ClientError.missingToken
        }

        var components = URLComponents(string: "https://api.themoviedb.org\(path)")!
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        var request = URLRequest(url: components.url!)
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw ClientError.invalidResponse
        }

        return try decoder.decode(Response.self, from: data)
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
