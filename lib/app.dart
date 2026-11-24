/// Composition root for the UI: one service container, one controller set,
/// three tabs. Screens receive dependencies explicitly — no global locator.

import 'package:flutter/material.dart';

import 'services/container.dart';
import 'state/credits.dart';
import 'state/drawing.dart';
import 'state/generation.dart';
import 'state/library.dart';
import 'state/location.dart';
import 'state/run.dart';
import 'theme/tokens.dart';
import 'ui/discover_screen.dart';
import 'ui/library_screen.dart';
import 'ui/run_screen.dart';

class GhostTracksApp extends StatefulWidget {
  const GhostTracksApp({super.key});
  @override
  State<GhostTracksApp> createState() => _GhostTracksAppState();
}

class _GhostTracksAppState extends State<GhostTracksApp> {
  ServiceContainer? _services;
  GenerationController? _generation;
  LibraryController? _library;
  CreditsController? _credits;
  DrawingController? _drawing;
  LocationController? _location;
  RunController? _run;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    ServiceContainer.create().then((services) {
      if (!mounted) return;
      setState(() {
        _services = services;
        _generation = GenerationController(
          backend: services.backend,
          geocode: services.geocode,
        );
        _library = LibraryController(
          library: services.library,
          identity: services.identity,
        );
        _credits = CreditsController(
          backend: services.backend,
          identity: services.identity,
        );
        _drawing = DrawingController();
        _location = LocationController(services.location);
        _run = RunController(services.location);
      });
    });
  }

  @override
  void dispose() {
    _generation?.dispose();
    _library?.dispose();
    _credits?.dispose();
    _drawing?.dispose();
    _location?.dispose();
    _run?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = _services;
    if (services == null ||
        _generation == null ||
        _library == null ||
        _credits == null ||
        _drawing == null ||
        _location == null ||
        _run == null) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: GhostPalette.dark.ink,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('👻', style: TextStyle(fontSize: 48)),
                const SizedBox(height: GhostSpace.md),
                Text(
                  'Ghost Tracks',
                  style: TextStyle(
                    fontSize: GhostFont.title,
                    fontWeight: FontWeight.w800,
                    color: GhostPalette.dark.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'Ghost Tracks',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.dark, GhostPalette.dark),
      home: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            DiscoverScreen(
              generation: _generation!,
              library: _library!,
              credits: _credits!,
              drawing: _drawing!,
              location: _location!,
              gpx: services.gpx,
            ),
            LibraryScreen(library: _library!, gpx: services.gpx),
            RunScreen(run: _run!),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Text('👻'),
              selectedIcon: Text('👻'),
              label: 'Discover',
            ),
            NavigationDestination(
              icon: Text('🗺️'),
              selectedIcon: Text('🗺️'),
              label: 'Library',
            ),
            NavigationDestination(
              icon: Text('🏃'),
              selectedIcon: Text('🏃'),
              label: 'Run',
            ),
          ],
        ),
      ),
    );
  }

  ThemeData _theme(Brightness brightness, GhostPalette palette) => ThemeData(
        useMaterial3: true,
        brightness: brightness,
        colorScheme: ColorScheme(
          brightness: brightness,
          primary: palette.line,
          onPrimary: palette.ink,
          secondary: palette.surfaceAlt,
          onSecondary: palette.text,
          surface: palette.surface,
          onSurface: palette.text,
          error: palette.danger,
          onError: palette.ink,
        ),
        scaffoldBackgroundColor: palette.ink,
        extensions: [palette],
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: palette.surface,
          indicatorColor: palette.surfaceAlt,
        ),
      );
}
