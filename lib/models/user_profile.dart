/// ──────────────────────────────────────────────
/// UserProfile — long-term personal preferences
/// ──────────────────────────────────────────────
/// Persisted with SharedPreferences (key-value).
/// CS 125 component: PERSONAL MODEL
/// ──────────────────────────────────────────────

class UserProfile {
  final String preferredStyle; // casual, smart-casual, formal, streetwear
  final List<String> favoriteColors;
  final int defaultFormality; // 1-5
  final String city; // for weather lookups

  UserProfile({
    this.preferredStyle = 'casual',
    this.favoriteColors = const ['blue', 'black', 'white'],
    this.defaultFormality = 3,
    this.city = 'San Jose',
  });

  /// Serialize to a flat map for SharedPreferences
  Map<String, dynamic> toMap() => {
        'preferred_style': preferredStyle,
        'favorite_colors': favoriteColors.join(','),
        'default_formality': defaultFormality,
        'city': city,
      };

  /// Deserialize from SharedPreferences map
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      preferredStyle: map['preferred_style'] as String? ?? 'casual',
      favoriteColors: (map['favorite_colors'] as String?)?.split(',') ??
          ['blue', 'black', 'white'],
      defaultFormality: map['default_formality'] as int? ?? 3,
      city: map['city'] as String? ?? 'San Jose',
    );
  }
}
