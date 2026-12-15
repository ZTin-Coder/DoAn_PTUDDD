import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:viet_du_ky/services/weather_service.dart';

void main() {
  test('fetches current weather once and caches it by coordinates', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      expect(request.url.host, 'api.open-meteo.com');
      expect(request.url.queryParameters['current_weather'], 'true');
      return http.Response(
        jsonEncode({
          'current_weather': {
            'temperature': 23.6,
            'weathercode': 1,
          },
        }),
        200,
      );
    });
    final service = WeatherService(client: client);

    final concurrentResults = await Future.wait([
      service.getCurrentWeather(20.9101, 107.1839),
      service.getCurrentWeather(20.9101, 107.1839),
    ]);
    final cachedResult = await service.getCurrentWeather(20.9101, 107.1839);

    expect(requestCount, 1);
    expect(concurrentResults.first.displayText, '🌤️ 24°C');
    expect(identical(concurrentResults.first, cachedResult), isTrue);
    client.close();
  });

  test('rejects invalid coordinates before making a request', () async {
    var requestCount = 0;
    final client = MockClient((_) async {
      requestCount++;
      return http.Response('{}', 200);
    });
    final service = WeatherService(client: client);

    await expectLater(
      service.getCurrentWeather(91, 107),
      throwsA(isA<ArgumentError>()),
    );

    expect(requestCount, 0);
    client.close();
  });
}
