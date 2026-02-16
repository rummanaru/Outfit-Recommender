import 'dart:convert';
import 'package:http/http.dart' as http;

/// ──────────────────────────────────────────────
/// WeatherService — fetches current weather
/// ──────────────────────────────────────────────
/// Uses OpenWeatherMap free-tier API.
/// CS 125 component: CONTEXT (implicit signal)
///
/// ⚠  Replace the API key below with your own:
///    https://openweathermap.org/appid
/// ──────────────────────────────────────────────

class WeatherResult {
  final double temperatureC; // °C
  final String condition; // sunny, cloudy, rainy, snowy

  WeatherResult({required this.temperatureC, required this.condition});
}

class WeatherService {
  // ── PUT YOUR OWN KEY HERE ──
  static const String _apiKey = 'YOUR_API_KEY_HERE';
  static const String _baseUrl =
      'https://api.openweathermap.org/data/2.5/weather';

  /// Fetch current weather for [city]. Returns null on failure.
  Future<WeatherResult?> getCurrentWeather(String city) async {
    try {
      final url = Uri.parse(
        '$_baseUrl?q=$city&appid=$_apiKey&units=metric',
      );
      final response = await http.get(url).timeout(
        const Duration(seconds: 5),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final temp = (data['main']['temp'] as num).toDouble();
        final weatherId = data['weather'][0]['id'] as int;
        final condition = _mapCondition(weatherId);
        return WeatherResult(temperatureC: temp, condition: condition);
      }
    } catch (e) {
      // Network error or timeout — caller uses fallback
      print('Weather fetch failed: $e');
    }
    return null;
  }

  /// Map OpenWeatherMap condition codes → simple labels.
  /// Full list: https://openweathermap.org/weather-conditions
  String _mapCondition(int id) {
    if (id >= 200 && id < 600) return 'rainy'; // thunderstorm, drizzle, rain
    if (id >= 600 && id < 700) return 'snowy';
    if (id >= 700 && id < 800) return 'cloudy'; // fog, mist, haze
    if (id == 800) return 'sunny'; // clear sky
    return 'cloudy'; // 801-804: clouds
  }
}
