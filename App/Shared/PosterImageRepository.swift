import SwiftUI
import UIKit

actor PosterImageRepository {
    static let shared = PosterImageRepository()

    private let cache = NSCache<NSURL, UIImage>()

    func image(for url: URL) async -> UIImage? {
        let cacheKey = url as NSURL
        if let cachedImage = cache.object(forKey: cacheKey) {
            return cachedImage
        }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard
                let httpResponse = response as? HTTPURLResponse,
                200..<300 ~= httpResponse.statusCode,
                let downloadedImage = UIImage(data: data)
            else {
                return nil
            }

            cache.setObject(downloadedImage, forKey: cacheKey)
            return downloadedImage
        } catch {
            return nil
        }
    }

    func prefetch(_ urls: [URL]) async {
        await withTaskGroup(of: Void.self) { group in
            for url in urls {
                group.addTask {
                    _ = await self.image(for: url)
                }
            }
        }
    }
}

struct RemotePosterImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var loadedURL: URL?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard loadedURL != url else { return }
        loadedURL = url

        guard let url else {
            image = nil
            return
        }

        image = await PosterImageRepository.shared.image(for: url)
    }
}
