import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/widgets/common/user_avatar.dart';

void main() {
  testWidgets('renders default person icon when avatar url is null or empty',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              UserAvatar(imageUrl: null, size: 68),
              UserAvatar(imageUrl: '   ', size: 32),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.person_rounded), findsNWidgets(2));
  });
}
