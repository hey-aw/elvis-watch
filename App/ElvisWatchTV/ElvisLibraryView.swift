import SwiftUI

struct ElvisLibraryView: View {
    @State private var viewModel = ElvisLibraryViewModel()
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .searchable(text: $viewModel.query, prompt: "Search the Elvis catalog")
        .task(id: viewModel.selectedFilmID) {
            if let film = viewModel.selectedFilm {
                await viewModel.loadIfNeeded(for: film)
            }
        }
    }

    private var sidebar: some View {
        List(viewModel.filteredFilms, selection: $viewModel.selectedFilmID) { film in
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(film.title)
                        .font(.headline)
                    Text(String(film.year))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if viewModel.isWatched(film) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.green)
                } else if viewModel.nextUpFilm?.id == film.id {
                    queueBadge("Next Up", tint: .orange)
                }
            }
            .padding(.vertical, 10)
            .tag(film.id)
        }
        .navigationTitle("Elvis Watch")
    }

    @ViewBuilder
    private var detail: some View {
        if let film = viewModel.selectedFilm {
            let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)
            ScrollView {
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

                            if let errorMessage = viewModel.errorMessage {
                                Text(errorMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(40)
            }
            .background(
                LinearGradient(
                    colors: [Color(red: 0.11, green: 0.09, blue: 0.07), Color.black],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
        } else {
            Text("Select a film")
                .font(.title2)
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

    private func nextUpCard(for film: Film) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 10) {
                Text("Next Up")
                    .font(.headline)
                Text(film.title)
                    .font(.title3.weight(.semibold))
                Text(String(film.year))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Go to Next Up") {
                viewModel.selectFilm(film)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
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

    private var placeholderPoster: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.system(size: 72))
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
}
