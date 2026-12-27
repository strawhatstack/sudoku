import SwiftUI
import Combine

struct SudokuGameView: View {
    @ObservedObject var model: SudokuGameViewModel
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SudokuPalette.cream.ignoresSafeArea()
                if let game = model.game {
                    gameContent(game: game, size: proxy.size)
                    if game.isPaused { pauseOverlay }
                } else {
                    ProgressView().tint(SudokuPalette.navy)
                }
            }
        }
        .onReceive(timer) { _ in model.tick() }
        .alert("Return home?", isPresented: $model.showLeaveConfirmation) {
            Button("Keep Playing", role: .cancel) { model.cancelLeaveGame() }
            Button("Go Home") { model.leaveGameForHome() }
        } message: {
            Text("Your puzzle will be saved and the timer will pause.")
        }
    }

    @ViewBuilder private func gameContent(game: SudokuGameState, size: CGSize) -> some View {
        let landscape = size.width > size.height
        VStack(spacing: landscape ? 14 : 10) {
            GameStatusBar(model: model)
            if landscape {
                HStack(alignment: .center, spacing: 22) {
                    SudokuGridView(model: model)
                        .frame(width: min(size.width * 0.60, min(size.height - 150, 680)))
                    GameplayControlPanel(model: model, compact: true)
                        .frame(width: min(310, size.width * 0.27))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical) {
                    VStack(spacing: 14) {
                        SudokuGridView(model: model)
                            .frame(width: min(size.width - 36, min(size.height * 0.61, 680)))
                        GameplayControlPanel(model: model, compact: false)
                            .frame(maxWidth: 470)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 18)
                }
            }
        }
        .padding(.horizontal, landscape ? 26 : 16)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }

    private var pauseOverlay: some View {
        ZStack {
            SudokuPalette.cream.opacity(0.97).ignoresSafeArea()
            VStack(spacing: 15) {
                Image(systemName: "pause.circle.fill").font(.system(size: 48, weight: .light)).foregroundStyle(SudokuPalette.blue)
                Text("Take a breath").font(.system(size: 32, weight: .semibold, design: .serif)).foregroundStyle(SudokuPalette.navy)
                Text("Your puzzle is paused.")
                    .font(.system(size: 16, design: .rounded)).foregroundStyle(SudokuPalette.ink)
                PrimaryActionButton(title: "Resume Game", systemImage: "play.fill") { model.togglePause() }
                    .frame(maxWidth: 250)
                SecondaryActionButton(title: "Home", systemImage: "house.fill") { model.requestHomeFromGame() }
            }
            .padding(32)
        }
        .transition(.opacity)
        .zIndex(2)
    }
}

private struct GameStatusBar: View {
    @ObservedObject var model: SudokuGameViewModel
    private var game: SudokuGameState? { model.game }

    var body: some View {
        HStack(spacing: 10) {
            Button { AudioManager.shared.play(.buttonTap); model.requestHomeFromGame() } label: {
                Image(systemName: "house")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(SudokuPalette.navy)
                    .frame(width: 42, height: 42)
                    .background(SudokuPalette.paper, in: Circle())
                    .overlay(Circle().stroke(SudokuPalette.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Button { AudioManager.shared.play(.buttonTap); model.togglePause() } label: {
                Image(systemName: game?.isPaused == true ? "play.fill" : "pause.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(SudokuPalette.navy, in: Circle())
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 2) {
                Text(game?.puzzle.difficulty.title ?? "Sudoku")
                    .font(.system(size: 18, weight: .semibold, design: .serif)).foregroundStyle(SudokuPalette.navy)
                Text("\(game?.puzzle.rating ?? 0) solver effort")
                    .font(.system(size: 11, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.muted)
            }
            Spacer(minLength: 4)
            StatusChip(icon: "lightbulb.fill", title: "Hints", value: "\(game?.remainingHints ?? 0)/3", tint: SudokuPalette.gold)
            StatusChip(icon: "xmark", title: "Mistakes", value: "\(game?.mistakes ?? 0)/3", tint: SudokuPalette.blush)
            StatusChip(icon: "clock", title: "Time", value: model.formattedTime, tint: SudokuPalette.blue)
        }
        .padding(.horizontal, 3)
        .accessibilityElement(children: .contain)
    }
}

private struct StatusChip: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 10, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.muted)
                Text(value).font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(SudokuPalette.navy)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(SudokuPalette.paper.opacity(0.85), in: RoundedRectangle(cornerRadius: 11))
    }
}

private struct SudokuGridView: View {
    @ObservedObject var model: SudokuGameViewModel
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 9)

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let cell = side / 9
            let selected = model.game?.selectedIndex
            let selectedRow = selected.map { $0 / 9 }
            let selectedColumn = selected.map { $0 % 9 }
            let selectedValue = selected.map { model.game?.values[$0] ?? 0 } ?? 0
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(0..<81, id: \.self) { index in
                    SudokuCellView(
                        index: index,
                        value: model.game?.values[index] ?? 0,
                        notes: model.game?.notes[index] ?? [],
                        isGiven: model.game?.isGiven(index) ?? false,
                        isSelected: selected == index,
                        sharesUnit: selectedRow == index / 9 || selectedColumn == index % 9 || sameBox(selected ?? -1, index),
                        isSameDigit: selectedValue != 0 && model.game?.values[index] == selectedValue,
                        isConflicting: model.conflictingIndices.contains(index)
                    ) {
                        model.selectCell(index)
                    }
                    .frame(width: cell, height: cell)
                }
            }
            .frame(width: side, height: side)
            .overlay {
                GridLines()
                    .stroke(SudokuPalette.navy.opacity(0.85), style: StrokeStyle(lineWidth: 1.05, lineCap: .square))
                    .overlay {
                        GridLines(thick: true).stroke(SudokuPalette.navy, style: StrokeStyle(lineWidth: 2.7, lineCap: .square))
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(SudokuPalette.navy, lineWidth: 2.3))
            .shadow(color: SudokuPalette.navy.opacity(0.1), radius: 8, y: 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel("Sudoku board")
    }

    private func sameBox(_ selected: Int, _ index: Int) -> Bool {
        guard selected >= 0 else { return false }
        return selected / 27 == index / 27 && (selected % 9) / 3 == (index % 9) / 3
    }
}

private struct GridLines: Shape {
    var thick = false
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for line in 0...9 {
            if thick && line % 3 != 0 { continue }
            let coordinate = rect.width * CGFloat(line) / 9
            path.move(to: CGPoint(x: coordinate, y: 0))
            path.addLine(to: CGPoint(x: coordinate, y: rect.height))
            path.move(to: CGPoint(x: 0, y: coordinate))
            path.addLine(to: CGPoint(x: rect.width, y: coordinate))
        }
        return path
    }
}

private struct SudokuCellView: View {
    let index: Int
    let value: Int
    let notes: Set<Int>
    let isGiven: Bool
    let isSelected: Bool
    let sharesUnit: Bool
    let isSameDigit: Bool
    let isConflicting: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                background
                if value != 0 {
                    Text("\(value)")
                        .font(.system(size: 29, weight: isGiven ? .semibold : .medium, design: .rounded))
                        .foregroundStyle(isGiven ? SudokuPalette.navy : SudokuPalette.blue)
                        .minimumScaleFactor(0.65)
                } else if !notes.isEmpty {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 0) {
                        ForEach(1...9, id: \.self) { note in
                            Text(notes.contains(note) ? "\(note)" : " ")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(SudokuPalette.blue)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .padding(1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if isSelected {
                    Rectangle().stroke(SudokuPalette.blue, lineWidth: 2.2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isConflicting { return SudokuPalette.paleBlush }
        if isSelected { return SudokuPalette.blue.opacity(0.24) }
        if isSameDigit && value != 0 { return SudokuPalette.blue.opacity(0.18) }
        if sharesUnit { return SudokuPalette.paleBlue.opacity(0.85) }
        return SudokuPalette.paper.opacity(0.9)
    }

    private var accessibilityText: String {
        let position = "row \(index / 9 + 1), column \(index % 9 + 1)"
        if value == 0 { return "\(position), empty cell\(notes.isEmpty ? "" : ", notes \(notes.sorted().map(String.init).joined(separator: ", "))")" }
        return "\(position), \(isGiven ? "given" : "entered") \(value)\(isConflicting ? ", conflict" : "")"
    }
}

private struct GameplayControlPanel: View {
    @ObservedObject var model: SudokuGameViewModel
    let compact: Bool
    private let numbers = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(spacing: 13) {
            HStack(spacing: 6) {
                UtilityButton(title: "Undo", icon: "arrow.uturn.backward", enabled: !(model.game?.undoStack.isEmpty ?? true)) { model.undo() }
                UtilityButton(title: "Erase", icon: "eraser", enabled: selectedIsEditable) { model.eraseSelectedCell() }
                UtilityButton(title: model.notesMode ? "Notes On" : "Notes", icon: "pencil.tip.crop.circle", selected: model.notesMode, enabled: true) { model.toggleNotesMode() }
                UtilityButton(title: "Hint", icon: "lightbulb", badge: "\(model.game?.remainingHints ?? 0)", enabled: (model.game?.remainingHints ?? 0) > 0) { model.useHint() }
            }
            if model.notesMode || selectedHasNotes {
                Button { model.clearSelectedNotes() } label: {
                    Label("Clear selected notes", systemImage: "xmark.circle")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(SudokuPalette.muted)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(SudokuPalette.paper, in: Capsule())
                        .overlay(Capsule().stroke(SudokuPalette.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(!selectedHasNotes)
            }
            LazyVGrid(columns: numbers, spacing: 8) {
                ForEach(1...9, id: \.self) { digit in
                    let remaining = model.countRemaining(digit)
                    Button { model.enter(digit) } label: {
                        VStack(spacing: 0) {
                            Text("\(digit)")
                                .font(.system(size: compact ? 25 : 23, weight: .semibold, design: .rounded))
                                .foregroundStyle(remaining == 0 ? SudokuPalette.muted.opacity(0.55) : SudokuPalette.navy)
                            Text("\(remaining) left")
                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                .foregroundStyle(SudokuPalette.muted)
                        }
                        .frame(maxWidth: .infinity).frame(height: compact ? 55 : 50)
                        .background(SudokuPalette.paper.opacity(0.92), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SudokuPalette.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(remaining == 0 || model.game?.selectedIndex == nil)
                    .accessibilityLabel("Enter \(digit), \(remaining) remaining")
                }
            }
            HStack(spacing: 10) {
                Circle().fill(SudokuPalette.navy).frame(width: 9, height: 9)
                Text("Given").foregroundStyle(SudokuPalette.muted)
                Circle().fill(SudokuPalette.blue).frame(width: 9, height: 9)
                Text("Your entry").foregroundStyle(SudokuPalette.muted)
                Circle().fill(SudokuPalette.blush).frame(width: 9, height: 9)
                Text("Conflict").foregroundStyle(SudokuPalette.muted)
            }
            .font(.system(size: 11, weight: .medium, design: .rounded))
            .frame(maxWidth: .infinity)
        }
        .padding(compact ? 16 : 12)
        .background(SudokuPalette.paper.opacity(0.72), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(SudokuPalette.line.opacity(0.75), lineWidth: 1))
    }

    private var selectedIsEditable: Bool {
        guard let game = model.game, let index = game.selectedIndex else { return false }
        return !game.isGiven(index) && (game.values[index] != 0 || !game.notes[index].isEmpty)
    }
    private var selectedHasNotes: Bool {
        guard let game = model.game, let index = game.selectedIndex else { return false }
        return !game.notes[index].isEmpty
    }
}

private struct UtilityButton: View {
    let title: String
    let icon: String
    var selected = false
    var badge: String? = nil
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(selected ? Color.white : SudokuPalette.navy)
                    if let badge {
                        Text(badge).font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(SudokuPalette.navy)
                            .offset(x: 9, y: -8)
                    }
                }
                Text(title).font(.system(size: 10, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75)
                    .foregroundStyle(selected ? Color.white : SudokuPalette.ink)
            }
            .frame(maxWidth: .infinity).frame(height: 53)
            .background(selected ? SudokuPalette.navy : SudokuPalette.cream, in: RoundedRectangle(cornerRadius: 11))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(selected ? SudokuPalette.navy : SudokuPalette.line, lineWidth: 1))
            .opacity(enabled ? 1 : 0.48)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(title)
    }
}
