import SwiftUI

struct HomeView: View {
    @ObservedObject var model: SudokuGameViewModel

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ScenicBackdrop(imageOpacity: 0.96)
                VStack(spacing: 18) {
                    AppMark()
                        .scaleEffect(proxy.size.height < 700 ? 0.78 : 1)
                    VStack(spacing: 3) {
                        Text("Sudoku")
                            .font(.system(size: proxy.size.height < 700 ? 56 : 68, weight: .bold, design: .serif))
                            .foregroundStyle(SudokuPalette.navy)
                        Text("Relax  ·  Focus  ·  Solve")
                            .font(.system(size: 19, weight: .medium, design: .rounded))
                            .foregroundStyle(SudokuPalette.ink)
                    }
                    VStack(spacing: 12) {
                        if model.hasSavedGame {
                            PrimaryActionButton(title: "Continue Game", systemImage: "play.fill") { model.continueGame() }
                        }
                        PrimaryActionButton(title: "New Game", systemImage: "plus") { model.requestNewGame() }
                        HStack(spacing: 12) {
                            SecondaryActionButton(title: "Statistics", systemImage: "chart.bar.fill") { model.screen = .statistics }
                            SecondaryActionButton(title: "Settings", systemImage: "gearshape.fill") { model.screen = .settings }
                        }
                    }
                    .frame(maxWidth: 390)
                    Text("A quiet moment, one square at a time.")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(SudokuPalette.ink.opacity(0.77))
                        .padding(.top, 3)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
                SakuraCorner().frame(width: min(proxy.size.width * 0.27, 230), height: min(proxy.size.height * 0.22, 160)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(.top, 18).padding(.trailing, 20)
            }
        }
        .alert("Start a new puzzle?", isPresented: $model.showReplaceConfirmation) {
            Button("Keep Current Game", role: .cancel) { model.cancelReplaceGame() }
            Button("Choose Difficulty", role: .destructive) { model.confirmReplaceGame() }
        } message: {
            Text("Your saved puzzle will be replaced by a new one.")
        }
    }
}

struct DifficultySelectionView: View {
    @ObservedObject var model: SudokuGameViewModel

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                SudokuPalette.cream.ignoresSafeArea()
                SakuraCorner().frame(width: min(220, proxy.size.width * 0.27), height: 135).padding(.top, 12).padding(.trailing, 16)
                VStack(spacing: proxy.size.height < 650 ? 13 : 22) {
                    HStack {
                        Button { AudioManager.shared.play(.buttonTap); model.screen = .home } label: {
                            Label("Back", systemImage: "chevron.left")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(SudokuPalette.navy)
                        }.buttonStyle(.plain)
                        Spacer()
                    }
                    SectionTitle(title: "Choose Difficulty", subtitle: "Every puzzle is checked for a single solution.")
                    if proxy.size.width > 760 {
                        HStack(spacing: 14) { difficultyCards }
                    } else {
                        VStack(spacing: 9) { difficultyCards }
                    }
                    HStack(spacing: 12) {
                        Rectangle().fill(SudokuPalette.line).frame(height: 1)
                        Text("Clue count is a guide; solver effort shapes each level.")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(SudokuPalette.muted)
                            .fixedSize(horizontal: true, vertical: false)
                        Rectangle().fill(SudokuPalette.line).frame(height: 1)
                    }
                    .padding(.horizontal, proxy.size.width > 760 ? 40 : 8)
                    PrimaryActionButton(title: model.isGenerating ? "Preparing your puzzle…" : "Start Game", systemImage: model.isGenerating ? nil : "play.fill", isDisabled: model.isGenerating) {
                        model.startSelectedDifficulty()
                    }
                    .frame(maxWidth: 320)
                    if model.isGenerating { ProgressView().tint(SudokuPalette.navy) }
                }
                .padding(.horizontal, max(25, min(proxy.size.width * 0.07, 95)))
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    @ViewBuilder private var difficultyCards: some View {
        ForEach(SudokuDifficulty.allCases) { difficulty in
            DifficultyCard(difficulty: difficulty, isSelected: model.selectedDifficulty == difficulty) {
                model.selectedDifficulty = difficulty
            }
        }
    }
}

private struct DifficultyCard: View {
    let difficulty: SudokuDifficulty
    let isSelected: Bool
    let action: () -> Void

    private var bars: Int { SudokuDifficulty.allCases.firstIndex(of: difficulty).map { $0 + 1 } ?? 1 }
    var body: some View {
        Button {
            if !isSelected { AudioManager.shared.play(.buttonTap) }
            action()
        } label: {
            VStack(spacing: 9) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(index < bars ? (isSelected ? SudokuPalette.blue : SudokuPalette.navy.opacity(0.7)) : SudokuPalette.line)
                            .frame(width: 8, height: CGFloat(10 + index * 5))
                    }
                }
                Text(difficulty.title)
                    .font(.system(size: 21, weight: .semibold, design: .serif))
                    .foregroundStyle(SudokuPalette.navy)
                Text(difficulty.subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(SudokuPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text("\(difficulty.emptyRange.lowerBound)–\(difficulty.emptyRange.upperBound) empty")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(SudokuPalette.muted)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 132)
            .background(isSelected ? SudokuPalette.paleBlue.opacity(0.9) : SudokuPalette.paper.opacity(0.83), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(isSelected ? SudokuPalette.blue : SudokuPalette.line, lineWidth: isSelected ? 2 : 1))
            .shadow(color: isSelected ? SudokuPalette.blue.opacity(0.1) : .clear, radius: 7, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(difficulty.title), \(difficulty.subtitle), \(difficulty.emptyRange.lowerBound) to \(difficulty.emptyRange.upperBound) empty cells")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct StatisticsView: View {
    @ObservedObject var model: SudokuGameViewModel

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                SudokuPalette.cream.ignoresSafeArea()
                SakuraCorner().frame(width: 195, height: 125).padding(.top, 8).padding(.trailing, 16)
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            MetricCard(title: "Games played", value: "\(model.statistics.gamesPlayed)", icon: "square.grid.3x3.fill")
                            MetricCard(title: "Wins", value: "\(model.statistics.wins)", icon: "checkmark.circle.fill", accent: SudokuPalette.blue)
                            MetricCard(title: "Losses", value: "\(model.statistics.losses)", icon: "xmark.circle.fill", accent: SudokuPalette.blush)
                            MetricCard(title: "Win rate", value: model.statistics.gamesPlayed == 0 ? "—" : "\(Int(model.statistics.winRate * 100))%", icon: "chart.pie.fill")
                            MetricCard(title: "Time played", value: Self.totalTime(model.statistics.totalPlaySeconds), icon: "clock.fill")
                        }
                        group(title: "Best times") {
                            VStack(spacing: 0) {
                                ForEach(SudokuDifficulty.allCases) { difficulty in
                                    HStack {
                                        Text(difficulty.title).foregroundStyle(SudokuPalette.ink)
                                        Spacer()
                                        Text(model.statistics.bestTime(for: difficulty).map(SudokuGameViewModel.formatTime) ?? "Not yet set")
                                            .foregroundStyle(SudokuPalette.navy).fontWeight(.semibold)
                                    }
                                    .font(.system(size: 16, design: .rounded))
                                    .padding(.vertical, 10)
                                    if difficulty != SudokuDifficulty.allCases.last { Divider().overlay(SudokuPalette.line.opacity(0.55)) }
                                }
                            }
                        }
                        group(title: "Recent games") {
                            if model.statistics.recentResults.isEmpty {
                                Text("Your completed games will appear here.")
                                    .font(.system(size: 15, design: .rounded)).foregroundStyle(SudokuPalette.muted).padding(.vertical, 7)
                            } else {
                                VStack(spacing: 0) {
                                    ForEach(model.statistics.recentResults) { item in
                                        HStack(spacing: 12) {
                                            Image(systemName: item.won ? "checkmark.circle.fill" : "xmark.circle.fill")
                                                .foregroundStyle(item.won ? SudokuPalette.blue : SudokuPalette.blush)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text("\(item.difficulty.title) · \(item.won ? "Solved" : "Game over")")
                                                    .font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(SudokuPalette.navy)
                                                Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                                    .font(.system(size: 12, design: .rounded)).foregroundStyle(SudokuPalette.muted)
                                            }
                                            Spacer()
                                            Text(SudokuGameViewModel.formatTime(item.duration)).font(.system(size: 15, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.ink)
                                        }
                                        .padding(.vertical, 10)
                                        if item.id != model.statistics.recentResults.last?.id { Divider().overlay(SudokuPalette.line.opacity(0.55)) }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, max(24, min(proxy.size.width * 0.1, 140)))
                    .padding(.vertical, 18)
                    .frame(maxWidth: 940)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Button { AudioManager.shared.play(.buttonTap); model.backToHome() } label: { Label("Home", systemImage: "chevron.left").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundStyle(SudokuPalette.navy) }.buttonStyle(.plain)
            Spacer()
            SectionTitle(title: "Statistics")
            Spacer()
            Color.clear.frame(width: 55, height: 24)
        }
    }

    private func group<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.system(size: 21, weight: .semibold, design: .serif)).foregroundStyle(SudokuPalette.navy)
            content()
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(SudokuPalette.paper.opacity(0.9), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(SudokuPalette.line.opacity(0.75), lineWidth: 1))
        }
    }

    private static func totalTime(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }
}

struct SettingsView: View {
    @ObservedObject var model: SudokuGameViewModel

    var body: some View {
        ZStack(alignment: .topTrailing) {
            SudokuPalette.cream.ignoresSafeArea()
            SakuraCorner().frame(width: 190, height: 125).padding(.top, 10).padding(.trailing, 16)
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Button {
                            AudioManager.shared.play(.buttonTap)
                            model.backToHome()
                        } label: {
                            Label("Home", systemImage: "chevron.left")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundStyle(SudokuPalette.navy)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        SectionTitle(title: "Settings")
                        Spacer()
                        Color.clear.frame(width: 55, height: 24)
                    }
                    AudioSettingsSection()
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Your progress").font(.system(size: 22, weight: .semibold, design: .serif)).foregroundStyle(SudokuPalette.navy)
                        Text("Resetting statistics clears your totals, best times, and recent results. Your saved puzzle will stay available.")
                            .font(.system(size: 15, design: .rounded)).foregroundStyle(SudokuPalette.ink).fixedSize(horizontal: false, vertical: true)
                        Button {
                            AudioManager.shared.play(.buttonTap)
                            model.showResetConfirmation = true
                        } label: {
                            Label("Reset Statistics", systemImage: "arrow.counterclockwise")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(red: 0.66, green: 0.20, blue: 0.22))
                                .padding(.horizontal, 18).frame(height: 48)
                                .background(SudokuPalette.paleBlush.opacity(0.65), in: Capsule())
                                .overlay(Capsule().stroke(SudokuPalette.blush.opacity(0.7), lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                    .padding(22)
                    .frame(maxWidth: 560, alignment: .leading)
                    .background(SudokuPalette.paper, in: RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(SudokuPalette.line, lineWidth: 1))
                    Text("Sudoku · Offline edition").font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.muted).padding(.vertical, 8)
                }
                .padding(.horizontal, 24).padding(.top, 22).padding(.bottom, 20)
                .frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
        }
        .alert("Reset your statistics?", isPresented: $model.showResetConfirmation) {
            Button("Cancel", role: .cancel) { model.showResetConfirmation = false }
            Button("Reset", role: .destructive) { model.resetStatistics() }
        } message: { Text("This clears all recorded games and best times. This action cannot be undone.") }
    }
}
