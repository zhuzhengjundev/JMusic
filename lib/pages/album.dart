import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../cover_color.dart';
import '../data.dart';
import '../cache/requests.dart';
import '../l10n/l10n.dart';
import '../menus.dart';
import '../music/models.dart' as m;
import '../music/source.dart';
import '../shell.dart' show MiniPlayer;
import '../state.dart';
import '../theme.dart';
import '../ui.dart';
import 'common.dart';
import 'library.dart' show HeartSmall;

// Text on the right sits on a background taken from the cover, where solid gray clashes with the cover color; use white / black + opacity instead,
// which on pure black (light theme: pure white) matches the original P.muted / P.faint gray.
Color get _muted =>
    P.dark ? wa(161 / 255) : ba(1 - 82 / 255); // #A1A1AA / #52525B
Color get _faint =>
    P.dark ? wa(133 / 255) : ba(1 - 113 / 255); // #85858F / #71717A

class AlbumPage extends StatefulWidget {
  const AlbumPage({super.key, required this.id});
  final String id;

  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends State<AlbumPage> {
  late final ScrollController _tracksScroll;

  /// Height of the pinned phone bar, the size the cover shrinks to in it, and
  /// the font sizes its title and artist end at.
  static const _barH = 56.0;
  static const _barArt = 34.0;
  static const _barTitle = 15.0;
  static const _barArtist = 11.0;
  static const _barArtRect = Rect.fromLTWH(66, 11, _barArt, _barArt);
  static const _barTextLeft = 110.0;

  final _pageKey = GlobalKey();
  final _coverKey = GlobalKey();
  final _titleKey = GlobalKey();
  final _artistKey = GlobalKey();

  /// Cover, title and artist as laid out in the header, in scroll-content
  /// coordinates. Cached because they are unmounted once scrolled far away,
  /// while the shrink still needs to know where it started.
  Rect? _coverRect, _titleRect, _artistRect;

  /// Reads [key]'s box in this page's coordinates (page position plus the
  /// current scroll offset), so it stays valid at any scroll offset.
  Rect? _measure(GlobalKey key, double off) {
    final box = key.currentContext?.findRenderObject();
    final page = _pageKey.currentContext?.findRenderObject();
    if (box is! RenderBox ||
        page is! RenderBox ||
        !box.attached ||
        !page.attached ||
        !box.hasSize) {
      return null;
    }
    final topLeft = page.globalToLocal(box.localToGlobal(Offset.zero));
    return Rect.fromLTWH(
      topLeft.dx,
      topLeft.dy + off,
      box.size.width,
      box.size.height,
    );
  }

  /// Re-measures the header once layout settles; only rebuilds when the header
  /// geometry actually changed.
  void _measureHeader() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final off = _tracksScroll.hasClients ? _tracksScroll.offset : 0.0;
      final cover = _measure(_coverKey, off) ?? _coverRect;
      final title = _measure(_titleKey, off) ?? _titleRect;
      final artist = _measure(_artistKey, off) ?? _artistRect;
      if (cover == null || title == null || artist == null) return;
      if (_sameRect(cover, _coverRect) &&
          _sameRect(title, _titleRect) &&
          _sameRect(artist, _artistRect)) {
        return;
      }
      setState(() {
        _coverRect = cover;
        _titleRect = title;
        _artistRect = artist;
      });
    });
  }

  static bool _sameRect(Rect a, Rect? b) =>
      b != null &&
      (a.left - b.left).abs() < 0.5 &&
      (a.top - b.top).abs() < 0.5 &&
      (a.width - b.width).abs() < 0.5 &&
      (a.height - b.height).abs() < 0.5;

  /// Shrinks the header's cover and names into the bar as the page scrolls up,
  /// and back out again when scrolling down: a scroll-driven scale, no fading.
  Widget _morph(Album al) {
    final titleSize = al.title.length > 9 ? 26.0 : 32.0;
    return ListenableBuilder(
      listenable: _tracksScroll,
      builder: (context, _) {
        final cover = _coverRect;
        final title = _titleRect;
        final artist = _artistRect;
        if (cover == null || title == null || artist == null) {
          return const SizedBox.shrink();
        }
        final off = _tracksScroll.hasClients ? _tracksScroll.offset : 0.0;
        final from = cover.translate(0, -off);
        // Starts as the cover reaches the bar's edge, and ends once the artist
        // line below it has scrolled past too.
        final start = cover.top - _barH;
        final span = (artist.top + artist.height - cover.top).clamp(
          120.0,
          double.infinity,
        );
        final p = Curves.easeOutCubic.transform(
          ((off - start) / span).clamp(0.0, 1.0),
        );
        final art = Rect.lerp(from, _barArtRect, p)!;
        final artScale = art.width / cover.width;
        final titleScale = lerpDouble(1, _barTitle / titleSize, p)!;
        final artistScale = lerpDouble(1, _barArtist / 14, p)!;
        final titleH = title.height * (_barTitle / titleSize);
        final artistH = artist.height * (_barArtist / 14);
        final top = (_barH - titleH - 2 - artistH) / 2;
        final titlePos = Offset.lerp(
          Offset(title.left, title.top - off),
          Offset(_barTextLeft, top),
          p,
        )!;
        final artistPos = Offset.lerp(
          Offset(artist.left, artist.top - off),
          Offset(_barTextLeft, top + titleH + 2),
          p,
        )!;
        final radius = 20 * cover.width / 400;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: art.left,
              top: art.top,
              child: Transform.scale(
                scale: artScale,
                alignment: Alignment.topLeft,
                child: Container(
                  decoration: squircle(
                    radius,
                    shadows: [
                      BoxShadow(
                        color: ba(0.67),
                        blurRadius: 60 * cover.width / 400,
                        offset: Offset(0, 24 * cover.width / 400),
                        spreadRadius: -10 * cover.width / 400,
                      ),
                    ],
                  ),
                  child: Cover(
                    al.cover,
                    w: cover.width,
                    h: cover.height,
                    r: radius,
                  ),
                ),
              ),
            ),
            Positioned(
              left: titlePos.dx,
              top: titlePos.dy,
              child: Transform.scale(
                scale: titleScale,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: title.width,
                  child: CjkText(
                    al.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(titleSize, w: w900, f: F.wide, h: 1.05),
                  ),
                ),
              ),
            ),
            Positioned(
              left: artistPos.dx,
              top: artistPos.dy,
              child: Transform.scale(
                scale: artistScale,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: artist.width,
                  child: CjkText(
                    al.artist,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(14, w: w700, f: F.semi),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static (String, String) _identity(String id) {
    if (id.startsWith('@')) {
      final separator = id.indexOf('/');
      if (separator > 1) {
        return (id.substring(1, separator), id.substring(separator + 1));
      }
    }
    return ('local', id);
  }

  static String _restorationKey(String id) {
    final (source, album) = _identity(id);
    return scrollRestoreKey(['detail', 'album', source, album, 'tracks']);
  }

  @override
  void initState() {
    super.initState();
    _tracksScroll = RestoredScrollController(
      store: context.appRead.scrollMemory,
      restorationKey: _restorationKey(widget.id),
    );
  }

  @override
  void didUpdateWidget(AlbumPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _coverRect = null;
      _titleRect = null;
      _artistRect = null;
    }
    (_tracksScroll as RestoredScrollController).retune(
      _restorationKey(widget.id),
    );
  }

  @override
  void dispose() {
    _tracksScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = context.l10n;
    final al = app.albumOf(widget.id);
    if (al == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(40, 20, 40, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackBtn(onTap: app.back),
            const SizedBox(height: 48),
            tx(l.albumNotFound, 15, w: w600, c: P.faint),
          ],
        ),
      );
    }
    final saved = app.savedAlbums.contains(al.id);
    final kind = al.kind.isEmpty ? l.albumKindAlbum : al.kind;
    final rows = [
      for (final t in app.albumTracks(al.id) ?? const <Track>[]) (t, ''),
    ];
    final minutes = (rows.fold(0, (a, r) => a + r.$1.seconds) / 60).round();
    // Phones are too narrow for cover and track list side by side: stack them.
    if (mobileLayout) {
      // The wash runs up under the status bar, so the top edge isn't a strip of page background
      final topInset = MediaQuery.paddingOf(context).top;
      // Once the header geometry is known the page draws the cover, title and
      // artist itself, so they can shrink into the bar while the page scrolls
      final morphing =
          _coverRect != null && _titleRect != null && _artistRect != null;
      _measureHeader();
      return Stack(
        key: _pageKey,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -topInset,
            bottom: 0,
            child: CoverWash(coverId: al.cover),
          ),
          Positioned.fill(
            child: ListView(
              controller: _tracksScroll,
              padding: EdgeInsets.fromLTRB(
                20,
                64,
                20,
                160 + phoneChromeHeight(context),
              ),
              children: [
                Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.62,
                    child: Opacity(
                      opacity: morphing ? 0 : 1,
                      child: _AlbumCover(key: _coverKey, id: al.cover),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Opacity(
                  opacity: morphing ? 0 : 1,
                  child: tx(
                    al.title,
                    al.title.length > 9 ? 26 : 32,
                    key: _titleKey,
                    w: w900,
                    f: F.wide,
                    lines: 2,
                    h: 1.05,
                  ),
                ),
                const SizedBox(height: 6),
                tx(
                  al.year > 0 ? '$kind · ${al.year}' : kind,
                  12,
                  w: w700,
                  f: F.semi,
                  c: _muted,
                ),
                const SizedBox(height: 12),
                Tap(
                  onTap: al.artistRoute.isEmpty
                      ? null
                      : () => app.go(al.artistRoute),
                  builder: (_, h, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AlbumArtistAvatar(
                        image: al.artistImage,
                        route: al.artistRoute,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: AnimatedDefaultTextStyle(
                          duration: fast,
                          style: ts(
                            14,
                            w: w700,
                            f: F.semi,
                            c: h ? accent : P.ink,
                          ),
                          child: Opacity(
                            opacity: morphing ? 0 : 1,
                            child: CjkText(
                              al.artist,
                              key: _artistKey,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    PlayPill(
                      glass: true,
                      onTap: () => app.playAlbum(al.id, shuffled: false),
                    ),
                    const SizedBox(width: 10),
                    RoundBtn(
                      icon: 'shuffle',
                      tip: l.actionShuffle,
                      glass: true,
                      onTap: (_) => app.playAlbum(al.id, shuffled: true),
                    ),
                    const SizedBox(width: 10),
                    RoundBtn(
                      icon: saved ? 'heart-filled' : 'heart',
                      tip: saved ? l.actionUnsave : l.actionSaveAlbum,
                      on: saved,
                      glass: true,
                      onTap: (_) => app.toggleSaveAlbum(al),
                    ),
                    const SizedBox(width: 10),
                    RoundBtn(
                      icon: 'more',
                      tip: l.actionMore,
                      glass: true,
                      onTap: (ctx) => menuBelow(ctx, albumMenu(ctx, al)),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    tx(l.albumTracksTitle, 18, w: w700, f: F.semi),
                    const Spacer(),
                    tx(
                      l.albumTracksDuration(rows.length, minutes),
                      12,
                      w: w600,
                      c: _faint,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: P.line),
                const SizedBox(height: 8),
                for (var i = 0; i < rows.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: FadeIn(
                      delay: (i < 14 ? i : 14) * 20,
                      child: _AlbumTrackRow(
                        i: i,
                        track: rows[i].$1,
                        feat: rows[i].$2,
                        album: al,
                      ),
                    ),
                  ),
                const SizedBox(height: 22),
                tx(
                  _footer(al, l),
                  12,
                  w: w500,
                  c: _faint,
                  lines: null,
                  h: 1.67,
                ),
              ],
            ),
          ),
          // Pinned bar: the back button always stays, and the header's cover and
          // names shrink into it as they scroll up. It covers the status bar and
          // uses the page's washed colour so there is no seam, then fades out.
          Positioned(
            left: 0,
            right: 0,
            top: -topInset,
            height: topInset + _barH + 16,
            child: IgnorePointer(
              child: CoverTone(
                coverId: al.cover,
                builder: (context, pal) {
                  final solid = Color.alphaBlend(pal.deep, P.ground);
                  final edge = Color.alphaBlend(
                    pal.deep.withValues(alpha: 0.88),
                    P.ground,
                  );
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [solid, edge, edge.withValues(alpha: 0)],
                        stops: [
                          0,
                          (topInset + _barH) / (topInset + _barH + 16),
                          1,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned.fill(child: IgnorePointer(child: _morph(al))),
          Positioned(top: 8, left: 16, child: BackBtn(onTap: app.back, onWash: true)),
        ],
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Extend 96 to the left (sidebar 72 + page slide 24) and 24 to the right: the background reaches the window's
        // left edge, shows under the translucent sidebar, and fades and slides with the page, so no edge shows during page changes.
        Positioned(
          left: -96,
          right: -24,
          top: 0,
          bottom: 0,
          child: CoverWash(coverId: al.cover),
        ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 400,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: app.hasQueue ? MiniPlayer.bottomInset : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        BackBtn(onTap: app.back),
                        const SizedBox(height: 36),
                        Flexible(child: _AlbumCover(id: al.cover)),
                        const SizedBox(height: 16),
                        tx(
                          al.year > 0 ? '$kind · ${al.year}' : kind,
                          13,
                          w: w700,
                          f: F.semi,
                          c: _muted,
                        ),
                        const SizedBox(height: 8),
                        Transform.translate(
                          offset: const Offset(-3, 0),
                          child: SizedBox(
                            width: 440,
                            child: tx(
                              al.title,
                              al.title.length > 9 ? 44 : 72,
                              w: w900,
                              f: F.wide,
                              lines: 2,
                              h: 1.05,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Tap(
                          onTap: al.artistRoute.isEmpty
                              ? null
                              : () => app.go(al.artistRoute),
                          builder: (_, h, _) => Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AlbumArtistAvatar(
                                image: al.artistImage,
                                route: al.artistRoute,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: AnimatedDefaultTextStyle(
                                  duration: fast,
                                  style: ts(
                                    15,
                                    w: w700,
                                    f: F.semi,
                                    c: h ? accent : P.ink,
                                  ),
                                  child: CjkText(
                                    al.artist,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            PlayPill(
                              onTap: () =>
                                  app.playAlbum(al.id, shuffled: false),
                            ),
                            const SizedBox(width: 10),
                            RoundBtn(
                              icon: 'shuffle',
                              tip: l.actionShuffle,
                              onTap: (_) =>
                                  app.playAlbum(al.id, shuffled: true),
                            ),
                            const SizedBox(width: 10),
                            RoundBtn(
                              icon: saved ? 'heart-filled' : 'heart',
                              tip: saved ? l.actionUnsave : l.actionSaveAlbum,
                              on: saved,
                              onTap: (_) => app.toggleSaveAlbum(al),
                            ),
                            const SizedBox(width: 10),
                            RoundBtn(
                              icon: 'more',
                              tip: l.actionMore,
                              onTap: (ctx) =>
                                  menuBelow(ctx, albumMenu(ctx, al)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 64),
                // Same as the playlist page: the header stays fixed, only the tracks below scroll
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 96),
                      SizedBox(
                        height: 28,
                        child: Row(
                          children: [
                            tx(l.albumTracksTitle, 20, w: w700, f: F.semi),
                            const Spacer(),
                            tx(
                              l.albumTracksDuration(rows.length, minutes),
                              13,
                              w: w600,
                              c: _faint,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: P.line),
                      Expanded(
                        child: ScrollEdgeFade(
                          fadeStart: false,
                          child: ListView.builder(
                            controller: _tracksScroll,
                            padding: const EdgeInsets.only(
                              top: 12,
                              bottom: 200,
                            ),
                            itemCount: rows.length + 1,
                            itemBuilder: (_, i) => i < rows.length
                                ? Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: FadeIn(
                                      delay: (i < 14 ? i : 14) * 20,
                                      child: _AlbumTrackRow(
                                        i: i,
                                        track: rows[i].$1,
                                        feat: rows[i].$2,
                                        album: al,
                                      ),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.only(top: 22),
                                    child: tx(
                                      _footer(al, l),
                                      12,
                                      w: w500,
                                      c: _faint,
                                      lines: null,
                                      h: 1.67,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AlbumCover extends StatelessWidget {
  const _AlbumCover({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (_, constraints) {
        final size = constraints.maxWidth;
        final scale = size / 400;
        final radius = 20 * scale;
        return FadeIn(
          dy: 20,
          child: Container(
            decoration: squircle(
              radius,
              shadows: [
                BoxShadow(
                  color: ba(0.67),
                  blurRadius: 60 * scale,
                  offset: Offset(0, 24 * scale),
                  spreadRadius: -10 * scale,
                ),
              ],
            ),
            child: Cover(id, w: size, h: size, r: radius),
          ),
        );
      },
    ),
  );
}

/// Bottom of the list: release date (just the year when only the year is known), copyright on the next line.
String _footer(Album al, AppLocalizations l) {
  final d = al.released;
  final date = d != null
      ? l.albumReleasedOn(l.dateYearMonthDay(d.year, d.month, d.day))
      : al.year > 0
      ? l.albumReleasedIn(al.year)
      : '';
  return [date, al.copyright].where((s) => s.isNotEmpty).join('\n');
}

class _AlbumArtistAvatar extends StatefulWidget {
  const _AlbumArtistAvatar({required this.image, required this.route});
  final String image, route;

  @override
  State<_AlbumArtistAvatar> createState() => _AlbumArtistAvatarState();
}

class _AlbumArtistAvatarState extends State<_AlbumArtistAvatar> {
  String? _target;
  Future<m.ArtistPage>? _request;

  Widget _avatar(String image) => image.isNotEmpty
      ? Cover(image, w: 28, h: 28, r: 14)
      : Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: squircle(14, color: P.raised),
          child: Ico('user', size: 16, color: _faint),
        );

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    // Use the same artist identity as the adjacent navigation link. Album responses
    // often omit the avatar or supply the service's generic artist image.
    final parts = Uri.tryParse(widget.route)?.pathSegments ?? const <String>[];
    if (parts.length != 3 ||
        parts[0] != 'artist' ||
        !parts[1].startsWith('@')) {
      return _avatar(widget.image);
    }
    final source = parts[1].substring(1), artist = parts[2];
    if (artist.isEmpty || !(app.sources[source]?.can(Op.artist) ?? false)) {
      return _avatar(widget.image);
    }
    final target = '${app.cacheSpace(source)}/$artist';
    if (_target != target) {
      _target = target;
      _request = null;
    }
    final req = DataReq.artist(source, artist);
    _request ??= app.getData(req);
    return FutureBuilder<m.ArtistPage>(
      key: ValueKey(target),
      future: _request,
      builder: (context, snapshot) {
        final image =
            (app.peekData(req) ?? snapshot.data)?.artist.imageUrl ?? '';
        return _avatar(image.isNotEmpty ? image : widget.image);
      },
    );
  }
}

class _AlbumTrackRow extends StatelessWidget {
  const _AlbumTrackRow({
    required this.i,
    required this.track,
    required this.feat,
    required this.album,
  });
  final int i;
  final Track track;
  final String feat;
  final Album album;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final current = app.track.key == track.key;
    void play() =>
        current ? app.togglePlay() : app.playAlbum(album.id, start: i);
    return Tap(
      // Phones have no double tap: one tap plays
      onTap: mobileLayout ? play : null,
      onDoubleTap: mobileLayout ? null : play,
      onMenu: (p) => showMenu(context, p, trackMenu(context, track)),
      builder: (_, h, _) => AnimatedContainer(
        duration: fast,
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: squircle(
          12,
          color: current
              ? (P.dark ? wa(0.08) : ba(0.05))
              : (h ? (P.dark ? wa(0.05) : ba(0.03)) : const Color(0x00000000)),
        ),
        child: Row(
          children: [
            RowIndex(
              n: i + 1,
              hover: h,
              current: current,
              playing: app.playing,
              width: 26,
              align: Alignment.center,
              color: _faint,
              onTap: play,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: tx(
                      track.title,
                      15,
                      w: w700,
                      c: current ? accent : P.ink,
                    ),
                  ),
                  if (feat.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: tx(feat, 12, w: w500, c: _muted),
                    ),
                  ],
                ],
              ),
            ),
            if (h || app.liked.contains(track.key)) ...[
              HeartSmall(
                liked: app.liked.contains(track.key),
                onTap: () => app.toggleLike(track),
                color: _faint,
              ),
              const SizedBox(width: 8),
            ],
            tx(track.dur, 13, w: w600, c: _faint, tnum: true),
          ],
        ),
      ),
    );
  }
}
