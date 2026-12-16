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

## Local library

Open **Settings → Local library folders and covers** to choose a folder through Android's system folder picker. Yoru keeps read access to that folder, scans MP4 and MKV episodes, and matches adjacent SRT/ASS subtitle files by filename. Video data is copied into app-private storage when playback starts so the player can resume the same file later. Custom cover and banner images are saved under the app's `yoru_media` directory; choose **Import covers** to preview filename matches such as `Blue Lock.jpg` and `Blue Lock_banner.jpg` before applying them.

## AniList tracker

Home shows AniList discovery rows and Search supports title, genre, season, and year filters. Anime details include official AniList streaming links and an airing countdown when AniList reports a next episode. Add a title to Watching, Planned, Completed, Dropped, or a custom category. Scanned local series are only auto-matched when the title confidence is high; use **Fix match** to choose a different AniList title. Categories, manual matches, and metadata edits are saved locally and kept separate from folder scan updates. Episodes marked watched at the configured player threshold update local series progress.

## License

Licensed under the [GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`).
