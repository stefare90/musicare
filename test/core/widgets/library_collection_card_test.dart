import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_are/core/l10n/app_localizations.dart';
import 'package:music_are/core/widgets/library/library_collection_card.dart';
import 'package:music_are/core/widgets/media/icon_cover.dart';

void main() {
  testWidgets('uses IconCover for the artwork-less collection cover', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 160,
              height: 400,
              child: LibraryCollectionCard(
                icon: Icons.favorite_rounded,
                title: 'Liked Songs',
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final cover = tester.widget<IconCover>(find.byType(IconCover));
    expect(cover.icon, Icons.favorite_rounded);
    expect(tester.getSize(find.byType(IconCover)), const Size(160, 160));
  });
}
