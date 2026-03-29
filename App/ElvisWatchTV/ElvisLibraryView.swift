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
            VStack(alignment: .leading, spacing: 6) {
                Text(film.title)
                    .font(.headline)
                Text(String(film.year))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 10)
            .tag(film.id)
        }
        .navigationTitle("Elvis")
    }

    @ViewBuilder
    private var detail: some View {
        if let film = viewModel.selectedFilm {
            let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    HStack(alignment: .top, spacing: 28) {
                        poster(for: availability)
                        VStack(alignment: .leading, spacing: 20) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(film.title)
                                    .font(.system(size: 44, weight: .bold))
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
}
