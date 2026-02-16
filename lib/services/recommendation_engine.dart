import '../models/clothing_item.dart';
import '../models/context_data.dart';
import '../models/user_profile.dart';

/// ──────────────────────────────────────────────
/// RecommendationEngine — the scoring brain
/// ──────────────────────────────────────────────
/// Scores every wardrobe item against current context
/// and user profile, then assembles a full outfit from
/// the top-scoring item in each clothing category.
///
/// CS 125 component: RECOMMENDATION / SEARCH ENGINE
///
/// Weight breakdown:
///   Weather fit   30%
///   Formality     25%
///   Preference    25%
///   Season        10%
///   Variety       10%
/// ──────────────────────────────────────────────

class ScoredItem {
  final ClothingItem item;
  final double score;
  final String explanation; // human-readable "why"

  ScoredItem({
    required this.item,
    required this.score,
    required this.explanation,
  });
}

class OutfitRecommendation {
  final List<ScoredItem> items; // one per category used
  final double overallScore;
  final String summary; // e.g. "Great for a rainy work day"

  OutfitRecommendation({
    required this.items,
    required this.overallScore,
    required this.summary,
  });
}

class RecommendationEngine {
  // ── Weight constants (tweak to experiment!) ──
  static const double wWeather = 0.30;
  static const double wFormality = 0.25;
  static const double wPreference = 0.25;
  static const double wSeason = 0.10;
  static const double wVariety = 0.10;

  /// Score a single item. Returns 0.0–1.0
  double scoreItem(
    ClothingItem item,
    UserProfile profile,
    ContextData ctx,
  ) {
    double score = 0.0;
    score += _weatherScore(item, ctx.temperature, ctx.condition) * wWeather;
    score += _formalityScore(item, ctx.occasion, ctx.isWeekday) * wFormality;
    score += _preferenceScore(item, profile) * wPreference;
    score += _seasonScore(item, ctx.month) * wSeason;
    score += _varietyScore(item) * wVariety;
    return score.clamp(0.0, 1.0);
  }

  /// Build a complete outfit from a list of wardrobe items.
  OutfitRecommendation recommend(
    List<ClothingItem> wardrobe,
    UserProfile profile,
    ContextData ctx,
  ) {
    // 1. Score every item
    final scored = wardrobe.map((item) {
      final s = scoreItem(item, profile, ctx);
      final why = _buildExplanation(item, profile, ctx);
      return ScoredItem(item: item, score: s, explanation: why);
    }).toList();

    // 2. Group by type, pick best from each
    final categories = ['top', 'bottom', 'shoes'];
    // Add jacket if cold (<15°C) or rainy
    if (ctx.temperature < 15 || ctx.condition == 'rainy' || ctx.condition == 'snowy') {
      categories.add('jacket');
    }

    final outfit = <ScoredItem>[];
    for (final cat in categories) {
      final group = scored.where((s) => s.item.type == cat).toList();
      if (group.isEmpty) continue;
      group.sort((a, b) => b.score.compareTo(a.score));
      outfit.add(group.first);
    }

    // 3. Overall score = average of selected items
    final overall = outfit.isEmpty
        ? 0.0
        : outfit.map((s) => s.score).reduce((a, b) => a + b) / outfit.length;

    // 4. Build summary
    final summary = _buildSummary(ctx);

    return OutfitRecommendation(
      items: outfit,
      overallScore: overall,
      summary: summary,
    );
  }

  // ─────────── Sub-score functions ───────────

  /// Weather: penalise heavy clothes in heat, light clothes in cold.
  double _weatherScore(ClothingItem item, double tempC, String condition) {
    double score = 0.5; // neutral start

    // Temperature logic (°C)
    if (tempC > 27) {
      // Hot (>27°C) — prefer light items
      score += (item.type == 'top' && item.formality <= 2) ? 0.3 : -0.1;
      score += (item.season == 'summer') ? 0.2 : 0.0;
    } else if (tempC < 10) {
      // Cold (<10°C) — prefer warm layers
      score += (item.type == 'jacket') ? 0.3 : 0.0;
      score += (item.season == 'winter' || item.season == 'fall') ? 0.2 : -0.1;
    } else {
      // Mild
      score += 0.2;
    }

    // Rain bonus for certain items
    if (condition == 'rainy') {
      if (item.type == 'jacket') score += 0.2;
      if (item.type == 'shoes' && item.color == 'black') score += 0.1; // dark shoes
    }

    return score.clamp(0.0, 1.0);
  }

  /// Formality: match item formality to occasion.
  double _formalityScore(ClothingItem item, String occasion, bool isWeekday) {
    int target;
    switch (occasion) {
      case 'work':
        target = isWeekday ? 4 : 3;
        break;
      case 'date':
        target = 4;
        break;
      case 'party':
        target = 3;
        break;
      case 'workout':
        target = 1;
        break;
      default: // everyday
        target = isWeekday ? 3 : 2;
    }

    final diff = (item.formality - target).abs();
    // 0 diff → 1.0,  1 diff → 0.7,  2 diff → 0.4, etc.
    return (1.0 - diff * 0.3).clamp(0.0, 1.0);
  }

  /// Preference: boost items matching user's favorite colors/style.
  double _preferenceScore(ClothingItem item, UserProfile profile) {
    double score = 0.5;
    if (profile.favoriteColors.contains(item.color)) {
      score += 0.3;
    }
    // Style alignment (simplified)
    if (profile.preferredStyle == 'casual' && item.formality <= 2) score += 0.2;
    if (profile.preferredStyle == 'formal' && item.formality >= 4) score += 0.2;
    if (profile.preferredStyle == 'smart-casual' &&
        item.formality >= 2 &&
        item.formality <= 4) score += 0.2;
    return score.clamp(0.0, 1.0);
  }

  /// Season: items tagged for the current season score higher.
  double _seasonScore(ClothingItem item, int month) {
    final currentSeason = _monthToSeason(month);
    if (item.season == 'all') return 0.7;
    if (item.season == currentSeason) return 1.0;
    // Adjacent seasons still okay
    final adjacent = _adjacentSeasons(currentSeason);
    if (adjacent.contains(item.season)) return 0.4;
    return 0.1; // opposite season
  }

  /// Variety: items not worn recently score higher.
  double _varietyScore(ClothingItem item) {
    if (item.lastWorn == null) return 0.8; // never worn → fresh pick
    final daysSince = DateTime.now().difference(item.lastWorn!).inDays;
    if (daysSince >= 7) return 1.0;
    if (daysSince >= 3) return 0.6;
    if (daysSince >= 1) return 0.3;
    return 0.1; // worn today
  }

  // ─────────── Helpers ───────────

  String _monthToSeason(int month) {
    if (month >= 3 && month <= 5) return 'spring';
    if (month >= 6 && month <= 8) return 'summer';
    if (month >= 9 && month <= 11) return 'fall';
    return 'winter';
  }

  List<String> _adjacentSeasons(String season) {
    switch (season) {
      case 'spring':
        return ['winter', 'summer'];
      case 'summer':
        return ['spring', 'fall'];
      case 'fall':
        return ['summer', 'winter'];
      case 'winter':
        return ['fall', 'spring'];
      default:
        return [];
    }
  }

  /// Build a short human-readable explanation for why an item was chosen.
  String _buildExplanation(
    ClothingItem item,
    UserProfile profile,
    ContextData ctx,
  ) {
    final reasons = <String>[];

    // Top reason: weather
    if (ctx.temperature > 27 && (item.season == 'summer' || item.formality <= 2)) {
      reasons.add('perfect for the heat');
    } else if (ctx.temperature < 10 && (item.season == 'winter' || item.type == 'jacket')) {
      reasons.add('keeps you warm');
    }
    if (ctx.condition == 'rainy' && item.type == 'jacket') {
      reasons.add('rain protection');
    }

    // Formality match
    if (ctx.occasion == 'work' && item.formality >= 3) {
      reasons.add('work-appropriate');
    } else if (ctx.occasion == 'workout' && item.formality <= 2) {
      reasons.add('great for working out');
    }

    // Color preference
    if (profile.favoriteColors.contains(item.color)) {
      reasons.add('one of your favorite colors');
    }

    // Variety
    if (item.lastWorn == null) {
      reasons.add('fresh pick — never worn before');
    }

    if (reasons.isEmpty) reasons.add('solid all-around choice');
    return reasons.take(2).join(' · ');
  }

  /// Build overall outfit summary.
  String _buildSummary(ContextData ctx) {
    final weather = ctx.temperature > 27
        ? 'hot'
        : ctx.temperature < 10
            ? 'cold'
            : 'mild';
    final parts = <String>[];
    parts.add('${ctx.temperature.round()}°C & ${ctx.condition}');
    if (ctx.occasion != 'everyday') parts.add(ctx.occasion);
    if (ctx.isWeekday) {
      parts.add('weekday');
    } else {
      parts.add('weekend');
    }
    return 'Outfit for a $weather ${parts.join(', ')} look';
  }
}
