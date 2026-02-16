/// ──────────────────────────────────────────────
/// ClothingItem — one piece in the user's wardrobe
/// ──────────────────────────────────────────────
/// Maps directly to the `clothing_items` SQLite table.
/// CS 125 component: INDEXED ITEMS
/// ──────────────────────────────────────────────

class ClothingItem {
  final int? id;
  final String name;
  final String type; // top, bottom, jacket, shoes, accessory
  final String color;
  final int formality; // 1 (very casual) → 5 (very formal)
  final String season; // spring, summer, fall, winter, all
  final String? imageUrl;
  final DateTime? lastWorn;

  ClothingItem({
    this.id,
    required this.name,
    required this.type,
    required this.color,
    this.formality = 3,
    this.season = 'all',
    this.imageUrl,
    this.lastWorn,
  });

  /// Convert from SQLite row → object
  factory ClothingItem.fromMap(Map<String, dynamic> map) {
    return ClothingItem(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      color: map['color'] as String,
      formality: map['formality'] as int? ?? 3,
      season: map['season'] as String? ?? 'all',
      imageUrl: map['image_url'] as String?,
      lastWorn: map['last_worn'] != null
          ? DateTime.tryParse(map['last_worn'] as String)
          : null,
    );
  }

  /// Convert object → SQLite row
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type,
      'color': color,
      'formality': formality,
      'season': season,
      'image_url': imageUrl,
      'last_worn': lastWorn?.toIso8601String(),
    };
  }

  /// Convenience copy-with
  ClothingItem copyWith({
    int? id,
    String? name,
    String? type,
    String? color,
    int? formality,
    String? season,
    String? imageUrl,
    DateTime? lastWorn,
  }) {
    return ClothingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      color: color ?? this.color,
      formality: formality ?? this.formality,
      season: season ?? this.season,
      imageUrl: imageUrl ?? this.imageUrl,
      lastWorn: lastWorn ?? this.lastWorn,
    );
  }

  @override
  String toString() => '$name ($type, $color)';
}
