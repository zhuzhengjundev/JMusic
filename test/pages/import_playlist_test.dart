// The imported song list fills the whole input card: the text field expands to
// the card's content height instead of stopping at a fixed number of lines.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yesplaymusic/pages/common.dart';
import 'package:yesplaymusic/pages/import_playlist.dart';
import 'package:yesplaymusic/state.dart';

import 'pages_smoke_test.dart' show appFor, prepareEnv;

void main() {
  setUpAll(prepareEnv);

  testWidgets('song list input fills its card', (t) async {
    final app = AppState();
    addTearDown(app.dispose);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFor(app, child: const ImportPlaylistPage()));
    await t.pump(const Duration(milliseconds: 300));

    // 200px card minus 12px vertical padding and 1px border on each side.
    final edit = t.getSize(find.byType(EditableText));
    expect(edit.height, t.getSize(find.byType(InputBox)).height);
    expect(edit.height, 174);
  });
}
