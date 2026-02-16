import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/database_service.dart';
import 'screens/home_screen.dart';
import 'screens/wardrobe_screen.dart';
import 'screens/profile_screen.dart';

/// ──────────────────────────────────────────────
/// CS 125 — Outfit Recommender  (Starter Code)
/// ──────────────────────────────────────────────
/// Entry point: sets up the database, theme, and
/// bottom-navigation between the three main screens.
/// ──────────────────────────────────────────────

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the SQLite database once at startup
  final dbService = DatabaseService();
  await dbService.database; // triggers DB creation

  runApp(
    Provider<DatabaseService>.value(
      value: dbService,
      child: const OutfitRecommenderApp(),
    ),
  );
}

class OutfitRecommenderApp extends StatelessWidget {
  const OutfitRecommenderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Outfit Recommender',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      home: const MainNavigation(),
    );
  }
}

/// Bottom-navigation shell — switches between Home, Wardrobe, Profile.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  // The three top-level pages
  final List<Widget> _pages = const [
    HomeScreen(),
    WardrobeScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.recommend),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.checkroom),
            label: 'Wardrobe',
          ),
          NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
