# Quran Explorer (Flutter)

This is a Flutter port of the uploaded **Quran Explorer** app (originally a React + Vite project).
It supports:
- Surah list from api.alquran.cloud
- Surah details with ayahs
- Tap any ayah to play its audio
- Create simple local playlists (in-memory) and play them

> Note: For demo simplicity, state is in-memory only. You can connect to local persistence (e.g., Hive) later.

## Getting started

1. Install Flutter (3.22+ recommended).
2. Run:
   ```bash
   flutter pub get
   flutter run
   ```

## Project structure

- `lib/services/quran_api_service.dart` – API calls
- `lib/models/*` – Data models
- `lib/providers/playlist_provider.dart` – Simple playlist management
- `lib/screens/*` – UI screens (home, surah details, playlists)
- `lib/widgets/*` – Reusable widgets
