<img src="assets/icon.svg" width="64" height="64" alt="Yoru icon">

# Yoru

Yoru is a native Android local anime player and AniList tracker built with Flutter (no WebView, no unofficial stream scraping).

## UI & Attribution

Yoru's UI system, color tokens, typography, component geometry, navigation, press feedback, and motion curves reproduce [OpenRecorder](https://github.com/NoneBaiano/OpenRecorder) by **NoneBaiano** (built on MIUIX KMP).

## Building

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Release APKs built by GitHub Actions use a stable signing key stored in repository Actions secrets. The first APK signed with that key requires removing an older build that used a temporary debug key; later APKs can update it in place. While a video is playing, Yoru keeps audio playback running when you switch to another app.

## License

Licensed under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`).
