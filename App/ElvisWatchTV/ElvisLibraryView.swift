import SwiftUI

struct ElvisLibraryView: View {
    @State private var viewModel = ElvisLibraryViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ZStack {
                screenBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 36) {
                        progressSummary

                        if let nextUpFilm = viewModel.nextUpFilm {
                            nextUpHero(for: nextUpFilm)
                        } else {
                            queueCompleteCard
                        }

                        posterGrid
                    }
                    .padding(.horizontal, 44)
                    .padding(.vertical, 36)
                }
            }
            .navigationTitle("Elvis Watch")
            .searchable(text: $viewModel.query, prompt: "Search the Elvis catalog")
            .navigationDestination(for: Film.self) { film in
                detailScreen(for: film)
            }
            .task {
                if let nextUpFilm = viewModel.nextUpFilm {
                    await viewModel.loadIfNeeded(for: nextUpFilm)
                }
            }
            .task(id: viewModel.query) {
                await viewModel.preloadHomeFilms()
            }
        }
    }

    private var posterGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 28)], spacing: 28) {
            ForEach(viewModel.homeFilms) { film in
                NavigationLink(value: film) {
                    posterTile(for: film)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button {
                        viewModel.toggleWatched(for: film)
                    } label: {
                        Label(
                            viewModel.isWatched(film) ? "Mark Unwatched" : "Mark Watched",
                            systemImage: viewModel.isWatched(film) ? "arrow.uturn.backward.circle" : "checkmark.circle"
                        )
                    }
                }
                .task {
                    await viewModel.loadIfNeeded(for: film)
                }
            }
        }
    }

    private func posterTile(for film: Film) -> some View {
        let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)

        return VStack(alignment: .leading, spacing: 14) {
            ZStack(alignment: .topLeading) {
                posterThumbnail(for: film, width: 240, height: 360)
                    .shadow(color: .black.opacity(0.24), radius: 22, y: 14)

                HStack(spacing: 10) {
                    if viewModel.nextUpFilm?.id == film.id {
                        queueBadge("Next Up", tint: .orange)
                    }
                    if viewModel.isWatched(film) {
                        queueBadge("Watched", tint: .green)
                    }
                }
                .padding(14)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(film.title)
                    .font(.headline)
                    .lineLimit(2)
                Text(String(film.year))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if !availability.providers.isEmpty {
                    Text(availability.providers.prefix(2).map(\.name).joined(separator: " • "))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detailScreen(for film: Film) -> some View {
        let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)

        return ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                progressSummary

                if let nextUpFilm = viewModel.nextUpFilm, nextUpFilm.id != film.id {
                    nextUpCard(for: nextUpFilm)
                } else if viewModel.nextUpFilm == nil {
                    queueCompleteCard
                }

                HStack(alignment: .top, spacing: 28) {
                    poster(for: availability)

                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .firstTextBaseline, spacing: 16) {
                                Text(film.title)
                                    .font(.system(size: 44, weight: .bold))
                                if viewModel.isWatched(film) {
                                    queueBadge("Watched", tint: .green)
                                } else if viewModel.nextUpFilm?.id == film.id {
                                    queueBadge("Next Up", tint: .orange)
                                }
                            }

                            Text(String(film.year))
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Where to watch")
                                .font(.headline)
                            if availability.providers.isEmpty {
                                Text("Open Apple TV search to jump into the best available playback option on your Apple TV.")
                                    .foregroundStyle(.secondary)
                            } else {
                                providerRow(providers: availability.providers)
                            }
                        }

                        HStack(spacing: 16) {
                            Button(availability.playbackDestination.label) {
                                openURL(availability.playbackDestination.url)
                            }
                            .buttonStyle(.borderedProminent)

                            Button(viewModel.isWatched(film) ? "Mark Unwatched" : "Mark Watched") {
                                viewModel.toggleWatched(for: film)
                            }
                            .buttonStyle(.bordered)

                            Button("Refresh Availability") {
                                Task {
                                    await viewModel.refreshAvailability(for: film)
                                }
                            }
                            .buttonStyle(.bordered)
                        }

                        if let errorMessage = viewModel.errorMessage(for: film) {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(40)
        }
        .background(screenBackground.ignoresSafeArea())
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    private var progressSummary: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Watch Progress")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.watchedCount) of \(viewModel.films.count) watched")
                    .font(.subheadline.weight(.semibold))
            }

            ProgressView(
                value: Double(viewModel.watchedCount),
                total: Double(max(viewModel.films.count, 1))
            )
            .tint(.orange)

            Text(queueSummaryText)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var queueSummaryText: String {
        if viewModel.remainingCount == 0 {
            return "You've watched the whole Elvis run."
        }

        let noun = viewModel.remainingCount == 1 ? "film" : "films"
        return "\(viewModel.remainingCount) \(noun) left in the queue."
    }

    private func nextUpHero(for film: Film) -> some View {
        HStack(spacing: 24) {
            posterThumbnail(for: film, width: 140, height: 210)

            VStack(alignment: .leading, spacing: 12) {
                Text("Next Up")
                    .font(.headline)
                Text(film.title)
                    .font(.system(size: 34, weight: .bold))
                Text(String(film.year))
                    .foregroundStyle(.secondary)
                Text("Start the next unwatched film, or browse the full poster wall below.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            NavigationLink(value: film) {
                Text("Open Film")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(28)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    private func nextUpCard(for film: Film) -> some View {
        HStack {
            posterThumbnail(for: film, width: 96, height: 144)

            VStack(alignment: .leading, spacing: 10) {
                Text("Next Up")
                    .font(.headline)
                Text(film.title)
                    .font(.title3.weight(.semibold))
                Text(String(film.year))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            NavigationLink(value: film) {
                Text("Go to Next Up")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    private var queueCompleteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Queue Complete")
                .font(.headline)
            Text("Everything in the Elvis catalog is marked watched.")
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private func poster(for availability: FilmAvailability) -> some View {
        if let posterURL = availability.posterURL {
            AsyncImage(url: posterURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                placeholderPoster
            }
            .frame(width: 320, height: 480)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        } else {
            placeholderPoster
                .frame(width: 320, height: 480)
        }
    }

    @ViewBuilder
    private func posterThumbnail(for film: Film, width: CGFloat = 72, height: CGFloat = 108) -> some View {
        let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)

        if let posterURL = film.posterURL ?? film.thumbnailPosterURL ?? availability.preferredArtworkURL {
            AsyncImage(url: posterURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                thumbnailPlaceholder
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
        } else {
            thumbnailPlaceholder
                .frame(width: width, height: height)
        }
    }

    private var placeholderPoster: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.system(size: 72))
                    .foregroundStyle(.secondary)
            }
    }

    private var thumbnailPlaceholder: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
    }

    private func providerRow(providers: [StreamingProvider]) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 14) {
                ForEach(providers) { provider in
                    Text(provider.name)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(.thinMaterial, in: Capsule())
                }
            }
        }
    }

    private func queueBadge(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(tint.opacity(0.18), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(tint.opacity(0.35), lineWidth: 1)
            }
            .foregroundStyle(tint)
    }

    private var screenBackground: some View {
        LinearGradient(
            colors: [Color(red: 0.11, green: 0.09, blue: 0.07), Color.black],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
