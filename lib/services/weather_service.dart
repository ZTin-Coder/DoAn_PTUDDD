import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CurrentWeather {
  const CurrentWeather({
    required this.temperature,
    required this.weatherCode,
  });

  final double temperature;
  final int weatherCode;

  String get icon {
    switch (weatherCode) {
      case 0:
        return '☀️';
      case 1:
        return '🌤️';
      case 2:
        return '⛅';
      case 3:
        return '☁️';
      case 45:
      case 48:
        return '🌫️';
      case 51:
      case 53:
      case 55:
        return '🌦️';
      case 56:
      case 57:
      case 61:
      case 63:
      case 65:
      case 66:
      case 67:
      case 80:
      case 81:
      case 82:
        return '🌧️';
      case 71:
      case 73:
      case 75:
      case 77:
      case 85:
      case 86:
        return '❄️';
      case 95:
      case 96:
      case 99:
        return '⛈️';
      default:
        return '🌡️';
    }
  }

  String get displayText => '$icon ${temperature.round()}°C';
}

class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  static final WeatherService instance = WeatherService();

  final http.Client _client;
  final Map<String, CurrentWeather> _cache = {};
  final Map<String, Future<CurrentWeather>> _inFlightRequests = {};

  Future<CurrentWeather> getCurrentWeather(
    double latitude,
    double longitude,
  ) async {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Tọa độ địa danh không hợp lệ.');
    }

    final cacheKey =
        '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';
    final cachedWeather = _cache[cacheKey];
    if (cachedWeather != null) return cachedWeather;

    final pendingRequest = _inFlightRequests[cacheKey];
    if (pendingRequest != null) return pendingRequest;

    final request = _fetchWeather(latitude, longitude);
    _inFlightRequests[cacheKey] = request;
    try {
      final weather = await request;
      _cache[cacheKey] = weather;
      return weather;
    } finally {
      _inFlightRequests.remove(cacheKey);
    }
  }

  Future<CurrentWeather> _fetchWeather(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current_weather': 'true',
    });

    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw WeatherApiException(
          'Open-Meteo returned HTTP ${response.statusCode}.',
        );
      }

      final decodedBody = jsonDecode(response.body);
      if (decodedBody is! Map<String, dynamic>) {
        throw const FormatException(
            'Open-Meteo response is not a JSON object.');
      }

      final currentWeather = decodedBody['current_weather'];
      if (currentWeather is! Map<String, dynamic>) {
        throw const FormatException(
          'Open-Meteo response has no current_weather object.',
        );
      }

      final temperature = currentWeather['temperature'];
      final weatherCode = currentWeather['weathercode'];
      if (temperature is! num || weatherCode is! num) {
        throw const FormatException(
          'Open-Meteo response has invalid current weather values.',
        );
      }

      return CurrentWeather(
        temperature: temperature.toDouble(),
        weatherCode: weatherCode.toInt(),
      );
    } catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      rethrow;
    }
  }

  void _logFailure(Object error, StackTrace stackTrace) {
    debugPrint('WeatherService error: $error\n$stackTrace');
  }
}

class WeatherApiException implements Exception {
  const WeatherApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
