import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musly/l10n/app_localizations.dart';
import 'package:musly/models/album.dart';
import 'package:musly/models/artist.dart';
import 'package:musly/models/playlist.dart';
import 'package:musly/models/server_config.dart';
import 'package:musly/models/song.dart';
import 'package:musly/providers/auth_provider.dart';
import 'package:musly/providers/library_provider.dart';
import 'package:musly/providers/player_provider.dart';
import 'package:musly/screens/main/library_screen.dart';
import 'package:musly/services/audio_handler.dart';
import 'package:musly/services/jukebox_service.dart';
import 'package:musly/services/storage_service.dart';
import 'package:musly/services/subsonic_service.dart';
import 'package:musly/services/transcoding_service.dart';
import 'package:musly/services/upnp_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../bootstrap.dart';
import '../test_helpers.dart';

class TestLibraryProvider extends LibraryProvider {
  final List<Album> _testAlbums;
  final List<Album> _testRecentAlbums;
  final List<Album> _testNewestAlbums;
  final List<Song> _testSongs;
  final List<Artist> _testArtists;
  final List<Playlist> _testPlaylists;
  bool _ensureLoadedCalled = false;
  bool _loadNewestCalled = false;

  TestLibraryProvider({
    required SubsonicService subsonicService,
    required MuslyAudioHandler audioHandler,
    List<Album> testAlbums = const [],
    List<Album> testRecentAlbums = const [],
    List<Album> testNewestAlbums = const [],
    List<Song> testSongs = const [],
    List<Artist> testArtists = const [],
    List<Playlist> testPlaylists = const [],
  })  : _testAlbums = testAlbums,
        _testRecentAlbums = testRecentAlbums,
        _testNewestAlbums = testNewestAlbums,
        _testSongs = testSongs,
        _testArtists = testArtists,
        _testPlaylists = testPlaylists,
        super(subsonicService, audioHandler);

  bool get ensureLoadedCalled => _ensureLoadedCalled;
  bool get loadNewestCalled => _loadNewestCalled;

  @override
  List<Album> get cachedAllAlbums => _testAlbums;

  @override
  List<Album> get recentAlbums => _testRecentAlbums;

  @override
  List<Album> get newestAlbums => _testNewestAlbums;

  @override
  List<Song> get cachedAllSongs => _testSongs;

  @override
  List<Artist> get artists => _testArtists;

  @override
  List<Playlist> get playlists => _testPlaylists;

  @override
  Future<void> ensureLibraryLoaded() async {
    _ensureLoadedCalled = true;
  }

  @override
  Future<void> loadNewestAlbums() async {
    _loadNewestCalled = true;
  }
}

void main() {
  initializeTestEnvironment();

  group('LibraryScreen Tabs & Content Tests', () {
    late SubsonicService subsonicService;
    late StorageService storageService;
    late PlayerProvider playerProvider;
    late AuthProvider authProvider;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      subsonicService = SubsonicService();
      await subsonicService.configure(ServerConfig(
        serverUrl: 'https://demo.navidrome.org',
        username: 'user',
        password: 'password',
      ));
      storageService = StorageService();
      playerProvider = PlayerProvider(
        subsonicService,
        storageService,
        FakeCastService(),
        UpnpService(),
        MuslyAudioHandler(),
        JukeboxService(),
        TranscodingService(),
      );
      authProvider = AuthProvider(subsonicService, storageService);
    });

    testWidgets('Renders filter chips and triggers ensureLibraryLoaded when albums/songs empty',
        (tester) async {
      final libraryProvider = TestLibraryProvider(
        subsonicService: subsonicService,
        audioHandler: MuslyAudioHandler(),
        testAlbums: [],
        testSongs: [],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SubsonicService>.value(value: subsonicService),
            Provider<StorageService>.value(value: storageService),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<PlayerProvider>.value(value: playerProvider),
            ChangeNotifierProvider<LibraryProvider>.value(value: libraryProvider),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify filter chips exist
      final albumsChip = find.ancestor(
        of: find.text('Albums'),
        matching: find.byType(AnimatedContainer),
      );
      final songsChip = find.ancestor(
        of: find.text('Songs'),
        matching: find.byType(AnimatedContainer),
      );
      final artistsChip = find.ancestor(
        of: find.text('Artists'),
        matching: find.byType(AnimatedContainer),
      );

      expect(albumsChip, findsOneWidget);
      expect(songsChip, findsOneWidget);
      expect(artistsChip, findsOneWidget);

      // Verify ensureLibraryLoaded was called on initial load because albums/songs are empty
      expect(libraryProvider.ensureLoadedCalled, isTrue);

      // Tap on Albums tab
      await tester.tap(albumsChip);
      await tester.pumpAndSettle();

      // Empty albums should show "No albums found", NOT "No songs found"
      expect(find.text('No albums found'), findsOneWidget);
    });

    testWidgets('Populates albums and songs when selecting their respective tabs',
        (tester) async {
      final testAlbums = [
        Album(id: 'alb_1', name: 'Random Access Memories', artist: 'Daft Punk'),
        Album(id: 'alb_2', name: 'Discovery', artist: 'Daft Punk'),
      ];
      final testSongs = [
        Song(id: 'song_1', title: 'Get Lucky', artist: 'Daft Punk', album: 'Random Access Memories'),
        Song(id: 'song_2', title: 'One More Time', artist: 'Daft Punk', album: 'Discovery'),
      ];

      final libraryProvider = TestLibraryProvider(
        subsonicService: subsonicService,
        audioHandler: MuslyAudioHandler(),
        testAlbums: testAlbums,
        testSongs: testSongs,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SubsonicService>.value(value: subsonicService),
            Provider<StorageService>.value(value: storageService),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<PlayerProvider>.value(value: playerProvider),
            ChangeNotifierProvider<LibraryProvider>.value(value: libraryProvider),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final albumsChip = find.ancestor(
        of: find.text('Albums'),
        matching: find.byType(AnimatedContainer),
      );
      final songsChip = find.ancestor(
        of: find.text('Songs'),
        matching: find.byType(AnimatedContainer),
      );

      // Tap on Albums tab
      await tester.tap(albumsChip);
      await tester.pumpAndSettle();

      // Albums should be visible
      expect(find.text('Random Access Memories'), findsOneWidget);
      expect(find.text('Discovery'), findsOneWidget);

      // Tap on Songs tab (ensure visible in horizontal scroll)
      await tester.ensureVisible(songsChip);
      await tester.pumpAndSettle();
      await tester.tap(songsChip);
      await tester.pumpAndSettle();

      // Songs should be visible
      expect(find.text('Get Lucky'), findsOneWidget);
      expect(find.text('One More Time'), findsOneWidget);
    });

    testWidgets(
        'Sort menu reorders items for Recently added, Alphabetical, Creator, and Recents',
        (tester) async {
      final albumOld = Album(
        id: 'alb_old',
        name: 'Beta Album',
        artist: 'Zeta Creator',
        created: DateTime(2024, 1, 1),
      );
      final albumNew = Album(
        id: 'alb_new',
        name: 'Gamma Album',
        artist: 'Alpha Creator',
        created: DateTime(2026, 5, 1),
      );
      final albumMid = Album(
        id: 'alb_mid',
        name: 'Alpha Album',
        artist: 'Mid Creator',
        created: DateTime(2025, 3, 1),
      );

      final songOld = Song(
        id: 'song_old',
        title: 'Zebra Song',
        artist: 'Aaron Artist',
        created: DateTime(2024, 2, 1),
      );
      final songNew = Song(
        id: 'song_new',
        title: 'Middle Song',
        artist: 'Zed Artist',
        created: DateTime(2026, 6, 1),
      );

      final libraryProvider = TestLibraryProvider(
        subsonicService: subsonicService,
        audioHandler: MuslyAudioHandler(),
        testAlbums: [albumOld, albumNew, albumMid],
        testRecentAlbums: [albumOld, albumMid, albumNew],
        testSongs: [songOld, songNew],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SubsonicService>.value(value: subsonicService),
            Provider<StorageService>.value(value: storageService),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<PlayerProvider>.value(value: playerProvider),
            ChangeNotifierProvider<LibraryProvider>.value(value: libraryProvider),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LibraryScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      Future<void> selectSort(String optionLabel) async {
        await tester.tap(
          find
              .textContaining(
                RegExp(r'^(Recents|Recently added|Alphabetical|Creator)$'),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(optionLabel).last);
        await tester.pumpAndSettle();
      }

      double yOf(String text) => tester.getTopLeft(find.text(text)).dy;

      // Select Albums filter chip
      final albumsChip = find.ancestor(
        of: find.text('Albums'),
        matching: find.byType(AnimatedContainer),
      );
      await tester.tap(albumsChip);
      await tester.pumpAndSettle();

      // Default Recents follows testRecentAlbums order: Beta, Alpha, Gamma
      expect(yOf('Beta Album'), lessThan(yOf('Alpha Album')));
      expect(yOf('Alpha Album'), lessThan(yOf('Gamma Album')));

      // Switch to Recently added -> newest created first: Gamma (2026), Alpha (2025), Beta (2024)
      await selectSort('Recently added');
      expect(libraryProvider.loadNewestCalled, isTrue);
      expect(yOf('Gamma Album'), lessThan(yOf('Alpha Album')));
      expect(yOf('Alpha Album'), lessThan(yOf('Beta Album')));

      // Switch to Alphabetical -> Alpha Album, Beta Album, Gamma Album
      await selectSort('Alphabetical');
      expect(yOf('Alpha Album'), lessThan(yOf('Beta Album')));
      expect(yOf('Beta Album'), lessThan(yOf('Gamma Album')));

      // Switch to Creator -> Alpha Creator (Gamma Album), Mid Creator (Alpha Album), Zeta Creator (Beta Album)
      await selectSort('Creator');
      expect(yOf('Gamma Album'), lessThan(yOf('Alpha Album')));
      expect(yOf('Alpha Album'), lessThan(yOf('Beta Album')));

      // Switch to Songs filter chip and check Creator vs Recently added
      final songsChip = find.ancestor(
        of: find.text('Songs'),
        matching: find.byType(AnimatedContainer),
      );
      await tester.ensureVisible(songsChip);
      await tester.pumpAndSettle();
      await tester.tap(songsChip);
      await tester.pumpAndSettle();

      // Currently sorted by Creator: Aaron Artist (Zebra Song) before Zed Artist (Middle Song)
      expect(yOf('Zebra Song'), lessThan(yOf('Middle Song')));

      // Switch to Recently added: songNew (Middle Song) before songOld (Zebra Song)
      await selectSort('Recently added');
      expect(yOf('Middle Song'), lessThan(yOf('Zebra Song')));
    });
  });
}
