import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/context_data.dart';
import '../services/database_service.dart';
import '../services/weather_service.dart';
import '../services/profile_service.dart';
import '../services/location_service.dart';
import '../services/recommendation_engine.dart';

/// ──────────────────────────────────────────────
/// HomeScreen — "Today's Outfit" recommendations
/// ──────────────────────────────────────────────
/// Fetches weather, loads profile & wardrobe, runs
/// the recommendation engine, and displays the result.
/// CS 125 component: PRESENTATION
/// ──────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final WeatherService _weather = WeatherService();
  final ProfileService _profileService = ProfileService();
  final LocationService _location = LocationService();
  final RecommendationEngine _engine = RecommendationEngine();

  OutfitRecommendation? _recommendation;
  bool _loading = true;
  String _occasion = 'everyday';
  String _detectedCity = '';

  // Occasion options for the dropdown
  final List<String> _occasions = [
    'everyday',
    'work',
    'date',
    'party',
    'workout',
  ];

  @override
  void initState() {
    super.initState();
    _generateRecommendation();
  }

  Future<void> _generateRecommendation() async {
    setState(() => _loading = true);

    final dbService = Provider.of<DatabaseService>(context, listen: false);
    final profile = await _profileService.loadProfile();
    final wardrobe = await dbService.getAllItems();

    // Auto-detect city via GPS; fall back to profile city
    String city = profile.city;
    final locResult = await _location.getCurrentLocation();
    if (locResult != null) {
      city = locResult.city;
      _detectedCity = city;
    }

    // Try to get real weather (°C); fall back to defaults
    final weatherResult = await _weather.getCurrentWeather(city);
    final ctx = weatherResult != null
        ? ContextData.now(
            temperature: weatherResult.temperatureC,
            condition: weatherResult.condition,
            occasion: _occasion,
          )
        : ContextData.fallback(occasion: _occasion);

    final rec = _engine.recommend(wardrobe, profile, ctx);

    setState(() {
      _recommendation = rec;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today\'s Outfit'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _recommendation == null || _recommendation!.items.isEmpty
              ? _buildEmptyState()
              : _buildRecommendation(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generateRecommendation,
        icon: const Icon(Icons.refresh),
        label: const Text('Refresh'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.checkroom, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'Add some clothes to your wardrobe first!',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendation() {
    final rec = _recommendation!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Summary card ──
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rec.summary,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: rec.overallScore,
                    backgroundColor: Colors.white24,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Match score: ${(rec.overallScore * 100).round()}%',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_detectedCity.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.location_on,
                            size: 14,
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer
                                .withOpacity(0.7)),
                        const SizedBox(width: 4),
                        Text(
                          _detectedCity,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withOpacity(0.7),
                              ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Occasion selector ──
          Row(
            children: [
              Text('Occasion: ',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _occasion,
                items: _occasions
                    .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    _occasion = val;
                    _generateRecommendation();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Outfit items ──
          ...rec.items.map((scored) => _buildItemCard(scored)),

          const SizedBox(height: 24),

          // ── Feedback buttons ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Thanks! We\'ll learn from this.')),
                  );
                },
                icon: const Icon(Icons.thumb_up_alt_outlined),
                label: const Text('Love it'),
              ),
              const SizedBox(width: 16),
              OutlinedButton.icon(
                onPressed: _generateRecommendation,
                icon: const Icon(Icons.thumb_down_alt_outlined),
                label: const Text('Try again'),
              ),
            ],
          ),
          const SizedBox(height: 80), // room for FAB
        ],
      ),
    );
  }

  Widget _buildItemCard(ScoredItem scored) {
    // Map clothing types to icons
    final typeIcons = {
      'top': Icons.dry_cleaning,
      'bottom': Icons.straighten,
      'jacket': Icons.layers,
      'shoes': Icons.ice_skating,
      'accessory': Icons.watch,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _colorFromName(scored.item.color),
          child: Icon(
            typeIcons[scored.item.type] ?? Icons.checkroom,
            color: Colors.white,
          ),
        ),
        title: Text(scored.item.name),
        subtitle: Text(scored.explanation),
        trailing: Text(
          '${(scored.score * 100).round()}%',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }

  /// Simple color name → Color mapping for the avatar.
  Color _colorFromName(String name) {
    switch (name.toLowerCase()) {
      case 'black':
        return Colors.black87;
      case 'white':
        return Colors.blueGrey.shade200;
      case 'blue':
        return Colors.blue;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'gray':
      case 'grey':
        return Colors.grey;
      case 'brown':
        return Colors.brown;
      case 'beige':
        return Colors.orange.shade200;
      case 'yellow':
        return Colors.amber;
      default:
        return Colors.deepPurple;
    }
  }
}
