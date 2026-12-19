import 'package:aurora_sounds/app/theme.dart';
import 'package:aurora_sounds/models/app_settings.dart';
import 'package:aurora_sounds/models/audio_track.dart';
import 'package:aurora_sounds/widgets/metadata_dialog.dart';
import 'package:aurora_sounds/widgets/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpDialog(
  WidgetTester tester,
  Widget dialog,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildAuroraTheme(),
      home: Scaffold(body: Center(child: dialog)),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('settings dialog fits at default and minimum window sizes',
      (tester) async {
    for (final size in const [Size(1180, 860), Size(960, 700)]) {
      await _pumpDialog(
        tester,
        const SettingsDialog(settings: AppSettings()),
        size,
      );
    }
  });

  testWidgets('metadata dialog fits at default and minimum window sizes',
      (tester) async {
    final track = AudioTrack(
      path: r'C:\music\sample.mp3',
      name: 'sample.mp3',
      size: 1024,
      dateAdded: DateTime(2026),
    )
      ..title = 'A sample title'
      ..artist = 'A sample artist'
      ..album = 'A sample album'
      ..genre = 'Electronic'
      ..lyrics = '[00:01.00]Line';

    for (final size in const [Size(1180, 860), Size(960, 700)]) {
      await _pumpDialog(
        tester,
        MetadataEditorDialog(track: track),
        size,
      );
    }
  });
}
