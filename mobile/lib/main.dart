import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'services/shoanime_api.dart';
import 'services/shoanime_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await ShoanimeStorage.init();
  runApp(ShoanimeApp(storage: storage));
}

class ShoanimeApp extends StatelessWidget {
  final ShoanimeStorage storage;

  const ShoanimeApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFE11D48);
    const surfaceBg = Color(0xFF0E0E16);

    return MaterialApp(
      title: 'Shoanime',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: surfaceBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
          primary: primaryColor,
          surface: const Color(0xFF151521),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceBg,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      ),
      home: MainShell(storage: storage),
    );
  }
}

class MainShell extends StatefulWidget {
  final ShoanimeStorage storage;

  const MainShell({super.key, required this.storage});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  late ShoanimeApi _api;

  @override
  void initState() {
    super.initState();
    _api = ShoanimeApi(baseUrl: widget.storage.getBackendUrl());
  }

  void _updateBackendUrl(String url) {
    setState(() {
      _api.baseUrl = url;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(api: _api, storage: widget.storage),
      SearchScreen(api: _api, storage: widget.storage),
      LibraryScreen(api: _api, storage: widget.storage),
      SettingsScreen(
        api: _api,
        storage: widget.storage,
        onBackendUrlChanged: _updateBackendUrl,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: const Color(0xFF141420),
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Cari',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Koleksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
