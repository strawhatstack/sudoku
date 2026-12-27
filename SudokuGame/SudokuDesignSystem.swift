import SwiftUI

enum SudokuPalette {
    static let cream = Color(red: 0xFD / 255, green: 0xF8 / 255, blue: 0xF0 / 255)
    static let paper = Color(red: 1.0, green: 0.99, blue: 0.96)
    static let navy = Color(red: 0x0B / 255, green: 0x2D / 255, blue: 0x5B / 255)
    static let blue = Color(red: 0x4A / 255, green: 0x90 / 255, blue: 0xE2 / 255)
    static let paleBlue = Color(red: 0xE5 / 255, green: 0xF0 / 255, blue: 0xFA / 255)
    static let blush = Color(red: 0xF8 / 255, green: 0xB4 / 255, blue: 0xB8 / 255)
    static let paleBlush = Color(red: 1.0, green: 0.91, blue: 0.91)
    static let gold = Color(red: 0xF4 / 255, green: 0xB4 / 255, blue: 0x00 / 255)
    static let ink = Color(red: 0x31 / 255, green: 0x3E / 255, blue: 0x51 / 255)
    static let muted = Color(red: 0x77 / 255, green: 0x82 / 255, blue: 0x8E / 255)
    static let line = Color(red: 0xD8 / 255, green: 0xD1 / 255, blue: 0xC5 / 255)
}

struct ScenicBackdrop: View {
    var imageOpacity: Double = 0.72
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SudokuPalette.cream
                Image("MainLandscape")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .opacity(imageOpacity)
                LinearGradient(colors: [SudokuPalette.cream.opacity(0.06), SudokuPalette.cream.opacity(0.13), SudokuPalette.cream.opacity(0.36)], startPoint: .top, endPoint: .bottom)
            }
            .ignoresSafeArea()
        }
        .accessibilityHidden(true)
    }
}

struct SakuraCorner: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topTrailing) {
                Path { path in
                    path.move(to: CGPoint(x: proxy.size.width * 0.18, y: 4))
                    path.addQuadCurve(to: CGPoint(x: proxy.size.width, y: proxy.size.height * 0.62), control: CGPoint(x: proxy.size.width * 0.45, y: proxy.size.height * 0.08))
                }
                .stroke(SudokuPalette.navy.opacity(0.27), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                blossom(at: CGPoint(x: proxy.size.width * 0.42, y: proxy.size.height * 0.18), scale: 0.8)
                blossom(at: CGPoint(x: proxy.size.width * 0.72, y: proxy.size.height * 0.34), scale: 0.62)
                blossom(at: CGPoint(x: proxy.size.width * 0.91, y: proxy.size.height * 0.63), scale: 0.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func blossom(at point: CGPoint, scale: CGFloat) -> some View {
        ZStack {
            ForEach(0..<5, id: \.self) { petal in
                Ellipse()
                    .fill(SudokuPalette.blush.opacity(0.77))
                    .frame(width: 12 * scale, height: 19 * scale)
                    .offset(y: -8 * scale)
                    .rotationEffect(.degrees(Double(petal) * 72))
            }
            Circle().fill(SudokuPalette.gold.opacity(0.76)).frame(width: 5 * scale, height: 5 * scale)
        }
        .position(point)
    }
}

struct PrimaryActionButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button {
            AudioManager.shared.play(.buttonTap)
            action()
        } label: {
            HStack(spacing: 10) {
                if let systemImage { Image(systemName: systemImage).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(.system(size: 18, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(isDisabled ? SudokuPalette.muted.opacity(0.42) : SudokuPalette.navy, in: Capsule())
            .shadow(color: SudokuPalette.navy.opacity(isDisabled ? 0 : 0.17), radius: 9, y: 4)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}

struct SecondaryActionButton: View {
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button {
            AudioManager.shared.play(.buttonTap)
            action()
        } label: {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(SudokuPalette.navy)
            .padding(.horizontal, 20)
            .frame(height: 46)
            .background(SudokuPalette.paper.opacity(0.88), in: Capsule())
            .overlay(Capsule().stroke(SudokuPalette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct AppMark: View {
    private let digits = [5, 3, 7, 6, 1, 9, 8, 4, 2]
    private let columns = Array(repeating: GridItem(.fixed(31), spacing: 0), count: 3)
    var body: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            ForEach(0..<9, id: \.self) { index in
                Text("\(digits[index])")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(SudokuPalette.navy)
                    .frame(width: 31, height: 31)
                    .overlay(Rectangle().stroke(SudokuPalette.navy.opacity(0.62), lineWidth: 0.8))
            }
        }
        .frame(width: 93, height: 93)
        .padding(5)
        .background(SudokuPalette.paper, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SudokuPalette.navy, lineWidth: 2.5))
        .shadow(color: SudokuPalette.navy.opacity(0.12), radius: 8, y: 4)
        .accessibilityLabel("Sudoku app mark")
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(spacing: 7) {
            Text(title)
                .font(.system(size: 36, weight: .semibold, design: .serif))
                .foregroundStyle(SudokuPalette.navy)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundStyle(SudokuPalette.ink)
            }
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    var icon: String? = nil
    var accent: Color = SudokuPalette.navy
    var body: some View {
        VStack(spacing: 7) {
            if let icon { Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(accent) }
            Text(value).font(.system(size: 23, weight: .semibold, design: .serif)).foregroundStyle(accent).lineLimit(1).minimumScaleFactor(0.75)
            Text(title).font(.system(size: 12, weight: .medium, design: .rounded)).foregroundStyle(SudokuPalette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .background(SudokuPalette.paper.opacity(0.83), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(SudokuPalette.line.opacity(0.8), lineWidth: 1))
    }
}
