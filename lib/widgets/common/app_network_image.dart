import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:viet_du_ky/utils/app_colors.dart';

class AppNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? fallbackWidget;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackWidget,
  });

  @override
  Widget build(BuildContext context) {
    Widget child;
    final path = imageUrl?.trim() ?? '';

    if (path.isEmpty) {
      child = _buildFallback();
    } else if (path.startsWith('vdkimg:')) {
      // Small review thumbnail stored with the review; no Cloud Storage required.
      try {
        if (path.length > 120007) throw const FormatException('Ảnh quá lớn');
        child = Image.memory(
          base64Decode(path.substring(7)),
          cacheWidth: 640,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildFallback(),
        );
      } catch (_) {
        child = _buildFallback();
      }
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      child = Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, widget, progress) {
          if (progress == null) return widget;
          return Container(
            width: width,
            height: height,
            color: AppColors.surfaceContainerHigh,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildFallback(),
      );
    } else {
      final file = File(path);
      if (file.existsSync()) {
        child = Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildFallback(),
        );
      } else {
        child = _buildFallback();
      }
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }

  Widget _buildFallback() {
    if (fallbackWidget != null) return fallbackWidget!;
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryContainer,
            AppColors.secondary,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.landscape_rounded,
        size: (width != null && width! < 60) ? 20 : 34,
        color: AppColors.primaryFixed.withOpacity(0.85),
      ),
    );
  }
}
