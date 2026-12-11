import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yesplaymusic/data.dart';
import 'package:yesplaymusic/music/models.dart' as m;
import 'package:yesplaymusic/music/source.dart';
import 'package:yesplaymusic/state.dart';

/// When like returns is decided by the test.
class _LikeSource extends Source {
  @override
  final info = const m.SourceInfo(id: 'likes', name: 'Likes');

  @override
  final ops = {Op.like};

  final calls = <bool>[];
  final pending = <Completer<void>>[];

  @override
  Future<void> like(String id, bool on) {
    calls.add(on);
    final c = Completer<void>();
    pending.add(c);
    return c.future;
  }
}

/// A streaming-style source whose library is its liked songs.
class _LikedLibrarySource extends Source {
  @override
  final info = const m.SourceInfo(id: 'library-likes', name: 'Library Likes');

  @override
  final ops = {Op.liked, Op.savedAlbums, Op.isLiked};

  final asked = <String>[];

  @override
  Future<m.TrackPage> liked({int offset = 0}) async => m.TrackPage(
    tracks: const [
      m.Track(id: 's1', name: 'Song 1', duration: 1000),
      m.Track(id: 's2', name: 'Song 2', duration: 1000),
    ],
    more: false,
  );

  @override
  Future<List<m.Album>> savedAlbums({int offset = 0}) async => const [];

  @override
  Future<Map<String, bool>> isLiked(List<String> ids) async {
    asked.addAll(ids);
    return {for (final id in ids) id: true};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppState app;
  late _LikeSource src;
  final t = Track.of(
    const m.Track(id: 's1', name: 'Song', source: 'likes', duration: 1000),
  );

  setUp(() {
    app = AppState();
    src = _LikeSource();
    app.sources.add(src);
  });
  tearDown(() => app.dispose());

  test('toggleLike: 请求没回来时再点不理', () async {
    app.toggleLike(t);
    expect(app.liked, contains(t.key));
    app.toggleLike(t);
    app.toggleLike(t);
    expect(src.calls, [true]);
    expect(app.liked, contains(t.key));

    src.pending.single.complete();
    await pumpEventQueue();
    app.toggleLike(t);
    expect(src.calls, [true, false]);
    expect(app.liked, isNot(contains(t.key)));
    src.pending.last.complete();
    await pumpEventQueue();
  });

  test('toggleLike: 失败回滚后可以再点', () async {
    app.toggleLike(t);
    src.pending.single.completeError(SourceError(SourceErrorKind.failed, 'x'));
    await pumpEventQueue();
    expect(app.liked, isNot(contains(t.key)));
    app.toggleLike(t);
    expect(src.calls, [true, true]);
    src.pending.last.complete();
    await pumpEventQueue();
  });

  test('加载音乐库时向音源询问收藏状态', () async {
    final source = _LikedLibrarySource();
    app.sources.add(source);
    app.clearQueue();
    app.setSource('library-likes');
    final lib = app.library!;
    await pumpEventQueue();

    expect(lib.tracks.map((t) => t.ref!.id), ['s1', 's2']);
    expect(app.liked, containsAll(lib.tracks.map((t) => t.key)));
    expect(source.asked, ['s1', 's2']);
  });
}
