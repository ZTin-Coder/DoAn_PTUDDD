import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class DirectionsException implements Exception {
  final String message;

  const DirectionsException(this.message);

  @override
  String toString() => message;
}

class DirectionsService {
  /// Lấy vị trí hiện tại rồi mở Google Maps với điểm xuất phát và điểm đến.
  Future<void> chiDuongDenDiaDiem(double destLat, double destLng) async {
    try {
      if (!destLat.isFinite ||
          !destLng.isFinite ||
          destLat < -90 ||
          destLat > 90 ||
          destLng < -180 ||
          destLng > 180) {
        throw const DirectionsException('Tọa độ điểm đến không hợp lệ.');
      }

      // Kiểm tra GPS trước khi hỏi quyền hoặc lấy vị trí.
      final isLocationServiceEnabled =
          await Geolocator.isLocationServiceEnabled();
      if (!isLocationServiceEnabled) {
        throw const DirectionsException(
          'Dịch vụ định vị đang tắt. Hãy bật GPS rồi thử lại.',
        );
      }

      // Nếu chưa có quyền, yêu cầu người dùng cấp quyền khi đang dùng ứng dụng.
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw const DirectionsException(
          'Bạn đã từ chối quyền vị trí. Hãy cấp quyền để sử dụng chỉ đường.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const DirectionsException(
          'Quyền vị trí bị từ chối vĩnh viễn. Hãy bật quyền vị trí trong '
          'Cài đặt ứng dụng rồi thử lại.',
        );
      }
      if (permission == LocationPermission.unableToDetermine) {
        throw const DirectionsException(
          'Không xác định được quyền vị trí. Hãy kiểm tra cài đặt quyền của ứng dụng.',
        );
      }

      // Lấy tọa độ GPS hiện tại để dùng làm điểm xuất phát.
      final currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      final directionsUri = Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'origin': '${currentPosition.latitude},${currentPosition.longitude}',
        'destination': '$destLat,$destLng',
        'travelmode': 'driving',
        'dir_action': 'navigate',
      });

      // Mở Google Maps nếu đã cài; URL web sẽ được hệ điều hành xử lý thay thế.
      final launched = await launchUrl(
        directionsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw const DirectionsException(
          'Không mở được Google Maps hoặc trình duyệt để chỉ đường.',
        );
      }
    } on DirectionsException {
      rethrow;
    } on TimeoutException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const DirectionsException(
        'Không lấy được vị trí trong thời gian cho phép. Hãy kiểm tra GPS và thử lại.',
      );
    } on PlatformException catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const DirectionsException(
        'Thiết bị không thể truy cập vị trí. Hãy kiểm tra cài đặt GPS và quyền ứng dụng.',
      );
    } catch (error, stackTrace) {
      _logFailure(error, stackTrace);
      throw const DirectionsException(
        'Đã xảy ra lỗi khi lấy vị trí hoặc mở ứng dụng bản đồ.',
      );
    }
  }

  void _logFailure(Object error, StackTrace stackTrace) {
    debugPrint('DirectionsService error: $error\n$stackTrace');
  }
}
