# 🎋 Sudoku

**A timeless puzzle. A peaceful experience.**

A beautifully designed Sudoku game for iPad, built with SwiftUI. Combining classic number puzzles with a Japanese-inspired aesthetic, calming background music, and an intuitive interface.

<p align="center">
  <img src="SudokuGame/Assets.xcassets/AppIcon.appiconset/SudokuAppIcon.png" width="140" alt="Sudoku App Icon" />
</p>

## 🌸 Screenshots

*Coming soon.*

## ✨ Features

- **Classic Sudoku** — enjoy the timeless 9 × 9 number puzzle.
- **Japanese-inspired design** — a peaceful visual experience with custom landscape artwork.
- **Intelligent puzzle engine** — dedicated Sudoku game logic.
- **Hints** — get assistance when you're stuck.
- **Undo and erase** — revisit your moves and correct mistakes.
- **Entry feedback** — audio feedback for correct and incorrect entries.
- **Background music** — a relaxing Japanese garden-inspired soundtrack.
- **Sound effects** — audio feedback for gameplay interactions.
- **Audio settings** — customize your listening experience.
- **Local persistence** — locally stored game data.
- **Result screens** — dedicated end-of-game experiences.
- **Offline gameplay** — enjoy Sudoku without relying on an online puzzle service.

## 🛠️ Built With

| Technology | Purpose |
|---|---|
| Swift | Core application logic |
| SwiftUI | Native user interface |
| AVFoundation | Music and sound effects |
| Python | Audio asset generation |
| Xcode | Application development |

## 🧩 Architecture

The application separates puzzle logic, game state, presentation, persistence, and audio management for a clean and maintainable codebase.

```text
sudoku/
├── SudokuGame/
│   ├── Assets.xcassets/
│   ├── Resources/
│   │   └── Audio/
│   ├── SudokuEngine.swift
│   ├── SudokuModels.swift
│   ├── SudokuGameViewModel.swift
│   ├── SudokuPersistence.swift
│   ├── SudokuDesignSystem.swift
│   ├── SudokuGameplayViews.swift
│   ├── SudokuResultViews.swift
│   ├── HomeAndNavigationViews.swift
│   ├── AudioManager.swift
│   └── ...
├── SudokuGame.xcodeproj/
├── Tools/
│   └── generate_audio_assets.py
└── README.md
```

## 🚀 Getting Started

Clone the repository:

```bash
git clone https://github.com/strawhatstack/sudoku.git
cd sudoku
```

Open the Xcode project:

```bash
open SudokuGame.xcodeproj
```

Select an iPad simulator or a connected iPad, then build and run the application.

## 🎵 Audio

The application includes bundled background music and nine gameplay sound effects.

The audio generation script is available in the `Tools` directory.

## 👨‍💻 Developer

**Ekansh Gupta**

GitHub: [@strawhatstack](https://github.com/strawhatstack)

## 🎮 More Games

Explore my other native iPad games:

- [Hangman](https://github.com/strawhatstack/hangman)
- [Classic Solitaire](https://github.com/strawhatstack/solitaire)

---

<p align="center">
  Find your focus. Enjoy the puzzle. 🌸
</p>
