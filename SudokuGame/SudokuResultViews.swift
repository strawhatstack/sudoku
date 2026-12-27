import SwiftUI

struct VictoryView: View {
    @ObservedObject var model: SudokuGameViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var summary: SudokuGameSummary? { model.result }
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ScenicBackdrop(imageOpacity: 0.45)
                VStack(spacing: proxy.size.height < 700 ? 8 : 14) {
                    ZStack {
                        if model.celebrationVisible && !reduceMotion { ConfettiSprinkles() }
                        TrophyIllustration().frame(width: 100, height: 112)
                    }
                    Text("Congratulations!")
                        .font(.system(size: proxy.size.height < 700 ? 38 : 46, weight: .bold, design: .serif))
                        .foregroundStyle(SudokuPalette.navy)
                    Text("You solved the Sudoku puzzle.")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(SudokuPalette.ink)
                    HStack(spacing: 9) {
                        MetricCard(title: "Time", value: SudokuGameViewModel.formatTime(summary?.duration ?? 0), icon: "clock")
                        MetricCard(title: "Difficulty", value: summary?.difficulty.title ?? "—", icon: "chart.bar.fill")
                        MetricCard(title: "Hints used", value: "\(summary?.hintsUsed ?? 0) of 3", icon: "lightbulb.fill", accent: SudokuPalette.gold)
                    }
                    .frame(maxWidth: 610)
                    if model.isNewBestTime {
                        Label("A new personal best!", systemImage: "star.fill")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color(red: 0.62, green: 0.43, blue: 0.05))
                            .padding(.vertical, 7).padding(.horizontal, 14)
                            .background(SudokuPalette.gold.opacity(0.14), in: Capsule())
                    }
                    HStack(spacing: 12) {
                        SecondaryActionButton(title: "Play Again", systemImage: "arrow.clockwise") { model.playAgain() }
                        PrimaryActionButton(title: "Home", systemImage: "house.fill") { model.backToHome() }
                            .frame(maxWidth: 220)
                    }
                    .frame(maxWidth: 470)
                    Text("Mistakes: \(summary?.mistakes ?? 0)  ·  Sudoku, offline edition")
                        .font(.system(size: 12, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.muted)
                }
                .padding(.horizontal, 28).padding(.vertical, 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.55).delay(0.1)) { model.celebrationVisible = true }
        }
    }
}

private struct TrophyIllustration: View {
    var body: some View {
        ZStack {
            Circle().fill(SudokuPalette.gold.opacity(0.13)).frame(width: 92, height: 92).offset(y: 2)
            HStack(spacing: 42) {
                Image(systemName: "laurel.leading").font(.system(size: 49, weight: .light)).foregroundStyle(SudokuPalette.gold.opacity(0.85))
                Image(systemName: "laurel.trailing").font(.system(size: 49, weight: .light)).foregroundStyle(SudokuPalette.gold.opacity(0.85))
            }.offset(y: 8)
            VStack(spacing: 0) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(LinearGradient(colors: [Color(red: 1, green: 0.82, blue: 0.22), SudokuPalette.gold, Color(red: 0.86, green: 0.53, blue: 0.02)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 48, height: 35)
                    HStack(spacing: 30) {
                        Circle().trim(from: 0.08, to: 0.92).stroke(SudokuPalette.gold, lineWidth: 6).frame(width: 16, height: 22)
                        Circle().trim(from: 0.08, to: 0.92).stroke(SudokuPalette.gold, lineWidth: 6).frame(width: 16, height: 22)
                    }
                    Image(systemName: "star.fill").font(.system(size: 14)).foregroundStyle(.white.opacity(0.9))
                }
                Rectangle().fill(SudokuPalette.gold).frame(width: 10, height: 11)
                RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.45, green: 0.29, blue: 0.13)).frame(width: 35, height: 7)
                RoundedRectangle(cornerRadius: 4).fill(Color(red: 0.45, green: 0.29, blue: 0.13)).frame(width: 45, height: 8)
            }
            .shadow(color: SudokuPalette.gold.opacity(0.22), radius: 8, y: 3)
        }
        .accessibilityLabel("Golden trophy")
    }
}

private struct ConfettiSprinkles: View {
    private let pieces: [(CGFloat, CGFloat, Color, CGFloat)] = [
        (-48, -32, SudokuPalette.blue, 7), (-26, -48, SudokuPalette.gold, 5), (32, -42, SudokuPalette.blush, 6), (54, -18, SudokuPalette.blue, 5), (-57, 8, SudokuPalette.gold, 5), (46, 25, SudokuPalette.blush, 7), (-35, 39, SudokuPalette.blue, 5), (24, 47, SudokuPalette.gold, 6)
    ]
    var body: some View {
        ForEach(pieces.indices, id: \.self) { index in
            let item = pieces[index]
            RoundedRectangle(cornerRadius: 2).fill(item.2).frame(width: item.3, height: item.3 * 1.7)
                .rotationEffect(.degrees(Double(item.0)))
                .offset(x: item.0, y: item.1)
        }
    }
}

struct GameOverView: View {
    @ObservedObject var model: SudokuGameViewModel
    private var summary: SudokuGameSummary? { model.result }
    private var solution: [Int] { model.resultPuzzle?.solution ?? Array(repeating: 0, count: 81) }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ScenicBackdrop(imageOpacity: 0.35)
                if proxy.size.width > proxy.size.height {
                    HStack(spacing: 34) {
                        VStack(spacing: 10) { mascot; message }
                            .frame(maxWidth: 470)
                        let side = min(proxy.size.height * 0.67, 460)
                        SolutionBoard(values: solution).frame(width: side, height: side)
                    }
                    .padding(.horizontal, 30).padding(.vertical, 24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        let side = min(proxy.size.width - 64, min(proxy.size.height * 0.37, 420))
                        VStack(spacing: 15) {
                            mascot
                            message
                            SolutionBoard(values: solution).frame(width: side, height: side)
                        }
                        .padding(.horizontal, 24).padding(.vertical, 18)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    @ViewBuilder private var message: some View {
        VStack(spacing: 13) {
            Text("Game Over")
                .font(.system(size: 42, weight: .bold, design: .serif)).foregroundStyle(SudokuPalette.navy)
            Text("Three mistakes this time. Take a look at the completed solution.")
                .font(.system(size: 16, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.ink)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 400)
            HStack(spacing: 8) {
                MetricCard(title: "Difficulty", value: summary?.difficulty.title ?? "—")
                MetricCard(title: "Time", value: SudokuGameViewModel.formatTime(summary?.duration ?? 0))
            }
            .frame(maxWidth: 390)
            HStack(spacing: 12) {
                PrimaryActionButton(title: "Try Again", systemImage: "arrow.clockwise") { model.playAgain() }
                    .frame(maxWidth: 210)
                SecondaryActionButton(title: "Home", systemImage: "house.fill") { model.backToHome() }
            }
            .frame(maxWidth: 440)
            Text("Correct solution").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(SudokuPalette.muted)
        }
        .frame(maxWidth: 480)
        .padding(18)
        .background(SudokuPalette.cream.opacity(0.84), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(SudokuPalette.line.opacity(0.65), lineWidth: 1))
    }

    private var mascot: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { index in
                    Text(["5", "3", "7"][index]).font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(SudokuPalette.navy)
                        .frame(width: 31, height: 30).background(SudokuPalette.paper).overlay(Rectangle().stroke(SudokuPalette.navy.opacity(0.55), lineWidth: 1))
                }
            }
            HStack(spacing: 12) {
                Circle().fill(SudokuPalette.navy).frame(width: 5, height: 5)
                Circle().fill(SudokuPalette.navy).frame(width: 5, height: 5)
            }.padding(.top, 5)
            Capsule().fill(SudokuPalette.navy.opacity(0.8)).frame(width: 12, height: 3).rotationEffect(.degrees(180)).padding(.top, 5)
        }
        .padding(9)
        .background(SudokuPalette.paper, in: RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(SudokuPalette.navy, lineWidth: 2))
        .rotationEffect(.degrees(-4))
        .accessibilityLabel("A little Sudoku board mascot")
    }
}

private struct SolutionBoard: View {
    let values: [Int]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 9)
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let cell = side / 9
            ZStack {
                LazyVGrid(columns: columns, spacing: 0) {
                    ForEach(0..<81, id: \.self) { index in
                        Text(index < values.count ? "\(values[index])" : "")
                            .font(.system(size: min(19, cell * 0.34), weight: .medium, design: .rounded))
                            .foregroundStyle(SudokuPalette.navy)
                            .frame(width: cell, height: cell)
                            .background(SudokuPalette.paper.opacity(0.96))
                            .overlay(Rectangle().stroke(SudokuPalette.line.opacity(0.75), lineWidth: 0.45))
                    }
                }
                .frame(width: side, height: side)
                SolutionGridLines().stroke(SudokuPalette.navy, style: StrokeStyle(lineWidth: 1.7, lineCap: .square))
            }
            .frame(width: side, height: side)
            .overlay(Rectangle().stroke(SudokuPalette.navy, lineWidth: 2))
            .background(SudokuPalette.paper)
            .shadow(color: SudokuPalette.navy.opacity(0.13), radius: 8, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityLabel("Completed Sudoku solution")
    }
}

private struct SolutionGridLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for line in 0...9 where line % 3 == 0 {
            let x = rect.width * CGFloat(line) / 9
            let y = rect.height * CGFloat(line) / 9
            path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: rect.height))
            path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return path
    }
}
