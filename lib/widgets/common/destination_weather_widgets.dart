import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/services/weather_service.dart';

class DestinationSeasonBadge extends StatelessWidget {
  const DestinationSeasonBadge({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String text;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.beVietnamPro(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}

Widget? buildDestinationSeasonBadge(
  DestinationModel destination,
  CurrentWeather? weather,
) {
  final isOutdoor = destination.travelStyles
      .split(',')
      .map((style) => style.trim())
      .any(
        (style) =>
            style == 'Thiên nhiên hoang sơ' || style == 'Trekking leo núi',
      );

  if (isOutdoor && weather != null && weather.weatherCode >= 61) {
    return const DestinationSeasonBadge(
      text: '⚠️ Đang có mưa',
      backgroundColor: Color(0xFFFFF3E0),
      foregroundColor: Color(0xFFE65100),
    );
  }

  if (destination.thangLyTuong.contains(DateTime.now().month)) {
    final label = destination.nhanMuaDep?.trim();
    return DestinationSeasonBadge(
      text: label == null || label.isEmpty ? '✨ Mùa đẹp nhất' : label,
      backgroundColor: const Color(0xFFE8F3EE),
      foregroundColor: const Color(0xFF1B4332),
    );
  }

  return null;
}
