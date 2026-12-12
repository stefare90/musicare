// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MusicAre';

  @override
  String get appSlogan => 'Music are the plugins. We are the player.';

  @override
  String get setupTitle => 'MusicAre Setup';

  @override
  String get welcomeTitle => 'Welcome to MusicAre';

  @override
  String get communityPluginsHeader => 'Community Plugins (GitHub)';

  @override
  String get installAndActivate => 'Install & Activate';

  @override
  String get installingPlugin => 'Installing and initializing plugin...';

  @override
  String get noPluginsFound =>
      'No plugins found on GitHub tagged with \"musicare-plugin\".';

  @override
  String get retry => 'Retry';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get authFormTitle => 'Sign in';

  @override
  String get authFormSubmit => 'Sign in';

  @override
  String get authFormHelpAction => 'Where do I find it?';

  @override
  String get authFormHelpFailed => 'Could not open the link. Please try again.';

  @override
  String get authFormFieldRequired => 'This field is required.';

  @override
  String get authSignInFailed =>
      'Sign-in failed. Please check your details and try again.';

  @override
  String get accountTooltip => 'Account';

  @override
  String get accountNotSignedIn => 'Not signed in';

  @override
  String get accountSignIn => 'Sign in';

  @override
  String get accountSignedIn => 'Signed in';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPluginsSection => 'Plugins';

  @override
  String get settingsNotConfigured => 'Not configured';

  @override
  String get pluginTypeMetadata => 'Metadata';

  @override
  String get pluginTypeAudioSource => 'Audio source';

  @override
  String get pluginTypeLyrics => 'Lyrics';

  @override
  String get pluginVersionSection => 'Version';

  @override
  String get pluginVersionInstalled => 'Installed version';

  @override
  String get pluginVersionSdk => 'Plugin SDK';

  @override
  String pluginUpdateAvailable(String from, String to) {
    return 'Update available · v$from → v$to';
  }

  @override
  String get pluginIncompatible => 'Incompatible with this version of the app';

  @override
  String get pluginActionsSection => 'Actions';

  @override
  String get pluginActionUpdate => 'Update';

  @override
  String get pluginActionReinstall => 'Reinstall';

  @override
  String get pluginActionReplace => 'Replace…';

  @override
  String get pluginReplacePageTitle => 'Replace plugin';

  @override
  String pluginUpdateTo(String version) {
    return 'Update to v$version';
  }

  @override
  String get pluginReplaceTitle => 'Replace plugin?';

  @override
  String pluginReplaceMessage(String name) {
    return 'The current plugin will be removed and replaced by \"$name\". Continue?';
  }

  @override
  String get pluginSetupNotInstalled => 'Not installed';

  @override
  String get pluginSetupLoadFailed => 'Could not load';

  @override
  String get pluginSetupLoadFailedMessage =>
      'The plugin is installed but did not start. Reinstall or replace it below.';

  @override
  String get pluginPurposeMetadata => 'Browses albums, artists and playlists.';

  @override
  String get pluginPurposeAudioSource => 'Plays tracks.';

  @override
  String get pluginPurposeLyrics => 'Shows lyrics in the player.';

  @override
  String pluginSetupDiscoveryHeader(String type) {
    return '$type plugins on GitHub';
  }

  @override
  String get pluginAccountSection => 'Account';

  @override
  String get pluginUpdatesAvailableTitle => 'Plugin updates available';

  @override
  String pluginUpdateLine(String name, String from, String to) {
    return '$name $from → $to';
  }

  @override
  String get pluginUpdateNow => 'Update now';

  @override
  String get pluginUpdating => 'Updating plugins…';

  @override
  String get pluginUpdatesDone => 'Plugins updated.';

  @override
  String pluginUpdatesPartial(int done, int total) {
    return 'Updated $done of $total plugins.';
  }

  @override
  String pluginUpdateAvailableNotice(String version) {
    return 'v$version is available';
  }

  @override
  String get pluginNoPublishedRelease => 'No published release found';

  @override
  String get libraryEmptyTitle => 'Nothing saved yet';

  @override
  String get libraryEmptyMessage =>
      'Tracks, albums, artists and playlists you save will appear here.';

  @override
  String get homeTab => 'Home';

  @override
  String get searchTab => 'Search';

  @override
  String get libraryTab => 'Library';

  @override
  String get persistentPlayerArea => 'Persistent Mini Player Area';

  @override
  String get tooltipFavorite => 'Favorite';

  @override
  String get tooltipMoreOptions => 'More options';

  @override
  String get tooltipOptions => 'Options';

  @override
  String get savePlaylist => 'Save Playlist';

  @override
  String get sharePlaylist => 'Share Playlist';

  @override
  String get deletePlaylist => 'Delete Playlist';

  @override
  String get saveAlbum => 'Save Album';

  @override
  String get shareAlbum => 'Share Album';

  @override
  String get shareArtist => 'Share Artist';

  @override
  String get shareTrack => 'Share Track';

  @override
  String get addToQueue => 'Add to Queue';

  @override
  String get startRadio => 'Start radio';

  @override
  String get radioNoMatches => 'No similar tracks for this song.';

  @override
  String get playNext => 'Play Next';

  @override
  String get addedToPlayNext => 'Will play next';

  @override
  String get saveToFavorites => 'Save to Favorites';

  @override
  String get goToAlbum => 'Go to Album';

  @override
  String get goToArtist => 'Go to Artist';

  @override
  String get unknownTitle => 'Unknown';

  @override
  String failedToFetchPlugins(Object error) {
    return 'Failed to fetch online plugins: $error';
  }

  @override
  String get pluginErrorIncompatibleSdkVersion =>
      'The plugin is incompatible with this version of MusicAre.';

  @override
  String get pluginErrorInvalidType => 'Plugin type is invalid.';

  @override
  String get pluginErrorInvalidArchive =>
      'The plugin archive is corrupt or missing required files.';

  @override
  String get pluginErrorNotFound =>
      'Plugin files were not found on local disk.';

  @override
  String get pluginErrorResourceNotFound => 'The requested item was not found.';

  @override
  String get pluginErrorNotLoaded => 'No active metadata plugin is loaded.';

  @override
  String get pluginErrorDownloadFailed => 'Failed to download the plugin file.';

  @override
  String get pluginErrorNetwork => 'Network error occurred';

  @override
  String get pluginErrorTimeout => 'Connection timed out. Please try again.';

  @override
  String get pluginErrorNoContext => 'Navigation context is unavailable.';

  @override
  String pluginErrorUnknown(Object details) {
    return 'An unexpected error occurred: $details';
  }

  @override
  String get pluginErrorInvalidArgument => 'The plugin rejected the request.';

  @override
  String get pluginErrorUnsupported =>
      'This operation is not supported by the plugin.';

  @override
  String pluginErrorInternal(Object details) {
    return 'The plugin hit an internal error: $details';
  }

  @override
  String get pluginErrorRuntimeNotStarted =>
      'The plugin runtime is not running.';

  @override
  String pluginErrorInstallFailed(Object details) {
    return 'The plugin could not be installed: $details';
  }

  @override
  String get pluginErrorStreamResolution =>
      'No playable audio stream could be found for this track.';

  @override
  String get pluginErrorAuthRequired => 'Sign-in required.';

  @override
  String get noSectionsFound => 'No browse sections found.';

  @override
  String get noContentTitle => 'No Content Available';

  @override
  String get noContentSubtitle =>
      'Your active music provider did not return any browse sections. Try refreshing.';

  @override
  String get mediaTypePlaylist => 'Playlist';

  @override
  String get mediaTypeAlbum => 'Album';

  @override
  String get mediaTypeSingle => 'Single';

  @override
  String get mediaTypeCompilation => 'Compilation';

  @override
  String get mediaTypeTrack => 'Track';

  @override
  String get mediaTypeArtist => 'Artist';

  @override
  String get copyError => 'Copy full Error';

  @override
  String get moreTracks => 'More tracks';

  @override
  String get errorCopiedToClipboard => 'Error copied to clipboard!';

  @override
  String get mediaTypeUnknown => '';

  @override
  String get actionRequiredTitle => 'Action Required';

  @override
  String get obsoleteProviderLabel => 'Obsolete Provider';

  @override
  String installedVersion(Object version) {
    return 'Installed version: v$version';
  }

  @override
  String get providerIncompatibleMessage =>
      'This provider is no longer compatible with the current version of MusicAre and must be updated to continue.';

  @override
  String activeProviderName(Object name) {
    return 'Active Provider: $name';
  }

  @override
  String providerVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get disconnect => 'Disconnect';

  @override
  String get updateAndActivate => 'Update & Activate';

  @override
  String get activeProvider => 'Active Provider';

  @override
  String byAuthor(Object author) {
    return 'By $author';
  }

  @override
  String get updateRequiredMessage =>
      'Update required for this version of MusicAre';

  @override
  String get ok => 'OK';

  @override
  String get error => 'Error';

  @override
  String get popularTracks => 'Popular Tracks';

  @override
  String get playAll => 'Play all';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get discography => 'Discography';

  @override
  String get fansAlsoLike => 'Fans Also Like';

  @override
  String get viewLog => 'View Log';

  @override
  String get refresh => 'Refresh';

  @override
  String logErrorTitle(Object title) {
    return '$title - Log';
  }

  @override
  String get selectMetadataProvider => 'Select Metadata Provider';

  @override
  String get continueToAudioSource => 'Continue to Audio Source';

  @override
  String get finishSetup => 'Finish Setup';

  @override
  String get welcomeSetupHint =>
      'Configure your music catalog and audio stream providers in two quick steps to get started.';

  @override
  String get onboardingStepMetadata => 'Metadata Provider';

  @override
  String get onboardingStepAudioSource => 'Audio Stream Provider';

  @override
  String get selectProviderSubtitle =>
      'Select a music catalog provider to discover albums, artists, and playlists';

  @override
  String get selectAudioSourceSubtitle =>
      'Select an audio stream provider to enable music playback';

  @override
  String get activeLabel => 'Active';

  @override
  String get playbackQueue => 'Playback Queue';

  @override
  String get queueEmpty => 'Queue is empty';

  @override
  String get audioStreamCandidates => 'Audio Stream Candidates';

  @override
  String availableStreamsCount(Object count) {
    return '$count available stream(s)';
  }

  @override
  String candidateStreamTitle(Object bitrate, Object codec, Object index) {
    return 'Candidate #$index ($codec • $bitrate)';
  }

  @override
  String get lyricsComingSoon => 'Lyrics coming soon';

  @override
  String get downloadComingSoon => 'Download coming soon';

  @override
  String get selectArtistTitle => 'Select Artist';

  @override
  String get searchHint => 'Search songs, albums, artists...';

  @override
  String get searchEmptyTitle => 'Search Music';

  @override
  String get searchEmptySubtitle =>
      'Type above to search songs, albums, artists, and playlists.';

  @override
  String get searchNoResultsTitle => 'No Results Found';

  @override
  String get searchNoResultsSubtitle =>
      'Try searching for a different keyword or check your spelling.';

  @override
  String get searchAllChip => 'All';

  @override
  String get searchTracksHeader => 'Songs';

  @override
  String get searchAlbumsHeader => 'Albums';

  @override
  String get searchArtistsHeader => 'Artists';

  @override
  String get searchPlaylistsHeader => 'Playlists';

  @override
  String get likedSongs => 'Liked Songs';

  @override
  String get libraryPlaylistsTab => 'Playlists';

  @override
  String get libraryAlbumsTab => 'Albums';

  @override
  String get libraryArtistsTab => 'Artists';

  @override
  String get librarySignInTitle => 'Sign in to see your library';

  @override
  String get librarySignInMessage =>
      'Your liked songs, playlists, albums and artists will appear here.';

  @override
  String get libraryAlbumsEmpty => 'No saved albums';

  @override
  String get libraryAlbumsEmptyMessage => 'Albums you save will appear here.';

  @override
  String get libraryArtistsEmpty => 'No saved artists';

  @override
  String get libraryArtistsEmptyMessage =>
      'Artists you follow will appear here.';

  @override
  String get likedSongsEmptyTitle => 'No liked songs yet';

  @override
  String get likedSongsEmptyMessage => 'Songs you like will appear here.';

  @override
  String get downloads => 'Downloads';

  @override
  String get downloadsEmptyTitle => 'No downloads yet';

  @override
  String get downloadsEmptyMessage =>
      'Tracks and playlists you download will appear here.';

  @override
  String get removeAlbum => 'Remove Album';

  @override
  String get removePlaylist => 'Remove Playlist';

  @override
  String get removeArtist => 'Remove Artist';

  @override
  String get saveArtist => 'Save Artist';

  @override
  String get removeFromFavorites => 'Remove from Favorites';

  @override
  String get addToPlaylist => 'Add to Playlist';

  @override
  String get newPlaylist => 'New playlist';

  @override
  String get playlistNameLabel => 'Name';

  @override
  String get playlistDescriptionLabel => 'Description';

  @override
  String get playlistPublicLabel => 'Public';

  @override
  String get playlistPrivateLabel => 'Private';

  @override
  String get createPlaylistAction => 'Create';

  @override
  String get playlistCreated => 'Playlist created';

  @override
  String get playlistCreatedAndTrackAdded => 'Playlist created and track added';

  @override
  String get playlistCreatedTrackNotAdded =>
      'Playlist created, but the track could not be added';

  @override
  String addedToPlaylist(Object playlist) {
    return 'Added to $playlist';
  }

  @override
  String alreadyInPlaylist(Object playlist) {
    return 'Already in $playlist';
  }

  @override
  String removedFromPlaylist(Object playlist) {
    return 'Removed from $playlist';
  }

  @override
  String get addedToQueue => 'Added to queue';

  @override
  String addingTracks(Object count) {
    return 'Adding $count tracks…';
  }

  @override
  String get failedToQueueTracks =>
      'Couldn\'t load all the tracks. Nothing was added.';

  @override
  String addedTracksToQueue(Object count) {
    return 'Added $count tracks to queue';
  }

  @override
  String addedTracksToPlayNext(Object count) {
    return 'Will play $count tracks next';
  }

  @override
  String get remove => 'Remove';

  @override
  String get removeFromPlaylistTitle => 'Remove from playlist?';

  @override
  String removeFromPlaylistMessage(Object track) {
    return 'Remove \"$track\" from this playlist?';
  }

  @override
  String get removeFromFavoritesTitle => 'Remove from favorites?';

  @override
  String removeFromFavoritesMessage(Object track) {
    return 'Remove \"$track\" from your favorites?';
  }

  @override
  String get deletePlaylistTitle => 'Delete playlist?';

  @override
  String deletePlaylistMessage(Object playlist) {
    return 'Delete \"$playlist\"? This can\'t be undone.';
  }

  @override
  String get noPlaylistsYet => 'No playlists yet';

  @override
  String get noPlaylistsYetMessage =>
      'Create a playlist to start collecting tracks.';

  @override
  String get playlistsSignInTitle => 'Sign in to add tracks to playlists';

  @override
  String get pluginErrorRateLimited =>
      'The provider is limiting requests. Please try again shortly.';

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAccentColorLabel => 'Accent color';

  @override
  String get settingsAmoledLabel => 'Absolute black';

  @override
  String get settingsAmoledSubtitle =>
      'Use true black backgrounds in the dark theme';

  @override
  String get settingsPlaybackSection => 'Playback';

  @override
  String get settingsInfiniteMusicLabel => 'Infinite music';

  @override
  String get settingsInfiniteMusicSubtitle =>
      'Keep playing similar tracks when the queue ends';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsLanguageLabel => 'App language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsAboutProjectSection => 'Project';

  @override
  String get settingsAboutTile => 'About MusicAre';

  @override
  String get settingsAboutFounder => 'Founder';

  @override
  String get settingsAboutRepository => 'Repository';

  @override
  String get settingsAboutLegalSection => 'Legal';

  @override
  String get settingsAboutLicense => 'License';

  @override
  String get settingsAccentViolet => 'Violet';

  @override
  String get settingsAccentBlue => 'Blue';

  @override
  String get settingsAccentCyan => 'Cyan';

  @override
  String get settingsAccentTeal => 'Teal';

  @override
  String get settingsAccentGreen => 'Green';

  @override
  String get settingsAccentAmber => 'Amber';

  @override
  String get settingsAccentOrange => 'Orange';

  @override
  String get settingsAccentPink => 'Pink';

  @override
  String get settingsApplicationSection => 'Application';

  @override
  String get settingsAppVersionTile => 'App version';

  @override
  String get settingsAboutRow => 'About';

  @override
  String get settingsSupportSection => 'Support';

  @override
  String get settingsLogsRow => 'Logs';

  @override
  String get logsTitle => 'Logs';

  @override
  String get logsEmpty => 'No events yet';

  @override
  String get logsRefresh => 'Refresh';

  @override
  String get logsCopy => 'Copy';

  @override
  String get logsClear => 'Clear';

  @override
  String get logsClearTitle => 'Clear log?';

  @override
  String get logsClearMessage =>
      'All events will be removed. This cannot be undone.';

  @override
  String get logsCopied => 'Copied';

  @override
  String get logsUnknown => 'Unknown';

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String updateDialogMessage(String version, String size, String current) {
    return 'Version $version ($size) — you\'re on $current.';
  }

  @override
  String get updateAction => 'Update';

  @override
  String get updateNotNow => 'Not now';

  @override
  String get updateVersionSection => 'Version';

  @override
  String get updateInstalledVersion => 'Installed version';

  @override
  String get updateDownloadingNotice =>
      'Downloading — see Settings → App version';

  @override
  String get updateCheckForUpdate => 'Check for update';

  @override
  String get updateStatusSection => 'Status';

  @override
  String get updateActionsSection => 'Actions';

  @override
  String get updateStatusIdle => 'Not checked yet';

  @override
  String get updateStatusChecking => 'Checking for updates…';

  @override
  String get updateStatusUpToDate => 'You\'re up to date';

  @override
  String updateStatusAvailable(String version, String size) {
    return 'Version $version is available ($size).';
  }

  @override
  String updateStatusDownloading(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String get updateStatusInstalling => 'Opening the installer…';

  @override
  String get updateCancel => 'Cancel';

  @override
  String updateTileSubtitleAvailable(String version) {
    return 'Update available: $version';
  }

  @override
  String get updateErrorCheck => 'Couldn\'t check for updates.';

  @override
  String get updateErrorRateLimited =>
      'GitHub is limiting update checks. Try again later.';

  @override
  String get updateErrorDownload => 'The update download failed.';

  @override
  String get updateErrorCorrupted => 'The downloaded file is corrupted.';

  @override
  String get updateErrorRejected =>
      'The downloaded package does not match this app, so it was not installed.';

  @override
  String get updateErrorInstall => 'Couldn\'t open the installer.';

  @override
  String get linkOpenFailed => 'Couldn\'t open the link.';

  @override
  String get pluginErrorRuntimeStart => 'The plugin runtime did not start.';
}
