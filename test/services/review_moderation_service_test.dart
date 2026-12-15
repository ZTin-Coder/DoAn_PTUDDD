import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/services/review_moderation_service.dart';

void main() {
  test('rejects empty or whitespace review locally without calling AI', () async {
    var called = false;
    final service = ReviewModerationService(
      rawGenerator: (_) async {
        called = true;
        return '{}';
      },
    );

    final result = await service.checkReview('   \n  ');

    expect(called, isFalse);
    expect(result.status, 'REJECTED');
    expect(result.isViolated, isTrue);
    expect(result.violationTypes, contains('irrelevant_or_gibberish'));
  });

  test('rejects repeated character gibberish locally without calling AI',
      () async {
    var called = false;
    final service = ReviewModerationService(
      rawGenerator: (_) async {
        called = true;
        return '{}';
      },
    );

    final result = await service.checkReview('aaaaaaaaaa');

    expect(called, isFalse);
    expect(result.status, 'REJECTED');
    expect(result.isViolated, isTrue);
    expect(result.violationTypes, contains('irrelevant_or_gibberish'));
  });

  test('parses APPROVED JSON response and formats admin note', () async {
    String? capturedPrompt;
    final service = ReviewModerationService(
      rawGenerator: (prompt) async {
        capturedPrompt = prompt;
        return jsonEncode({
          'status': 'APPROVED',
          'is_violated': false,
          'violation_types': <String>[],
          'severity': 'none',
          'confidence': 0.96,
          'reason': 'Đánh giá phản ánh trải nghiệm thực tế hợp lệ.',
        });
      },
    );

    final result = await service.checkReview('Giao chậm nhưng cảnh rất đẹp.');

    expect(capturedPrompt, '<review>Giao chậm nhưng cảnh rất đẹp.</review>');
    expect(result.status, 'APPROVED');
    expect(result.isViolated, isFalse);
    expect(result.isFallback, isFalse);
    expect(
      result.toAdminModerationNote(),
      '[AI: Hợp lệ • 96%] Đánh giá phản ánh trải nghiệm thực tế hợp lệ.',
    );
  });

  test('parses markdown-fenced REJECTED JSON and maps Vietnamese labels',
      () async {
    final service = ReviewModerationService(
      rawGenerator: (_) async => '''```json
{
  "status": "REJECTED",
  "is_violated": true,
  "violation_types": ["profanity", "harassment"],
  "severity": "high",
  "confidence": 1.0,
  "reason": "Đánh giá chứa từ ngữ thô tục và xúc phạm nhân viên."
}
```''',
    );

    final result = await service.checkReview('Dịch vụ như cái đb, lũ ngu');

    expect(result.status, 'REJECTED');
    expect(result.isViolated, isTrue);
    expect(result.severity, 'high');
    expect(result.violationLabels, [
      'Từ ngữ thô tục / chửi thề',
      'Xúc phạm / đe dọa cá nhân',
    ]);
  });

  test('falls back to FLAGGED when generator throws', () async {
    final service = ReviewModerationService(
      rawGenerator: (_) async => throw Exception('Quota exceeded'),
    );

    final result = await service.checkReview('Tour ổn, hướng dẫn viên nhiệt tình.');

    expect(result.status, 'FLAGGED');
    expect(result.isFallback, isTrue);
    expect(result.toAdminModerationNote(), startsWith('[AI: Chưa quét được]'));
  });

  test('surfaces App Check guidance when 401/App Check error occurs', () async {
    final service = ReviewModerationService(
      rawGenerator: (_) async =>
          throw Exception('401 UNAUTHENTICATED: Firebase App Check token is invalid.'),
    );

    final result = await service.checkReview('Cảnh đẹp, đáng trải nghiệm.');

    expect(result.status, 'FLAGGED');
    expect(result.isFallback, isTrue);
    expect(result.reason, contains('App Check'));
  });
}
