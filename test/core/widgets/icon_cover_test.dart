import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/widgets/media/icon_cover.dart';

void main() {
  Widget buildTestableWidget({required IconData icon}) => MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 200,
        height: 200,
        child: IconCover(icon: icon),
      ),
    ),
  );

  testWidgets('draws the provided icon', (tester) async {
    await tester.pumpWidget(
      buildTestableWidget(icon: Icons.favorite_rounded),
    );
    await tester.pump();

    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
  });

  testWidgets('fills the available box', (tester) async {
    await tester.pumpWidget(buildTestableWidget(icon: Icons.album_rounded));
    await tester.pump();

    expect(tester.getSize(find.byType(IconCover)), const Size(200, 200));
  });
}
