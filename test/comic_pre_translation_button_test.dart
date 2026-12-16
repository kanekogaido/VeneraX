import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venera/foundation/appdata.dart';
import 'package:venera/pages/comic_details_page/comic_page.dart';
import 'package:venera/utils/translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AppTranslation.init);

  const history = Key('history');
  const siblingWidth = 74.0;
  const spacing = 8.0;
  final button = find.byType(ComicPreTranslationButton);

  for (final language in ['zh-CN', 'zh-TW', 'en-US']) {
    for (final scale in [1.0, 1.6]) {
      testWidgets('pre-translation stays on the same run at $language $scale', (
        tester,
      ) async {
        final original = appdata.settings['language'];
        addTearDown(() {
          appdata.settings['language'] = original;
        });
        appdata.settings['language'] = language;

        Future<void> render(
          double width,
          double? progress, {
          bool running = true,
        }) {
          return tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            const SizedBox(width: siblingWidth, height: 44),
                            ComicPreTranslationButton(
                              running: running,
                              progress: progress,
                              onPressed: () {},
                              onLongPressed: () {},
                            ),
                          ],
                        ),
                        const SizedBox(key: history, height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Find the actual wrap threshold instead of assuming a font width.
        await render(780, 1);
        final threshold = siblingWidth + spacing + tester.getSize(button).width;
        for (final delta in [-1.0, 1.0]) {
          final width = threshold + delta;
          await render(width, 1);
          final target = tester.getRect(button);
          final historyTop = tester.getTopLeft(find.byKey(history)).dy;
          expect(target.left, delta < 0 ? 0 : siblingWidth + spacing);
          for (final percent in [null, 0, 9, 10, 11, 88, 99, 100]) {
            await render(width, percent == null ? null : percent / 100);
            final label = 'Translating'.tl;
            final text = percent == null ? label : '$label $percent%';
            expect(find.text(text), findsOneWidget);
            expect(tester.getRect(button), target, reason: text);
            expect(tester.getTopLeft(find.byKey(history)).dy, historyTop);
          }
          await render(width, null, running: false);
          expect(find.text('Pre-translate'.tl), findsOneWidget);
          expect(tester.getRect(button), target);
          expect(tester.getTopLeft(find.byKey(history)).dy, historyTop);
        }
      });
    }
  }

  testWidgets('translation fits beside the two unchanged actions', (
    tester,
  ) async {
    final original = appdata.settings['language'];
    addTearDown(() {
      appdata.settings['language'] = original;
    });
    appdata.settings['language'] = 'zh-CN';
    const favorite = Key('favorite');
    const later = Key('later');
    for (final percent in [-1, 0, 9, 10, 99, 100]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 332,
              child: Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  const SizedBox(key: favorite, width: 80, height: 44),
                  const SizedBox(key: later, width: 100, height: 44),
                  ComicPreTranslationButton(
                    running: percent >= 0,
                    progress: percent < 0 ? null : percent / 100,
                    onPressed: () {},
                    onLongPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(favorite)),
        const Rect.fromLTWH(0, 0, 80, 44),
      );
      expect(
        tester.getRect(find.byKey(later)),
        const Rect.fromLTWH(88, 0, 100, 44),
      );
      expect(tester.getTopLeft(button), const Offset(196, 0));
      expect(tester.getTopRight(button).dx, lessThanOrEqualTo(332));
      expect(
        find.byIcon(Icons.translate_rounded),
        percent < 0 ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('only the live label is announced and gestures still work', (
    tester,
  ) async {
    var taps = 0;
    var longPresses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: ComicPreTranslationButton(
            running: true,
            progress: 0.09,
            onPressed: () => taps++,
            onLongPressed: () => longPresses++,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp(r'9%')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'100%')), findsNothing);
    await tester.tap(button);
    await tester.longPress(button);
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(longPresses, 1);
  });
}
