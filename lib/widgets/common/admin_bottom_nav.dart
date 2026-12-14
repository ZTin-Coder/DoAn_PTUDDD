import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_routes.dart';

class AdminBottomNav extends StatelessWidget {
  final int
      currentIndex; // 0: Tổng quan, 1: Tour & Điểm đến, 2: Đơn đặt, 3: Hệ thống

  const AdminBottomNav({
    super.key,
    required this.currentIndex,
  });

  void _onTapItem(BuildContext context, int index) {
    if (index == currentIndex) return;
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, AppRoutes.adminDashboard);
        break;
      case 1:
        Navigator.pushReplacementNamed(context, AppRoutes.tourManagement);
        break;
      case 2:
        Navigator.pushReplacementNamed(context, AppRoutes.bookingManagement);
        break;
      case 3:
        Navigator.pushReplacementNamed(context, AppRoutes.systemManagement);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final items = [
      {
        'label': 'Tổng quan',
        'icon': Icons.dashboard_outlined,
        'activeIcon': Icons.dashboard_rounded,
      },
      {
        'label': 'Tour & Điểm đến',
        'icon': Icons.map_outlined,
        'activeIcon': Icons.map_rounded,
      },
      {
        'label': 'Đơn đặt',
        'icon': Icons.confirmation_number_outlined,
        'activeIcon': Icons.confirmation_number_rounded,
      },
      {
        'label': 'Hệ thống',
        'icon': Icons.settings_outlined,
        'activeIcon': Icons.settings_rounded,
      },
    ];

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.only(
            left: 12,
            right: 12,
            top: 8,
            bottom: bottomPadding > 0 ? bottomPadding : 10,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withOpacity(0.92),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF104C3D).withOpacity(0.08),
                blurRadius: 30,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final isSelected = index == currentIndex;
              final item = items[index];
              return GestureDetector(
                onTap: () => _onTapItem(context, index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryContainer.withOpacity(0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected
                            ? item['activeIcon'] as IconData
                            : item['icon'] as IconData,
                        size: 22,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item['label'] as String,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 10,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
