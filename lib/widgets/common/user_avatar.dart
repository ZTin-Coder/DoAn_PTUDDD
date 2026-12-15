import 'package:flutter/material.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const UserAvatar({
    super.key,
    required this.imageUrl,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl?.trim();
    return AppNetworkImage(
      imageUrl: trimmed != null && trimmed.isNotEmpty ? trimmed : null,
      width: size,
      height: size,
      borderRadius: BorderRadius.circular(999),
      fallbackWidget: _DefaultPersonAvatar(size: size),
    );
  }
}

class _DefaultPersonAvatar extends StatelessWidget {
  final double size;

  const _DefaultPersonAvatar({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFFE4E8EB),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: const Alignment(0, 0.7),
        child: Icon(
          Icons.person_rounded,
          size: size * 0.84,
          color: const Color(0xFF94A0A8),
        ),
      ),
    );
  }
}
