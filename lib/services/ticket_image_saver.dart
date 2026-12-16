import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

class TicketImageSaver {
  TicketImageSaver._();

  static const MethodChannel _channel = MethodChannel(
    'com.example.viet_du_ky/media_store',
  );

  static String sanitizeFileName(String orderCode) {
    final cleaned = orderCode
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = cleaned.isEmpty ? 'ticket' : cleaned;
    return 'ETicket_$suffix.png';
  }

  /// Chụp widget được bọc bởi [RepaintBoundary] gắn với [boundaryKey] và lưu
  /// thành file PNG vào Thư viện ảnh Android (`Pictures/VietDuKy`).
  static Future<String> saveBoundaryToGallery({
    required GlobalKey boundaryKey,
    required String orderCode,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Chức năng lưu vào thư viện ảnh hiện hỗ trợ trên ứng dụng Android.',
      );
    }

    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Không thể chụp nội dung vé để lưu ảnh.');
    }

    final ui.Image image = await renderObject.toImage(pixelRatio: 3.0);
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    image.dispose();

    if (byteData == null) {
      throw StateError('Không thể mã hóa ảnh PNG cho vé điện tử.');
    }

    final bytes = byteData.buffer.asUint8List();
    final fileName = sanitizeFileName(orderCode);
    try {
      final savedPath = await _channel.invokeMethod<String>('savePngToGallery', {
        'bytes': bytes,
        'fileName': fileName,
      });
      return savedPath ?? 'Pictures/VietDuKy/$fileName';
    } on MissingPluginException {
      throw StateError(
        'Ứng dụng đang chạy bản build cũ chưa có kênh lưu ảnh Android. '
        'Hãy bấm q dừng "flutter run" và chạy lại "flutter run" để cài lại APK mới.',
      );
    }
  }
}
