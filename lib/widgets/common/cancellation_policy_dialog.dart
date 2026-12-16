import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/utils/app_colors.dart';

class CancellationPolicyDialog {
  CancellationPolicyDialog._();

  static Future<bool?> show(
    BuildContext context, {
    bool showAgreeButton = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(
              Icons.policy_outlined,
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Chính sách Đặt và Hủy Tour',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Khi đặt tour trên Việt Du Ký, bạn vui lòng nắm rõ các quy định đặt chỗ và hoàn tiền về Ví Du Ký Pay như sau:',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              _buildPolicyRule(
                badge: '100%',
                color: AppColors.secondary,
                title: 'Hủy vé khi chưa được duyệt (Chờ duyệt)',
                detail:
                    'Hoàn 100% số tiền đã thanh toán về Ví Du Ký Pay (và hoàn lại điểm Ký Sự đã đổi nếu có).',
              ),
              const SizedBox(height: 8),
              _buildPolicyRule(
                badge: '75%',
                color: AppColors.primary,
                title: 'Đã duyệt • Hủy trước khởi hành > 3 ngày',
                detail:
                    'Nếu hủy trước giờ khởi hành hơn 3 ngày (> 72 giờ), hoàn 75% số tiền về Ví Du Ký Pay.',
              ),
              const SizedBox(height: 8),
              _buildPolicyRule(
                badge: '50%',
                color: AppColors.tertiary,
                title: 'Đã duyệt • Hủy trước khởi hành 2 – 3 ngày',
                detail:
                    'Nếu hủy trước giờ khởi hành từ 2 ngày đến 3 ngày (48 – 72 giờ), hoàn 50% số tiền về Ví Du Ký Pay.',
              ),
              const SizedBox(height: 8),
              _buildPolicyRule(
                badge: '25%',
                color: AppColors.tertiary,
                title: 'Đã duyệt • Hủy trước khởi hành > 1 ngày',
                detail:
                    'Nếu hủy trước giờ khởi hành hơn 1 ngày nhưng dưới 2 ngày (24 – 48 giờ), hoàn 25% số tiền về Ví Du Ký Pay.',
              ),
              const SizedBox(height: 8),
              _buildPolicyRule(
                badge: '0%',
                color: AppColors.error,
                title: 'Đã duyệt • Hủy trong vòng 24 tiếng',
                detail:
                    'Nếu hủy trong vòng 24 giờ trước giờ khởi hành (≤ 24 giờ), không được hoàn lại tiền.',
              ),
              const SizedBox(height: 10),
              Text(
                'Lưu ý: Các đơn chọn thanh toán tiền mặt khi check-in chưa phát sinh giao dịch thu tiền nên khi hủy sẽ không hoàn tiền ví.',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: AppColors.outline,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Đóng'),
          ),
          if (showAgreeButton)
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Tôi đồng ý'),
            ),
        ],
      ),
    );
  }

  static Widget _buildPolicyRule({
    required String badge,
    required Color color,
    required String title,
    required String detail,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badge,
              style: GoogleFonts.beVietnamPro(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
