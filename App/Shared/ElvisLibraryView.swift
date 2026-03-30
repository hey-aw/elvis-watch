import SwiftUI

struct ElvisLibraryView: View {
    private let libraryTitle = "Ramona & Papi Elvis Watch List"
    @StateObject private var viewModel = ElvisLibraryViewModel()

    var body: some View {
        #if os(iOS)
        ElvisIOSLibraryShell(
            libraryTitle: libraryTitle,
            viewModel: viewModel
        )
        #else
        ElvisTVLibraryScreen(
            libraryTitle: libraryTitle,
            viewModel: viewModel
        )
        #endif
    }
}

private struct ElvisTVLibraryScreen: View {
    let libraryTitle: String
    @ObservedObject var viewModel: ElvisLibraryViewModel

    var body: some View {
        NavigationStack {
            ElvisLibraryContent(
                viewModel: viewModel,
                configuration: .tv,
                libraryTitle: libraryTitle
            )
            .searchable(text: $viewModel.query, prompt: "Search Elvis films")
        }
    }
}

#if os(iOS)
private struct ElvisIOSLibraryShell: View {
    enum RootTab: Hashable {
        case browse
        case progress
        case search
    }

    let libraryTitle: String
    @ObservedObject var viewModel: ElvisLibraryViewModel

    @State private var selectedTab: RootTab = .browse

    var body: some View {
        Group {
            if #available(iOS 18.0, *) {
                modernTabView
            } else {
                legacyTabView
            }
        }
        .onChange(of: selectedTab) { _, newValue in
            if newValue == .search {
                viewModel.browseFilter = .allFilms
            }
        }
    }

    @available(iOS 18.0, *)
    private var modernTabView: some View {
        TabView(selection: $selectedTab) {
            Tab("Browse", systemImage: "square.grid.2x2", value: .browse) {
                ElvisIOSBrowseScreen(
                    libraryTitle: libraryTitle,
                    viewModel: viewModel
                )
            }

            Tab("Progress", systemImage: "checklist.checked", value: .progress) {
                ElvisIOSProgressScreen(
                    libraryTitle: libraryTitle,
                    viewModel: viewModel
                )
            }

            Tab("Search", systemImage: "magnifyingglass", value: .search, role: .search) {
                ElvisIOSBrowseScreen(
                    libraryTitle: libraryTitle,
                    viewModel: viewModel
                )
            }
        }
        .searchable(text: $viewModel.query, prompt: "Search Elvis films")
        .modifier(ElvisTabSearchActivationModifier())
    }

    private var legacyTabView: some View {
        TabView(selection: $selectedTab) {
            ElvisIOSBrowseScreen(
                libraryTitle: libraryTitle,
                viewModel: viewModel
            )
            .tabItem {
                Label("Browse", systemImage: "square.grid.2x2")
            }
            .tag(RootTab.browse)

            ElvisIOSProgressScreen(
                libraryTitle: libraryTitle,
                viewModel: viewModel
            )
            .tabItem {
                Label("Progress", systemImage: "checklist.checked")
            }
            .tag(RootTab.progress)
        }
    }
}

private struct ElvisIOSBrowseScreen: View {
    let libraryTitle: String
    @ObservedObject var viewModel: ElvisLibraryViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        Group {
            if isCompact {
                NavigationStack {
                    ElvisLibraryContent(
                        viewModel: viewModel,
                        configuration: .compactIOS,
                        libraryTitle: libraryTitle
                    )
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Menu {
                                Picker("Show", selection: $viewModel.browseFilter) {
                                    ForEach(FilmBrowseFilter.allCases, id: \.self) { filter in
                                        Label(filter.shortTitle, systemImage: filter.systemImage)
                                            .tag(filter)
                                    }
                                }
                            } label: {
                                Label(viewModel.browseFilter.shortTitle, systemImage: viewModel.browseFilter.systemImage)
                            }
                        }
                    }
                }
            } else {
                NavigationSplitView(columnVisibility: $columnVisibility) {
                    browseSidebar
                } detail: {
                    ElvisLibraryContent(
                        viewModel: viewModel,
                        configuration: .regularIOS,
                        libraryTitle: viewModel.browseFilter.contentTitle
                    )
                }
                .navigationSplitViewStyle(.balanced)
            }
        }
        .task {
            await loadInitialContent()
        }
        .task(id: viewModel.query) {
            if !isCompact {
                await viewModel.preloadHomeFilms()
            }
        }
    }

    private var browseSidebar: some View {
        List(selection: browseFilterSelection) {
            Section("Library") {
                ForEach(FilmBrowseFilter.allCases, id: \.self) { filter in
                    HStack(spacing: 12) {
                        Label(filter.sidebarTitle, systemImage: filter.systemImage)
                        Spacer()
                        Text("\(viewModel.filmCount(for: filter))")
                            .foregroundStyle(.secondary)
                    }
                    .tag(filter)
                }
            }

            if let nextUpFilm = viewModel.nextUpFilm {
                Section("Continue") {
                    ElvisFilmListRow(
                        film: nextUpFilm,
                        subtitle: "Up next",
                        status: .nextUp,
                        posterURL: viewModel.posterURL(for: nextUpFilm)
                    )
                    .onTapGesture {
                        viewModel.browseFilter = .allFilms
                        columnVisibility = .detailOnly
                    }
                }
            }
        }
        .navigationTitle("Browse")
    }

    private func loadInitialContent() async {
        if let nextUpFilm = viewModel.nextUpFilm {
            await viewModel.loadIfNeeded(for: nextUpFilm)
        }
        await viewModel.preloadHomeFilms()
    }

    private var browseFilterSelection: Binding<FilmBrowseFilter?> {
        Binding(
            get: { viewModel.browseFilter },
            set: { newValue in
                if let newValue {
                    viewModel.browseFilter = newValue
                }
            }
        )
    }
}

private struct ElvisIOSProgressScreen: View {
    let libraryTitle: String
    @ObservedObject var viewModel: ElvisLibraryViewModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ElvisProgressSummaryCard(
                        viewModel: viewModel,
                        configuration: .compactIOS
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                if let nextUpFilm = viewModel.nextUpFilm {
                    Section("Next Up") {
                        NavigationLink(value: nextUpFilm) {
                            ElvisFilmListRow(
                                film: nextUpFilm,
                                subtitle: "Continue the queue",
                                status: .nextUp,
                                posterURL: viewModel.posterURL(for: nextUpFilm)
                            )
                        }
                    }
                }

                Section("Unwatched") {
                    ForEach(viewModel.unwatchedFilms) { film in
                        NavigationLink(value: film) {
                            ElvisFilmListRow(
                                film: film,
                                subtitle: "Still in the queue",
                                status: .none,
                                posterURL: viewModel.posterURL(for: film)
                            )
                        }
                        .task {
                            await viewModel.loadIfNeeded(for: film)
                        }
                    }
                }

                if !viewModel.watchedFilms.isEmpty {
                    Section("Watched") {
                        ForEach(viewModel.watchedFilms) { film in
                            NavigationLink(value: film) {
                                ElvisFilmListRow(
                                    film: film,
                                    subtitle: "Marked complete",
                                    status: .watched,
                                    posterURL: viewModel.posterURL(for: film)
                                )
                            }
                        }
                    }
                }
            }
            .navigationTitle("Progress")
            .navigationDestination(for: Film.self) { film in
                ElvisFilmDetailView(
                    film: film,
                    viewModel: viewModel,
                    configuration: .compactIOS,
                    titleOverride: "Progress"
                )
            }
            .task {
                await viewModel.preloadHomeFilms()
            }
        }
    }
}
#endif

private struct ElvisLibraryContent: View {
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration
    let libraryTitle: String

    var body: some View {
        ZStack {
            screenBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: metrics.sectionSpacing) {
                    #if os(tvOS)
                    ElvisTVBrowseFilterRow(viewModel: viewModel)
                    posterGrid
                    browseFeature
                    ElvisProgressSummaryCard(
                        viewModel: viewModel,
                        configuration: configuration
                    )
                    #else
                    browseOverview
                    browseFeature
                    posterGrid
                    #endif
                }
                .padding(.horizontal, metrics.horizontalPadding)
                .padding(.vertical, metrics.verticalPadding)
                .frame(maxWidth: configuration.contentMaxWidth ?? .infinity)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(configuration.navigationTitle ?? libraryTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .navigationDestination(for: Film.self) { film in
            ElvisFilmDetailView(
                film: film,
                viewModel: viewModel,
                configuration: configuration,
                titleOverride: configuration.navigationTitle
            )
        }
        .task {
            if let nextUpFilm = viewModel.nextUpFilm {
                await viewModel.loadIfNeeded(for: nextUpFilm)
            }
        }
        .task(id: "\(viewModel.query)|\(viewModel.browseFilter.rawValue)") {
            await viewModel.preloadHomeFilms()
        }
    }

    @ViewBuilder
    private var browseOverview: some View {
        #if os(iOS)
        VStack(alignment: .leading, spacing: 16) {
            ElvisProgressSummaryCard(
                viewModel: viewModel,
                configuration: configuration
            )

            if configuration.showsInlineFilterPicker {
                ElvisBrowseFilterPicker(viewModel: viewModel)
            }
        }
        #else
        ElvisProgressSummaryCard(
            viewModel: viewModel,
            configuration: configuration
        )
        #endif
    }

    private var posterGrid: some View {
        VStack(alignment: .leading, spacing: metrics.gridSpacing) {
            sectionHeader

            if viewModel.homeFilms.isEmpty {
                ContentUnavailableView(
                    "No Films Found",
                    systemImage: "magnifyingglass",
                    description: Text(viewModel.query.isEmpty ? "Try a different filter." : "Try a broader search.")
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, metrics.sectionSpacing)
            } else {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: metrics.gridMinimumWidth), spacing: metrics.gridSpacing)],
                    spacing: metrics.gridSpacing
                ) {
                    ForEach(viewModel.homeFilms) { film in
                        NavigationLink(value: film) {
                            ElvisPosterTile(
                                film: film,
                                viewModel: viewModel,
                                configuration: configuration
                            )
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
        }
    }

    @ViewBuilder
    private var browseFeature: some View {
        if let nextUpFilm = viewModel.nextUpFilm, shouldShowNextUpHero {
            ElvisNextUpHero(
                film: nextUpFilm,
                viewModel: viewModel,
                configuration: configuration
            )
        } else if viewModel.nextUpFilm == nil, shouldShowCompletionCard {
            ElvisQueueCompleteCard(configuration: configuration)
        }
    }

    private var sectionHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(viewModel.browseFilter.contentTitle)
                .font(.title3.weight(.semibold))
            Text(sectionSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var metrics: ElvisLibraryMetrics {
        configuration.metrics
    }

    private var screenBackground: some View {
        #if os(iOS)
        return AnyView(
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                LinearGradient(
                    colors: [
                        Color.orange.opacity(0.14),
                        Color(uiColor: .systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            }
        )
        #else
        return AnyView(
            LinearGradient(
                colors: [Color(red: 0.11, green: 0.09, blue: 0.07), Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        #endif
    }

    private var shouldShowNextUpHero: Bool {
        viewModel.browseFilter != .watched
    }

    private var shouldShowCompletionCard: Bool {
        viewModel.browseFilter == .allFilms || viewModel.browseFilter == .unwatched
    }

    private var sectionSubtitle: String {
        if !viewModel.query.isEmpty {
            return "\(viewModel.homeFilms.count) matches"
        }

        switch viewModel.browseFilter {
        case .allFilms:
            return "Queue first, watched titles after"
        case .unwatched:
            return "\(viewModel.remainingCount) films left to watch"
        case .watched:
            return "\(viewModel.watchedCount) films completed"
        }
    }
}

private struct ElvisFilmDetailView: View {
    let film: Film
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration
    let titleOverride: String?
    @Environment(\.openURL) private var openURL

    private var availability: FilmAvailability {
        viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: configuration.metrics.sectionSpacing) {
                detailContent
            }
            .padding(configuration.metrics.detailPadding)
            .frame(maxWidth: configuration.contentMaxWidth ?? .infinity)
            .frame(maxWidth: .infinity)
        }
        .background(screenBackground.ignoresSafeArea())
        .navigationTitle(titleOverride ?? film.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: configuration.metrics.detailSpacing) {
                poster
                detailSidebar
            }

            VStack(alignment: .leading, spacing: 24) {
                poster
                detailSidebar
            }
        }
    }

    private var detailSidebar: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        titleBlock
                        statusBadge
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        titleBlock
                        statusBadge
                    }
                }
            }

            if let logline = availability.logline {
                Text(logline)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Where to watch")
                    .font(.headline)
                if availability.providers.isEmpty {
                    Text("Open Apple TV search to jump into the best available playback option.")
                        .foregroundStyle(.secondary)
                } else {
                    providerRow
                }
            }

            actionButtons

            if let errorMessage = viewModel.errorMessage(for: film) {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(film.title)
                .font(configuration.metrics.detailTitleFont)
                .fontWeight(.bold)
            Text(String(film.year))
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        if viewModel.isWatched(film) {
            ElvisQueueBadge(title: "Watched", tint: .green)
        } else if viewModel.nextUpFilm?.id == film.id {
            ElvisQueueBadge(title: "Next Up", tint: .orange)
        }
    }

    private var actionButtons: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(availability.playbackDestination.label) {
                openURL(availability.playbackDestination.url)
            }
            .buttonStyle(.borderedProminent)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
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

                VStack(alignment: .leading, spacing: 12) {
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
            }
        }
    }

    @ViewBuilder
    private var poster: some View {
        if let posterURL = availability.posterURL {
            RemotePosterImage(url: posterURL) {
                placeholderPoster
            }
            .frame(width: configuration.metrics.detailPosterWidth, height: configuration.metrics.detailPosterHeight)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        } else {
            placeholderPoster
                .frame(width: configuration.metrics.detailPosterWidth, height: configuration.metrics.detailPosterHeight)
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

    private var providerRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(availability.providers) { provider in
                    Text(provider.name)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.thinMaterial, in: Capsule())
                }
            }
        }
    }

    private var screenBackground: some View {
        LinearGradient(
            colors: [Color(red: 0.11, green: 0.09, blue: 0.07), Color.black],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

#if os(tvOS)
private struct ElvisTVBrowseFilterRow: View {
    @ObservedObject var viewModel: ElvisLibraryViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Browse")
                .font(.title3.weight(.semibold))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(FilmBrowseFilter.allCases, id: \.self) { filter in
                        filterButton(for: filter)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func filterButton(for filter: FilmBrowseFilter) -> some View {
        let isSelected = viewModel.browseFilter == filter

        Button {
            viewModel.browseFilter = filter
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Label(filter.sidebarTitle, systemImage: filter.systemImage)
                        .font(.headline)

                    Spacer(minLength: 0)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.orange)
                    }
                }

                Text("\(viewModel.filmCount(for: filter)) films")
                    .font(.footnote)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(width: 260, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(filterBackground(isSelected: isSelected))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.orange.opacity(0.9) : Color.white.opacity(0.12),
                        lineWidth: isSelected ? 3 : 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func filterBackground(isSelected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(
                isSelected
                ? LinearGradient(
                    colors: [
                        Color.orange.opacity(0.38),
                        Color.orange.opacity(0.18)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                : LinearGradient(
                    colors: [
                        Color.white.opacity(0.12),
                        Color.white.opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}
#endif

private struct ElvisBrowseWelcomeView: View {
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: configuration.metrics.sectionSpacing) {
                ElvisProgressSummaryCard(
                    viewModel: viewModel,
                    configuration: configuration
                )

                if let nextUpFilm = viewModel.nextUpFilm {
                    ElvisNextUpHero(
                        film: nextUpFilm,
                        viewModel: viewModel,
                        configuration: configuration
                    )
                } else {
                    ElvisQueueCompleteCard(configuration: configuration)
                }
            }
            .padding(configuration.metrics.detailPadding)
            .frame(maxWidth: 920)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            browseWelcomeBackground
                .ignoresSafeArea()
        )
    }

    @ViewBuilder
    private var browseWelcomeBackground: some View {
        #if os(iOS)
        Color(uiColor: .systemGroupedBackground)
        #else
        LinearGradient(
            colors: [Color(red: 0.11, green: 0.09, blue: 0.07), Color.black],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        #endif
    }
}

private struct ElvisProgressSummaryCard: View {
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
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

            HStack(spacing: 16) {
                ElvisSummaryValue(title: "Remaining", value: "\(viewModel.remainingCount)")
                ElvisSummaryValue(title: "Watched", value: "\(viewModel.watchedCount)")
                if let nextUpFilm = viewModel.nextUpFilm {
                    ElvisSummaryValue(title: "Next Up", value: String(nextUpFilm.year))
                }
            }

            Text(viewModel.watchProgress.queueSummary(in: viewModel.films))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(configuration.metrics.cardPadding)
        .background(cardBackground)
    }

    @ViewBuilder
    private var cardBackground: some View {
        #if os(iOS)
        RoundedRectangle(cornerRadius: configuration.metrics.cardCornerRadius, style: .continuous)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
        #else
        RoundedRectangle(cornerRadius: configuration.metrics.cardCornerRadius, style: .continuous)
            .fill(.ultraThinMaterial)
        #endif
    }
}

private struct ElvisPosterTile: View {
    let film: Film
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration

    var body: some View {
        let availability = viewModel.availabilityByFilmID[film.id] ?? .placeholder(for: film)

        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                ElvisGridPosterThumbnail(url: PosterArt.preferredURL(for: film, availability: availability))
                    .shadow(color: .black.opacity(0.24), radius: configuration.metrics.tileShadowRadius, y: configuration.metrics.tileShadowYOffset)

                HStack(spacing: 8) {
                    if viewModel.nextUpFilm?.id == film.id {
                        ElvisQueueBadge(title: "Next Up", tint: .orange)
                    }
                    if viewModel.isWatched(film) {
                        ElvisQueueBadge(title: "Watched", tint: .green)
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
        .contentShape(Rectangle())
    }
}

private struct ElvisGridPosterThumbnail: View {
    let url: URL?

    var body: some View {
        Group {
            if let url {
                RemotePosterImage(url: url) {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .aspectRatio(2 / 3, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
    }
}

private struct ElvisPosterThumbnail: View {
    let url: URL?
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        if let url {
            RemotePosterImage(url: url) {
                placeholder
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.white.opacity(0.08), lineWidth: 1)
            }
        } else {
            placeholder
                .frame(width: width, height: height)
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(.quaternary)
            .overlay {
                Image(systemName: "film")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
    }
}

private struct ElvisNextUpHero: View {
    let film: Film
    @ObservedObject var viewModel: ElvisLibraryViewModel
    let configuration: ElvisLibraryLayoutConfiguration

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) {
                heroBody
            }

            VStack(alignment: .leading, spacing: 18) {
                heroBody
            }
        }
        .padding(configuration.metrics.heroPadding)
        .background(heroBackground)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            await viewModel.loadIfNeeded(for: film)
        }
    }

    private var heroBody: some View {
        Group {
            ElvisPosterThumbnail(
                url: viewModel.posterURL(for: film),
                width: configuration.metrics.heroPosterWidth,
                height: configuration.metrics.heroPosterHeight
            )

            VStack(alignment: .leading, spacing: 12) {
                Text("Next Up")
                    .font(.headline)
                Text(film.title)
                    .font(configuration.metrics.heroTitleFont)
                    .fontWeight(.bold)
                Text(String(film.year))
                    .foregroundStyle(.secondary)
                if let logline = viewModel.availabilityByFilmID[film.id]?.logline {
                    Text(logline)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Start the next unwatched film, or browse the full poster wall below.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)

            NavigationLink(value: film) {
                Text("Open Film")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    private var heroBackground: some View {
        #if os(iOS)
        RoundedRectangle(cornerRadius: configuration.metrics.heroCornerRadius, style: .continuous)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
        #else
        RoundedRectangle(cornerRadius: configuration.metrics.heroCornerRadius, style: .continuous)
            .fill(.thinMaterial)
        #endif
    }
}

private struct ElvisQueueCompleteCard: View {
    let configuration: ElvisLibraryLayoutConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Queue Complete")
                .font(.headline)
            Text("Everything in the Elvis catalog is marked watched.")
                .foregroundStyle(.secondary)
        }
        .padding(configuration.metrics.cardPadding)
        .background(queueBackground)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var queueBackground: some View {
        #if os(iOS)
        RoundedRectangle(cornerRadius: configuration.metrics.cardCornerRadius, style: .continuous)
            .fill(Color(uiColor: .secondarySystemGroupedBackground))
        #else
        RoundedRectangle(cornerRadius: configuration.metrics.cardCornerRadius, style: .continuous)
            .fill(.thinMaterial)
        #endif
    }
}

#if os(iOS)
private struct ElvisBrowseFilterPicker: View {
    @ObservedObject var viewModel: ElvisLibraryViewModel

    var body: some View {
        Picker("Browse", selection: $viewModel.browseFilter) {
            ForEach(FilmBrowseFilter.allCases, id: \.self) { filter in
                Text(filter.shortTitle)
                    .tag(filter)
            }
        }
        .pickerStyle(.segmented)
    }
}

private struct ElvisFilmListRow: View {
    enum Status {
        case none
        case nextUp
        case watched
    }

    let film: Film
    let subtitle: String
    let status: Status
    let posterURL: URL?

    var body: some View {
        HStack(spacing: 12) {
            ElvisPosterThumbnail(url: posterURL, width: 44, height: 66)

            VStack(alignment: .leading, spacing: 3) {
                Text(film.title)
                    .font(.body.weight(.medium))
                Text("\(film.year) • \(subtitle)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            switch status {
            case .none:
                EmptyView()
            case .nextUp:
                ElvisQueueBadge(title: "Next Up", tint: .orange)
            case .watched:
                ElvisQueueBadge(title: "Watched", tint: .green)
            }
        }
    }
}
#endif

private struct ElvisSummaryValue: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ElvisQueueBadge: View {
    let title: String
    let tint: Color

    var body: some View {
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

private struct ElvisLibraryLayoutConfiguration {
    let metrics: ElvisLibraryMetrics
    let navigationTitle: String?
    let showsInlineFilterPicker: Bool
    let contentMaxWidth: CGFloat?

    #if os(iOS)
    static let compactIOS = ElvisLibraryLayoutConfiguration(
        metrics: .compactPhone,
        navigationTitle: "Browse",
        showsInlineFilterPicker: false,
        contentMaxWidth: nil
    )

    static let regularIOS = ElvisLibraryLayoutConfiguration(
        metrics: .regularPad,
        navigationTitle: nil,
        showsInlineFilterPicker: false,
        contentMaxWidth: nil
    )
    #endif

    static let tv = ElvisLibraryLayoutConfiguration(
        metrics: .tv,
        navigationTitle: nil,
        showsInlineFilterPicker: false,
        contentMaxWidth: 1280
    )
}

private extension FilmBrowseFilter {
    var sidebarTitle: String {
        switch self {
        case .allFilms:
            return "All Films"
        case .unwatched:
            return "Unwatched"
        case .watched:
            return "Watched"
        }
    }

    var contentTitle: String {
        sidebarTitle
    }

    var shortTitle: String {
        switch self {
        case .allFilms:
            return "All"
        case .unwatched:
            return "Queue"
        case .watched:
            return "Watched"
        }
    }

    var systemImage: String {
        switch self {
        case .allFilms:
            return "film.stack"
        case .unwatched:
            return "clock"
        case .watched:
            return "checkmark.circle"
        }
    }
}

private struct ElvisLibraryMetrics {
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
    static let compactPhone = ElvisLibraryMetrics(
        horizontalPadding: 12,
        verticalPadding: 16,
        detailPadding: 16,
        sectionSpacing: 16,
        gridMinimumWidth: 158,
        gridSpacing: 12,
        tilePosterWidth: 150,
        tilePosterHeight: 225,
        tileShadowRadius: 16,
        tileShadowYOffset: 10,
        cardPadding: 16,
        cardCornerRadius: 22,
        heroPadding: 16,
        heroCornerRadius: 24,
        heroPosterWidth: 104,
        heroPosterHeight: 156,
        detailPosterWidth: 240,
        detailPosterHeight: 360,
        detailSpacing: 20,
        heroTitleFont: .title2,
        detailTitleFont: .title
    )

    static let regularPad = ElvisLibraryMetrics(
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

    static let tv = ElvisLibraryMetrics(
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

private struct ElvisTabSearchActivationModifier: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 26.0, *) {
            content.tabViewSearchActivation(.searchTabSelection)
        } else {
            content
        }
        #else
        content
        #endif
    }
}
