/// ──────────────────────────────────────────────
/// ContextData — snapshot of right-now signals
/// ──────────────────────────────────────────────
/// Combines weather API data + device clock + user
/// occasion selection into one object the engine uses.
/// CS 125 component: CONTEXT
/// ──────────────────────────────────────────────

class ContextData {
  final double temperature; // °C
  final String condition; // sunny, cloudy, rainy, snowy
  final int month; // 1-12
  final int hour; // 0-23
  final bool isWeekday;
  final String occasion; // everyday, work, date, workout, party

  ContextData({
    required this.temperature,
    required this.condition,
    required this.month,
    required this.hour,
    required this.isWeekday,
    this.occasion = 'everyday',
  });

  /// Helper: current season from month
  String get season {
    if (month >= 3 && month <= 5) return 'spring';
    if (month >= 6 && month <= 8) return 'summer';
    if (month >= 9 && month <= 11) return 'fall';
    return 'winter';
  }

  /// Quick factory using the device clock + weather result
  factory ContextData.now({
    required double temperature,
    required String condition,
    String occasion = 'everyday',
  }) {
    final now = DateTime.now();
    return ContextData(
      temperature: temperature,
      condition: condition,
      month: now.month,
      hour: now.hour,
      isWeekday: now.weekday <= 5,
      occasion: occasion,
    );
  }

  /// Fallback when weather API is unavailable
  factory ContextData.fallback({String occasion = 'everyday'}) {
    final now = DateTime.now();
    return ContextData(
      temperature: 20.0, // assume mild (~20°C)
      condition: 'sunny',
      month: now.month,
      hour: now.hour,
      isWeekday: now.weekday <= 5,
      occasion: occasion,
    );
  }

  @override
  String toString() =>
      'Context(${temperature.round()}°C, $condition, $occasion, '
      'month=$month, hour=$hour, weekday=$isWeekday)';
}
