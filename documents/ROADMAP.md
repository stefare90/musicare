# 🗺️ MusicAre — Roadmap

Legend: ✅ implemented · ⬜ to do (feature, fix or idea)

## 🧱 Foundations & core UI (`lib/core/`)
✅ Dependency injection, app preferences and native host services.
✅ Material 3 theming, localization and shared design system (card metrics, detail slivers, skeletons, bottom sheets, track matrix).

## 🖥️ Shell & navigation (`lib/features/shell/`, `lib/core/router/`)
✅ Three-tab shell (Home, Search, Library) with a dedicated navigator for the player.
✅ Persistent, draggable player panel above the shell, with mini-player and back gesture collapse.
✅ Detail routes and the plugin setup route for missing or incompatible plugins.
✅ Settings entry point (gear) on the three root tabs, opening the settings hub.

## 🏠 Home (`lib/features/home/`)
✅ Dynamic browse sections from the metadata plugin, with pull-to-refresh, per-section retry and empty/error states.

## 🔍 Search (`lib/features/search/`)
✅ Debounced global search with typed filter chips, aggregated and per-category views.
✅ Playlist results: dynamic Playlists chip from the plugin's `chips()`, per-category grid and a Playlists carousel in the aggregated view.
✅ Column-aligned pagination, contextual skeletons, scrollable empty/error states, tap on a track result plays only that track, other results → detail.

## 📚 Details (`lib/features/details/{album,artist,playlist}`)
✅ Album, artist and playlist pages with cover header, track list, discography, "Fans Also Like" and pagination.
✅ Contextual queue playback from any track list and save toggle in the header.
✅ Queue a whole album, playlist or artist top tracks with Play Next / Add to Queue from the header options.
✅ Play all and shuffle from the track list header on album, playlist and artist pages (the queue shuffle state stays in the player and can be turned off there).
✅ Share album, artist, playlist and track as text + link through the system share sheet.
✅ Initial "saved" state read from the provider on detail pages, so the toggle reflects the real library.
✅ Remove tracks from a playlist you own by swiping the row, behind a confirmation dialog.
✅ Playlist actions reflect ownership: "Delete playlist" (confirmation) for playlists you own, save/remove for the others.
✅ Playlist visibility (Public / Private) shown in the header for the playlists you own.

## 🎧 Player (`lib/features/player/`)
✅ Native background playback with notification, lock-screen controls and media buttons.
✅ Immutable queue with shuffle and repeat.
✅ Multi-candidate stream resolution with automatic fallback on expired streams or 403 responses.
✅ Skips to the next track when a track cannot be resolved (definitive errors only), still reporting the failure; transient errors keep the current track.
✅ Mini-player, full player, reorderable queue sheet and live candidate switching.
✅ Lyrics: optional `lyrics` plugin type, full-height page with a floating centered track pill under the AppBar and a floating translation pill overlay at the bottom right when the plugin supports translation; synchronized lines (current line highlighted from the player position, auto-scroll, tap to seek), plain-text fallback, instrumental/empty states and on-demand translation (`lib/features/lyrics/`).
⬜ Download.
✅ "Play Next", "Add to queue", "Save to favorites" and "Share" wired in the track options bottom sheet (with the real saved state and optimistic rollback).
✅ "Start radio" from the track sheet replaces the queue with the seed plus its provider batch, and the queue keeps extending from the last played track when it ends ("Infinite music", chained and de-duplicated, switch on by default, signed-in only).
✅ Queue auto-extends from partially loaded lists (playlist, album, artist top tracks, liked): background fill with loading/error states in the queue sheet.
✅ Listening tracker: one reader of the player stream, `playing_now` at start and after a real pause, a `single` at half the track or four minutes (tracks ≥ 30 s), dedupe per start, best-effort delivery to the signed-in plugin's listen history (`lib/features/listening/`).

## 📚 Library (`lib/features/library/`)
✅ Sign-in invitation when signed out, with the account entry point in the page header.
✅ Saved-content tabs (playlists, albums, artists) with pagination, empty/error states and a pinned *Liked Songs* list backed by the provider, reloaded reactively when the saved set changes.
✅ Create a playlist from the library's Playlists tab or a track's sheet, with the new entry appearing without a manual refresh.
✅ Global saved-media state (per-type IDs + optimistic toggle) and "Add to playlist" picker with a create-and-add flow, listing only the playlists you own.
✅ Manual refresh (pull-to-refresh) on each library tab, reloading the list and the saved set.
✅ *Liked Songs* page with a themed heart cover header, track count, Play all and shuffle, and a paginated track list; remove a track by swiping the row, behind a confirmation dialog.
⬜ Downloads: browse and manage local tracks and downloaded collections, account-free (entry point only, empty until the local storage subsystem lands).

## ⚙️ Settings (`lib/features/settings/`)
✅ Settings hub with a Plugins section: the active metadata and audio-source plugins with their versions, update/incompatibility status, a per-plugin detail page (version, a repository link from the manifest under the description, actions and, when the plugin exposes authentication, the account); uninstalled plugins are installed from their detail page, and the lyrics slot is optional.
✅ Appearance: theme (system/light/dark), accent color, absolute-black (AMOLED) toggle, persisted across launches.
✅ Playback: infinite music switch (on by default, persisted).
✅ Language: application language selector (English only for now), persisted.
✅ About: app icon, version, founder and repository links, and the license (GPL-3.0-only via the standard license page).
✅ Support → Logs: the flat in-memory event log (time, level, area, message, error and first stack line) with refresh, clear behind a confirmation, and a redacted text copy behind a one-line header; failures shown in the UI (error states and notices) are recorded where they are handled (`lib/features/settings/presentation/pages/logs_page.dart`).
⬜ Remaining sections: audio quality, downloads and cache.
✅ Per-plugin actions: check for update, update, reinstall and replace with another catalog plugin (with confirmation).
✅ Startup prompt listing every plugin with an available update and applying them in sequence, skipped when an app update is offered.
⬜ Uninstall a plugin without replacing it.

## 🧙 Onboarding (`lib/features/onboarding/`)
✅ Step wizard: intro, metadata provider install, audio source provider install and an optional, skippable lyrics provider step, landing on Home once both required slots are ready.

## 🔌 Plugin system (`lib/features/plugin/{shared,catalog,management,metadata}` + host adapters)
✅ Community plugin catalog backed by GitHub releases, with an in-memory 6-hour TTL, an explicit reload that bypasses it, and a dedicated error when GitHub rate-limits the catalog.
✅ Versioned plugin store (`plugins/<type>/<id>/plugin_version_<versionDir>` plus a `data/` dir per plugin): each version is extracted into a fresh, immutable path, a switch only moves the active pointer, `auth.json` stays per plugin, an id with no active version is removed entirely, and retired versions are pruned before the interpreter boots while `data/` and pre-prefix dirs are left alone.
✅ Plugin management slots per type: installed/remote manifests, update availability, incompatibility, and update/reinstall/replace flows (replacement logs out and removes only the old code, leaving plugin data untouched, and clears the queue plus the saved index because track ids belong to the provider).
✅ Unified setup page for missing or incompatible metadata and audio-source plugins, reached from the bootstrap and settling every pending slot in one pass (lyrics is optional and never blocks readiness).
✅ Metadata plugin engine over the Python wire protocol (`musicare_host_sdk`, `metadata.dart`), with SemVer compatibility checks and per-plugin persistence.
✅ Host-side login form for any plugin type that exposes authentication (`PluginAuthPresenterImpl`), rendering the plugin-provided title, message and per-field help link; browser-based auth opens in the system browser (`url_launcher`).
✅ In-app sign-in/sign-out under Settings → Plugins (per-plugin account), with contextual sign-in prompts when a request needs authentication (rendered as a normal state, not an error) and the affected surfaces refreshing on auth change.

## 🐍 Audio source subsystem (`lib/features/plugin/audio_source/`, `tool/stage_python.sh`)
✅ Embedded CPython daemon (`serious_python`) hosting the metadata, audio-source and lyrics subsystems as three Flask apps on separate ephemeral ports, with hot plugin loading.
✅ Audio source plugin engine over the wire protocol (`musicare_host_sdk`, `audio.dart`), with candidate search and just-in-time stream resolution.
✅ Reproducible staging script with explicit artifact verification.
✅ Verified on Android 15 hardware (Moto G84).

## 🖼️ Cache & covers
✅ On-disk image cache and 2×2 playlist mosaic when at least two covers are available.
✅ Cover warm-up evaluated as not needed: covers are requested when their cards build, and the horizontal lists already build their cache extent (`lib/core/widgets/media/media_cover_image.dart`).
⬜ 2×2 mosaic built from track covers when a playlist has no image.

## 📦 Distribution & release (`tool/`)
✅ Android release APKs signed with the release keystore (never the debug key), built as `com.musicare.app` with the version read from `pubspec.yaml`.
✅ GitHub Releases (public repository) as the distribution channel: a stable release is published from an annotated `v<version>` tag, carrying `MusicAre-<version>.apk`.
✅ Release pipeline (`tool/release.sh`): preflight on `main` with a clean tree, analyze/tests, keystore and tag gates, staging plus build, badging/signature/checksum gates, and publishing only when `--publish` is passed.
✅ In-app update check against the latest published release: one silent check per cold start, an update dialog above every route, progress and cancellation in Settings → Application → App version, SHA-256 and APK signature/version gates, and the system installer prompt (`lib/features/update/`).

## 🛠️ Backlog (fixes and ideas, not yet approved)
✅ Rate limiting of HTTP requests towards third-party APIs: the metadata plugin sends at most one request per second per host and honours `Retry-After` with backoff, so nothing is enforced at SDK level.
⬜ Track favorites and a unified saved-content view.
✅ Real artist top tracks via ListenBrainz instead of work metadata.
✅ Bluetooth next/prev buttons.
✅ Reload the open playlist detail when a track is added from the player or the track sheet.
✅ "Play all" when the playlist is only partially loaded.
