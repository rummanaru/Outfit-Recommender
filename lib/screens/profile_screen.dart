import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../services/location_service.dart';

/// ──────────────────────────────────────────────
/// ProfileScreen — edit personal preferences
/// ──────────────────────────────────────────────
/// Saves to SharedPreferences via ProfileService.
/// CS 125 component: PERSONAL MODEL (UI layer)
/// ──────────────────────────────────────────────

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _service = ProfileService();
  final LocationService _locationService = LocationService();
  UserProfile? _profile;
  bool _loading = true;
  bool _saved = false;
  bool _detectingLocation = false;

  // Form state
  late String _style;
  late Set<String> _selectedColors;
  late int _formality;
  late TextEditingController _cityCtrl;

  final _styles = ['casual', 'smart-casual', 'formal', 'streetwear'];
  final _allColors = [
    'black', 'white', 'blue', 'red', 'green',
    'gray', 'brown', 'beige', 'yellow',
  ];

  // Popular cities for autocomplete suggestions
  static const List<String> _cities = [
    // US
    'New York', 'Los Angeles', 'Chicago', 'Houston', 'Phoenix',
    'San Antonio', 'San Diego', 'Dallas', 'San Jose', 'Austin',
    'San Francisco', 'Seattle', 'Denver', 'Boston', 'Miami',
    'Atlanta', 'Portland', 'Las Vegas', 'Minneapolis', 'Detroit',
    'Philadelphia', 'Washington DC', 'Nashville', 'Charlotte',
    'Orlando', 'Tampa', 'Raleigh', 'Salt Lake City', 'Honolulu',
    // India
    'Mumbai', 'Delhi', 'Bangalore', 'Hyderabad', 'Chennai',
    'Kolkata', 'Pune', 'Ahmedabad', 'Jaipur', 'Lucknow',
    'Kochi', 'Chandigarh', 'Indore', 'Nagpur', 'Coimbatore',
    'Surat', 'Bhopal', 'Visakhapatnam', 'Thiruvananthapuram',
    // Europe
    'London', 'Paris', 'Berlin', 'Madrid', 'Rome',
    'Amsterdam', 'Vienna', 'Prague', 'Barcelona', 'Munich',
    'Dublin', 'Zurich', 'Stockholm', 'Copenhagen', 'Lisbon',
    // Asia
    'Tokyo', 'Singapore', 'Hong Kong', 'Seoul', 'Bangkok',
    'Dubai', 'Shanghai', 'Beijing', 'Taipei', 'Kuala Lumpur',
    'Jakarta', 'Manila', 'Dhaka', 'Karachi', 'Riyadh',
    // Others
    'Sydney', 'Melbourne', 'Toronto', 'Vancouver', 'Montreal',
    'São Paulo', 'Mexico City', 'Buenos Aires', 'Cairo', 'Lagos',
    'Nairobi', 'Cape Town', 'Casablanca', 'Lima', 'Bogotá',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _service.loadProfile();
    setState(() {
      _profile = profile;
      _style = profile.preferredStyle;
      _selectedColors = profile.favoriteColors.toSet();
      _formality = profile.defaultFormality;
      _cityCtrl = TextEditingController(text: profile.city);
      _loading = false;
    });
  }

  Future<void> _saveProfile() async {
    final profile = UserProfile(
      preferredStyle: _style,
      favoriteColors: _selectedColors.toList(),
      defaultFormality: _formality,
      city: _cityCtrl.text.trim(),
    );
    await _service.saveProfile(profile);
    setState(() => _saved = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Style Profile'),
        centerTitle: true,
        actions: [
          if (_saved)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(Icons.check_circle, color: Colors.green),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Preferred style ──
            Text('Preferred Style',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: _styles
                  .map((s) => ButtonSegment(value: s, label: Text(s)))
                  .toList(),
              selected: {_style},
              onSelectionChanged: (v) =>
                  setState(() => _style = v.first),
            ),
            const SizedBox(height: 24),

            // ── Favorite colors ──
            Text('Favorite Colors (tap to toggle)',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allColors.map((c) {
                final selected = _selectedColors.contains(c);
                return FilterChip(
                  label: Text(c),
                  selected: selected,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedColors.add(c);
                      } else {
                        _selectedColors.remove(c);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── Default formality ──
            Text('Default Formality',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Casual'),
                Expanded(
                  child: Slider(
                    value: _formality.toDouble(),
                    min: 1,
                    max: 5,
                    divisions: 4,
                    label: _formality.toString(),
                    onChanged: (v) =>
                        setState(() => _formality = v.round()),
                  ),
                ),
                const Text('Formal'),
              ],
            ),
            const SizedBox(height: 24),

            // ── City for weather ──
            Text('City (for weather)',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Autocomplete<String>(
                    initialValue: TextEditingValue(text: _cityCtrl.text),
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final query = textEditingValue.text.toLowerCase();
                      if (query.isEmpty) return const Iterable<String>.empty();
                      return _cities.where(
                        (city) => city.toLowerCase().contains(query),
                      );
                    },
                    onSelected: (String selection) {
                      _cityCtrl.text = selection;
                    },
                    fieldViewBuilder: (context, fieldCtrl, focusNode, onSubmitted) {
                      // Keep _cityCtrl in sync with the field controller
                      fieldCtrl.addListener(() {
                        _cityCtrl.text = fieldCtrl.text;
                      });
                      return TextField(
                        controller: fieldCtrl,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          hintText: 'e.g. San Jose',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.location_city),
                        ),
                        onSubmitted: (_) => onSubmitted(),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxHeight: 200,
                              maxWidth: 300,
                            ),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final option = options.elementAt(index);
                                return ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.location_city, size: 18),
                                  title: Text(option),
                                  onTap: () => onSelected(option),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _detectingLocation
                      ? const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      : IconButton.filled(
                          onPressed: _autoDetectCity,
                          icon: const Icon(Icons.my_location),
                          tooltip: 'Auto-detect location',
                        ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── Save button ──
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveProfile,
                icon: const Icon(Icons.save),
                label: const Text('Save Profile'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _autoDetectCity() async {
    setState(() => _detectingLocation = true);
    final result = await _locationService.getCurrentLocation();
    setState(() => _detectingLocation = false);

    if (result != null && result.city != 'Unknown') {
      setState(() => _cityCtrl.text = result.city);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location detected: ${result.city}')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not detect location. Please enter your city manually.'),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    super.dispose();
  }
}
