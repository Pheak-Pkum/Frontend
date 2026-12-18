# Matching Words mobile app

Flutter application for Android and iOS.

## Structure

- `lib/app/` - app shell and theme
- `lib/core/` - shared configuration
- `lib/features/levels/` - level models, API access, and level selection
- `lib/features/game/` - game screen entry point
- `lib/features/progress/` - score and progress: player tiers and XP, stars per level, the end-of-game result dialog, and the leaderboard screen
- `test/` - unit and widget tests (`flutter test`)

Run with `flutter run` (for example `flutter run -d chrome`) while the backend is running on port 8000. The API address is picked automatically: `10.0.2.2` on the Android emulator and `127.0.0.1` everywhere else. Override it with `--dart-define=API_BASE_URL=http://host:8000/api/v1`.

Signed-in players have their finished games saved to the backend; guests can play but nothing is saved. Login tokens are kept in secure storage and refreshed automatically when they expire.

Stars, XP and unlocks are worked out by the server, and the app only shows what it returns. A finished game shows a result dialog (score breakdown, stars, XP earned). Home and Profile show the player's tier and XP progress, the level list shows the best score and stars per level, and the Ranking tab shows the leaderboard with the player's own position.
