import SwiftUI

struct ElvisLibraryView: View {
    @StateObject private var viewModel = ElvisLibraryViewModel()
    @Environment(\.openURL) private var openURL
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        NavigationStack {
            ZStack {
                screenBackground
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: metrics.sectionSpacing) {
                        progressSummary

                        #if os(iOS)
                        companionCard
                        #endif

                        if let nextUpFilm = viewModel.nextUpFilm {
                            nextUpHero(for: nextUpFilm)
                        } else {
                            queueCompleteCard
                        }

                        posterGrid
                    }
                    .padding(.horizontal, metrics.horizontalPadding)
                    .padding(.vertical, metrics.verticalPadding)
                    .frame(maxWidth: 1280)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Elvis Watch")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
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
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: metrics.gridMinimumWidth), spacing: metrics.gridSpacing)],
            spacing: metrics.gridSpacing
        ) {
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

        return VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                posterThumbnail(for: film, width: metrics.tilePosterWidth, height: metrics.tilePosterHeight)
                    .shadow(color: .black.opacity(0.24), radius: metrics.tileShadowRadius, y: metrics.tileShadowYOffset)

                HStack(spacing: 8) {
                    if viewModel.nextUpFilm?.id == film.id {
                        queueBadge("Next Up", tint: .orange)
                    }
                    if viewModel.isWatched(film) {
                        queueBadge("Watched", tint: .green)
                    }
                }
                .padding(12)
            }

            VStack(alignment: .leading, spacing: 4) {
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
            VStack(alignment: .leading, spacing: metrics.sectionSpacing) {
                progressSummary

                if let nextUpFilm = viewModel.nextUpFilm, nextUpFilm.id != film.id {
                    nextUpCard(for: nextUpFilm)
                } else if viewModel.nextUpFilm == nil {
                    queueCompleteCard
                }

                detailContent(for: film, availability: availability)
            }
            .padding(metrics.detailPadding)
            .frame(maxWidth: 1280)
            .frame(maxWidth: .infinity)
        }
        .background(screenBackground.ignoresSafeArea())
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    @ViewBuilder
    private func detailContent(for film: Film, availability: FilmAvailability) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: metrics.detailSpacing) {
                poster(for: availability)
                detailSidebar(for: film, availability: availability)
            }

            VStack(alignment: .leading, spacing: 24) {
                poster(for: availability)
                detailSidebar(for: film, availability: availability)
            }
        }
    }

    private func detailSidebar(for film: Film, availability: FilmAvailability) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        titleBlock(for: film)
                        statusBadge(for: film)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        titleBlock(for: film)
                        statusBadge(for: film)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Where to watch")
                    .font(.headline)
                if availability.providers.isEmpty {
                    Text("Open Apple TV search to jump into the best available playback option.")
                        .foregroundStyle(.secondary)
                } else {
                    providerRow(providers: availability.providers)
                }
            }

            actionButtons(for: film, availability: availability)

            if let errorMessage = viewModel.errorMessage(for: film) {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func titleBlock(for film: Film) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(film.title)
                .font(metrics.detailTitleFont)
                .fontWeight(.bold)
            Text(String(film.year))
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func statusBadge(for film: Film) -> some View {
        if viewModel.isWatched(film) {
            queueBadge("Watched", tint: .green)
        } else if viewModel.nextUpFilm?.id == film.id {
            queueBadge("Next Up", tint: .orange)
        }
    }

    private func actionButtons(for film: Film, availability: FilmAvailability) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(availability.playbackDestination.label) {
                openURL(availability.playbackDestination.url)
            }
            .buttonStyle(.borderedProminent)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    watchedToggleButton(for: film)
                    refreshButton(for: film)
                }

                VStack(alignment: .leading, spacing: 12) {
                    watchedToggleButton(for: film)
                    refreshButton(for: film)
                }
            }
        }
    }

    private func watchedToggleButton(for film: Film) -> some View {
        Button(viewModel.isWatched(film) ? "Mark Unwatched" : "Mark Watched") {
            viewModel.toggleWatched(for: film)
        }
        .buttonStyle(.bordered)
    }

    private func refreshButton(for film: Film) -> some View {
        Button("Refresh Availability") {
            Task {
                await viewModel.refreshAvailability(for: film)
            }
        }
        .buttonStyle(.bordered)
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

            Text(viewModel.watchProgress.queueSummary(in: viewModel.films))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(metrics.cardPadding)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: metrics.cardCornerRadius, style: .continuous))
    }

    #if os(iOS)
    private var companionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("iPhone Companion")
                .font(.headline)
            Text("Track what you’ve watched, check streaming availability, and hand off directly to Apple TV from the couch.")
                .foregroundStyle(.secondary)
        }
        .padding(metrics.cardPadding)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: metrics.cardCornerRadius, style: .continuous))
    }
    #endif

    private func nextUpHero(for film: Film) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) {
                nextUpHeroBody(for: film)
            }

            VStack(alignment: .leading, spacing: 18) {
                nextUpHeroBody(for: film)
            }
        }
        .padding(metrics.heroPadding)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: metrics.heroCornerRadius, style: .continuous))
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    private func nextUpHeroBody(for film: Film) -> some View {
        Group {
            posterThumbnail(for: film, width: metrics.heroPosterWidth, height: metrics.heroPosterHeight)

            VStack(alignment: .leading, spacing: 12) {
                Text("Next Up")
                    .font(.headline)
                Text(film.title)
                    .font(metrics.heroTitleFont)
                    .fontWeight(.bold)
                Text(String(film.year))
                    .foregroundStyle(.secondary)
                Text("Start the next unwatched film, or browse the full poster wall below.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            NavigationLink(value: film) {
                Text("Open Film")
            }
            .buttonStyle(.borderedProminent)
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
        .padding(metrics.cardPadding)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: metrics.cardCornerRadius, style: .continuous))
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
        .padding(metrics.cardPadding)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: metrics.cardCornerRadius, style: .continuous))
    }

    @ViewBuilder
    private func poster(for availability: FilmAvailability) -> some View {
        if let posterURL = availability.posterURL {
            RemotePosterImage(url: posterURL) {
                placeholderPoster
            }
            .frame(width: metrics.detailPosterWidth, height: metrics.detailPosterHeight)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        } else {
            placeholderPoster
                .frame(width: metrics.detailPosterWidth, height: metrics.detailPosterHeight)
        }
    }

    @ViewBuilder
    private func posterThumbnail(for film: Film, width: CGFloat = 72, height: CGFloat = 108) -> some View {
        let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)

        if let posterURL = PosterArt.preferredURL(for: film, availability: availability) {
            RemotePosterImage(url: posterURL) {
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
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(providers) { provider in
                    Text(provider.name)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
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

    private var metrics: Metrics {
        #if os(iOS)
        let isCompactWidth = horizontalSizeClass == .compact
        return isCompactWidth ? .compactPhone : .regularPad
        #else
        return .tv
        #endif
    }
}

private struct Metrics {
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat
    let detailPadding: CGFloat
    let sectionSpacing: CGFloat
    let gridMinimumWidth: CGFloat
    let gridSpacing: CGFloat
    let tilePosterWidth: CGFloat
    let tilePosterHeight: CGFloat
    let tileShadowRadius: CGFloat
    let tileShadowYOffset: CGFloat
    let cardPadding: CGFloat
    let cardCornerRadius: CGFloat
    let heroPadding: CGFloat
    let heroCornerRadius: CGFloat
    let heroPosterWidth: CGFloat
    let heroPosterHeight: CGFloat
    let detailPosterWidth: CGFloat
    let detailPosterHeight: CGFloat
    let detailSpacing: CGFloat
    let heroTitleFont: Font
    let detailTitleFont: Font

    #if os(iOS)
    static let compactPhone = Metrics(
        horizontalPadding: 16,
        verticalPadding: 20,
        detailPadding: 16,
        sectionSpacing: 20,
        gridMinimumWidth: 150,
        gridSpacing: 16,
        tilePosterWidth: 150,
        tilePosterHeight: 225,
        tileShadowRadius: 16,
        tileShadowYOffset: 10,
        cardPadding: 18,
        cardCornerRadius: 22,
        heroPadding: 20,
        heroCornerRadius: 24,
        heroPosterWidth: 104,
        heroPosterHeight: 156,
        detailPosterWidth: 240,
        detailPosterHeight: 360,
        detailSpacing: 20,
        heroTitleFont: .title2,
        detailTitleFont: .title
    )

    static let regularPad = Metrics(
        horizontalPadding: 28,
        verticalPadding: 28,
        detailPadding: 28,
        sectionSpacing: 28,
        gridMinimumWidth: 190,
        gridSpacing: 20,
        tilePosterWidth: 190,
        tilePosterHeight: 285,
        tileShadowRadius: 18,
        tileShadowYOffset: 12,
        cardPadding: 22,
        cardCornerRadius: 24,
        heroPadding: 24,
        heroCornerRadius: 26,
        heroPosterWidth: 124,
        heroPosterHeight: 186,
        detailPosterWidth: 280,
        detailPosterHeight: 420,
        detailSpacing: 24,
        heroTitleFont: .largeTitle,
        detailTitleFont: .largeTitle
    )
    #endif

    static let tv = Metrics(
        horizontalPadding: 44,
        verticalPadding: 36,
        detailPadding: 40,
        sectionSpacing: 36,
        gridMinimumWidth: 240,
        gridSpacing: 28,
        tilePosterWidth: 240,
        tilePosterHeight: 360,
        tileShadowRadius: 22,
        tileShadowYOffset: 14,
        cardPadding: 24,
        cardCornerRadius: 24,
        heroPadding: 28,
        heroCornerRadius: 28,
        heroPosterWidth: 140,
        heroPosterHeight: 210,
        detailPosterWidth: 320,
        detailPosterHeight: 480,
        detailSpacing: 28,
        heroTitleFont: .system(size: 34),
        detailTitleFont: .system(size: 44)
    )
}
