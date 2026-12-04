import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:smart_landmarks/main.dart';

void main() {
  testWidgets('Smart Landmarks app renders successfully',
          (WidgetTester tester) async {
        await tester.pumpWidget(const SmartLandmarksApp());

        expect(find.byType(MaterialApp), findsOneWidget);
      });
}
