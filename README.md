<div align="center">

<img src="./docs/assets/images/pokeball-logo.svg" alt="PokéForge Logo" width="60" />

# PokéForge Mobile

**Clean, fast Flutter Pokédex, Featured Doubles Meta Hub & Competitive Pokémon Team Builder.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev/)
[![Material 3](https://img.shields.io/badge/Material_3-Light_%26_Dark-6750A4?style=for-the-badge&logo=materialdesign&logoColor=white)](https://m3.material.io/)
[![Firebase Auth](https://img.shields.io/badge/Firebase_%2B_Google_Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com/)
[![Android](https://img.shields.io/badge/Android-APK-3DDC84?style=for-the-badge&logo=android&logoColor=black)](https://developer.android.com/)

<p align="center">
  <a href="https://github.com/qckhanh195/pokeforge_server">Backend Server</a> •
  <a href="https://pokeforge-server.onrender.com/api/v1/health">Live API</a> •
  <a href="https://qckhanh195.github.io/pokeforge_server/">Admin Portal</a> •
  <a href="https://qckhanh195.github.io/pokeforge_server/privacy-policy.html">Privacy Policy</a>
</p>

<br />

<!-- Visual Competitive Pokémon Showcase -->
<p align="center">
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/727.png" width="76" alt="Incineroar" />
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/1000.png" width="76" alt="Gholdengo" />
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/812.png" width="76" alt="Rillaboom" />
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/445.png" width="76" alt="Garchomp" />
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/987.png" width="76" alt="Flutter Mane" />
  <img src="https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/149.png" width="76" alt="Dragonite" />
</p>

</div>

---

## 📱 App Preview

<div align="center">
  <img src="./docs/assets/images/phone-featured-teams.png" alt="PokéForge Featured Doubles Teams UI" width="280" />
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="./docs/assets/images/phone-pokedex-catalog.png" alt="PokéForge Pokédex Catalog UI" width="280" />
</div>

---

## ✨ Overview

**PokéForge Mobile** is the official Flutter client for [PokéForge Server](https://github.com/qckhanh195/pokeforge_server). Built with Material 3 (Light Mode by default, with full Dark Mode support), it delivers a fast competitive Pokémon toolkit for Android & Web trainers.

| Feature | Description |
| :--- | :--- |
| 🏆 **Featured Doubles Meta Hub** | Browse curated Doubles teams with rental codes, win rates, archetypes, and 1-tap **Clone** to Team Builder. |
| 📖 **Pokédex & Skills Explorer** | Search & filter Pokémon by type, BST, or favorites; inspect Base Stats, type matchups, evolution chains, Abilities, and STAB learnable moves. |
| 🛠️ **Competitive Team Builder** | Build 6-slot teams with EV sliders (step 4, max 252/stat & 510 total), IV toggles, Natures, Tera Types, Held Items, 4-Move picker, and **Showdown Import/Export**. |
| 📊 **Live Team Analysis** | Automatic defensive weakness/resistance table, offensive type coverage across 18 types, stat distribution chart (`fl_chart`), and smart Pokémon suggestions. |
| 🔎 **Type Chart & Reference Hub** | Interactive 1–2 type defensive/offensive calculator, full 18 × 18 Type Matrix, plus searchable Moves, Items, Abilities, and Natures catalogs. |
| 🔐 **Firebase & Google Sign-In** | Sign in with Email/Password or native **Google Sign-In** on mobile & web, synced seamlessly with `pokeforge_server`. |

---

## 🚀 Quick Start

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/23t1020028-cloud/pokeforge_mobile.git
cd pokeforge_mobile

flutter pub get
```

### 2. Configure Google Sign-In on Android

PokéForge Mobile uses native `google_sign_in` on Android and exchanges the Google token with Firebase Auth (`accounts:signInWithIdp`) before syncing with `pokeforge_server`.

1. In [Firebase Console](https://console.firebase.google.com/), open project `pokeforge-28d92` → **Project Settings** → **Add Android app** with package name `com.pokeforge.pokeforge_mobile`.
2. Register your debug and/or release **SHA-1** certificate fingerprint.
3. Download `google-services.json` and place it at `android/app/google-services.json` (Gradle applies `com.google.gms.google-services` automatically when the file is present).
4. *(Optional)* You can also pass a Web Client ID at build/run time:
   ```bash
   flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
   ```

### 3. Run & Test

```bash
# Run unit & widget tests
flutter test

# Run on Android device / emulator
flutter run

# Build Android APK
flutter build apk --release
```

---

## 🗂️ Project Structure

```text
pokeforge_mobile/
├── android/                 # Android Gradle project, signing & optional google-services
├── assets/                  # App logo and static assets
├── docs/assets/images/      # README phone mockups & PokéForge logo
├── lib/
│   ├── core/                # AppConstants, Material 3 Light/Dark AppTheme, TypeMatrix, Natures
│   ├── models/              # Pokemon, Team, User, Move, Ability & Item models
│   ├── providers/           # ChangeNotifier state (Auth, Pokedex, Team, Theme)
│   ├── screens/
│   │   ├── auth/            # Login & Register (Email + Google Sign-In)
│   │   ├── database/        # 18x18 Type Chart, Moves, Items, Abilities & Natures
│   │   ├── featured/        # Featured Doubles Teams Hub & Detail breakdown
│   │   ├── pokedex/         # Pokédex grid, filters & Pokémon detail/moveset
│   │   ├── profile/         # Trainer profile, stats & Light/Dark mode toggle
│   │   └── team_builder/    # Team list, 6-slot editor, EV/IV/Move builder & analysis
│   ├── services/            # REST API, Firebase/Google Auth, StatCalculator, ShowdownCodec
│   └── widgets/             # Reusable cards, TypeBadge, StatBar, Skill widgets
├── test/                    # Unit & widget tests
└── web/                     # Flutter Web entry & Firebase JS Auth popup bridge
```

---

## 🛡️ Privacy & Disclaimer

- **Privacy Policy:** Available at [`pokeforge-server.onrender.com/privacy-policy`](https://pokeforge-server.onrender.com/privacy-policy) and [GitHub Pages](https://qckhanh195.github.io/pokeforge_server/privacy-policy.html).
- **Fan-Made Notice:** PokéForge is an unofficial, non-commercial fan project. Pokémon and all respective character names and sprites are trademarks & © of Nintendo, Creatures Inc., GAME FREAK Inc., and The Pokémon Company.

<div align="center">
  <sub>Học phần 'Lập trình ứng dụng cho các thiết bị di động' - HUSC · MIT License</sub>
</div>
