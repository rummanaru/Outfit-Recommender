import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

/// ──────────────────────────────────────────────
/// ProfileService — persist user preferences
/// ──────────────────────────────────────────────
/// Uses SharedPreferences (key-value store) so
/// the profile survives app restarts.
/// CS 125 component: PERSONAL MODEL (storage)
/// ──────────────────────────────────────────────

class ProfileService {
  static const _keyStyle = 'pref_style';
  static const _keyColors = 'pref_colors';
  static const _keyFormality = 'pref_formality';
  static const _keyCity = 'pref_city';

  /// Load profile from disk. Returns defaults if nothing saved.
  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return UserProfile(
      preferredStyle: prefs.getString(_keyStyle) ?? 'casual',
      favoriteColors:
          prefs.getString(_keyColors)?.split(',') ?? ['blue', 'black', 'white'],
      defaultFormality: prefs.getInt(_keyFormality) ?? 3,
      city: prefs.getString(_keyCity) ?? 'San Jose',
    );
  }

  /// Save profile to disk.
  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyStyle, profile.preferredStyle);
    await prefs.setString(_keyColors, profile.favoriteColors.join(','));
    await prefs.setInt(_keyFormality, profile.defaultFormality);
    await prefs.setString(_keyCity, profile.city);
  }
}
