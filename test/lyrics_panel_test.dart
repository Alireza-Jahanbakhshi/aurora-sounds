import 'package:aurora_sounds/app/theme.dart';
import 'package:aurora_sounds/models/lyrics.dart';
import 'package:aurora_sounds/widgets/lyrics_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lyrics panel highlights and scrolls to the current line',
      (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final lyrics = Lyrics.parse(
      List.generate(40, (i) => '[00:${i.toString().padLeft(2, '0')}.00]Line $i')
          .join('\n'),
    );
    final currentIndex = ValueNotifier<int>(20);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAuroraTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 620,
              child: ValueListenableBuilder<int>(
                valueListenable: currentIndex,
                builder: (context, index, _) => LyricsPanel(
                  lyrics: lyrics,
                  currentIndex: index,
                  fontSize: 15,
                  showTimestamps: true,
                  autoScroll: true,
                  centered: true,
                  onSeek: (_) {},
                  onEdit: () {},
                  onAutoScrollChanged: (_) {},
                  onShowTimestampsChanged: (_) {},
                  onFontSizeChanged: (_) {},
                  onCenteredChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(LyricsPanel),
        matching: find.byType(Scrollable),
      ),
    );
    expect(scrollable.position.pixels, greaterThan(0));

    final activeStyle = tester.widget<AnimatedDefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Line 20'),
            matching: find.byType(AnimatedDefaultTextStyle),
          )
          .first,
    );
    expect(activeStyle.style.fontWeight, FontWeight.w700);
    expect(activeStyle.style.color, Colors.white);

    final panelRect = tester.getRect(find.byType(LyricsPanel));
    final lineRect = tester.getRect(find.text('Line 20'));
    expect(lineRect.top, greaterThan(panelRect.top));
    expect(lineRect.bottom, lessThan(panelRect.bottom));

    final offsetBefore = scrollable.position.pixels;
    currentIndex.value = 28;
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, greaterThan(offsetBefore));
    final nextStyle = tester.widget<AnimatedDefaultTextStyle>(
      find
          .ancestor(
            of: find.text('Line 28'),
            matching: find.byType(AnimatedDefaultTextStyle),
          )
          .first,
    );
    expect(nextStyle.style.fontWeight, FontWeight.w700);

    currentIndex.dispose();
  });
}
