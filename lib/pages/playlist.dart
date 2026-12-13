import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/widgets.dart';

import '../cover_color.dart';
import '../data.dart';
import '../l10n/l10n.dart';
import '../menus.dart';
import '../music/source.dart';
import '../sort_order.dart';
import '../state.dart';
import '../theme.dart';
import '../ui.dart';
import 'common.dart';
import 'library.dart' show HeartSmall;
import 'links.dart';

/// Content shown on the playlist page.
class PlaylistData {
  const PlaylistData({
    required this.name,
    required this.owner,
    required this.description,
    required this.cover,
    required this.rows,
    this.count = 0,
    this.from = '',
    this.tags = const [],
    this.editable = '',
    this.source = '',
    this.saved = false,
    this.onToggleSave,
  });

  /// The id in the source of the user's own playlist: enables "Remove from playlist" in the context menu. Empty for other people's playlists.
  final String editable;

  /// Source this playlist belongs to.
  final String source;

  final bool saved;
  final VoidCallback? onToggleSave;

  final String name, owner, description, cover;

  /// Each row: the song and its "Date added" text.
  final List<({Track track, String added})> rows;

  /// Song count reported by the source; when 0, the number of [rows].
  final int count;

  /// [AppState.queueFrom] when a song is double-clicked to play.
  final String from;
  final List<(String, String)> tags;

  int get total => count > 0 ? count : rows.length;
  int get seconds => rows.fold(0, (a, r) => a + r.track.seconds);

  PlaylistData copyWith({String? name}) => PlaylistData(
    name: name ?? this.name,
    owner: owner,
    description: description,
    cover: cover,
    rows: rows,
    count: count,
    from: from,
    tags: tags,
    editable: editable,
    source: source,
    saved: saved,
    onToggleSave: onToggleSave,
  );
}

class _PlEntry {
  const _PlEntry(this.id, this.track, this.added);
  final int id;
  final Track track;
  final String added;
}

/// Caches the expensive filtered/sorted row projection used by the playlist
/// page. [revision] must change whenever input membership, order, removal
/// state, or row content can change without changing [input] identity.
class PlaylistRowCache<T> {
  List<T>? _input;
  int? _revision;
  int? _sort;
  bool? _descending;
  String? _locale;
  List<(T, String)>? _prepared;

  String? _query;
  List<T>? _rows;

  List<T> prepare({
    required List<T> input,
    required int revision,
    required String query,
    required int sort,
    bool descending = false,
    required String locale,
    required String Function(T row) title,
    required String Function(T row) artist,
    required String Function(T row) album,
  }) {
    final q = query.trim().toLowerCase();
    final cached = _rows;
    if (cached != null &&
        identical(input, _input) &&
        revision == _revision &&
        q == _query &&
        sort == _sort &&
        descending == _descending &&
        locale == _locale) {
      return cached;
    }

    var prepared = _prepared;
    if (prepared == null ||
        !identical(input, _input) ||
        revision != _revision ||
        sort != _sort ||
        descending != _descending ||
        locale != _locale) {
      // Keep the lowercase search text and the expensive Pinyin ordering with
      // the unfiltered rows. Filtering a stably sorted list afterwards gives
      // the same order as sorting the filtered subset, while typing in the
      // filter box no longer repeats the sort.
      prepared = [
        for (final row in input)
          (row, '${title(row)} ${artist(row)} ${album(row)}'.toLowerCase()),
      ];
      if (sort == 1) {
        sortByPinyin(prepared, (p) => title(p.$1), descending: descending);
      }
      if (sort == 2) {
        sortByPinyin(prepared, (p) => album(p.$1), descending: descending);
      }
      _input = input;
      _revision = revision;
      _sort = sort;
      _descending = descending;
      _locale = locale;
      _prepared = prepared;
    }

    final rows = [
      for (final (row, search) in prepared)
        if (q.isEmpty || search.contains(q)) row,
    ];
    _query = q;
    return _rows = rows;
  }
}

class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key, required this.data, this.restorationKey = ''});
  final PlaylistData data;
  final String restorationKey;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  final _filter = TextEditingController();
  final _focus = FocusNode();
  late final ScrollController _tracksScroll;
  int _sort = 0;
  bool _sortDescending = false;

  /// Rows in source order, with stable local ids so drag reordering keeps row
  /// state even when the same track appears more than once.
  var _entries = <_PlEntry>[];
  var _nextEntryId = 0;
  var _entriesRevision = 0;
  var _baseRowsRevision = -1;
  List<_PlEntry>? _baseRowsCache;
  final _rowCache = PlaylistRowCache<_PlEntry>();
  List<int>? _orderOverride;
  String? _nameOverride;
  bool _moving = false;

  /// Songs (keys) removed from the playlist this time; removed from the list right away.
  final _removed = <String>{};

  static bool _sameIds(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _syncEntries(List<({Track track, String added})> rows) {
    final incomingKeys = {for (final r in rows) r.track.key};
    _removed.removeWhere((k) => !incomingKeys.contains(k));

    // Match refreshed rows back to their stable ids by track key. Duplicate
    // copies of the same song are interchangeable for display purposes.
    final pools = <String, List<_PlEntry>>{};
    for (final e in _entries) {
      pools.putIfAbsent(e.track.key, () => []).add(e);
    }
    final matched = <_PlEntry>[];
    for (final r in rows) {
      final pool = pools[r.track.key];
      final id = pool != null && pool.isNotEmpty
          ? pool.removeAt(0).id
          : ++_nextEntryId;
      matched.add(_PlEntry(id, r.track, r.added));
    }

    final override = _orderOverride;
    if (override == null) {
      _entries = matched;
    } else {
      final byId = {for (final e in matched) e.id: e};
      final overrideIds = [
        for (final id in override)
          if (byId.containsKey(id)) id,
      ];
      final incomingIds = [for (final e in matched) e.id];
      if (_sameIds(incomingIds, overrideIds)) {
        // The freshly loaded source order caught up with the user's order.
        _orderOverride = null;
        _entries = matched;
      } else {
        final used = <int>{};
        final ordered = <_PlEntry>[];
        for (final id in overrideIds) {
          used.add(id);
          ordered.add(byId[id]!);
        }
        ordered.addAll(matched.where((e) => !used.contains(e.id)));
        _entries = ordered;
        _orderOverride = [for (final e in ordered) e.id];
      }
    }
    _entriesRevision++;
  }

  @override
  void initState() {
    super.initState();
    _syncEntries(widget.data.rows);
    _tracksScroll = widget.restorationKey.isEmpty
        ? ScrollController()
        : RestoredScrollController(
            store: context.appRead.scrollMemory,
            restorationKey: _tracksRestorationKey,
          );
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(PlaylistPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data.rows, widget.data.rows)) {
      _syncEntries(widget.data.rows);
    }
    if (_tracksScroll is RestoredScrollController &&
        widget.restorationKey.isNotEmpty) {
      _tracksScroll.retune(_tracksRestorationKey);
    }
  }

  @override
  void dispose() {
    _tracksScroll.dispose();
    _filter.dispose();
    _focus.dispose();
    super.dispose();
  }

  PlaylistData get _data =>
      widget.data.copyWith(name: _nameOverride ?? widget.data.name);

  List<_PlEntry> get _baseRows {
    final cached = _baseRowsCache;
    if (cached != null && _baseRowsRevision == _entriesRevision) return cached;
    final rows = [
      for (final e in _entries)
        if (!_removed.contains(e.track.key)) e,
    ];
    _baseRowsRevision = _entriesRevision;
    return _baseRowsCache = rows;
  }

  /// One scroll memory per playlist, not per sort: switching the sort has to
  /// leave the list (and the strip above it) exactly where it is, and a key that
  /// changed with the sort made `retune` restore the other key's offset.
  String get _tracksRestorationKey => '${widget.restorationKey}|tracks';

  void _chooseSort(int index) {
    setState(() {
      if (index != 0 && index == _sort) {
        _sortDescending = !_sortDescending;
      } else {
        _sort = index;
        _sortDescending = false;
      }
    });
  }

  List<_PlEntry> _rowsFor(Locale locale) => _rowCache.prepare(
    input: _baseRows,
    revision: _entriesRevision,
    query: _filter.text,
    sort: _sort,
    descending: _sortDescending,
    locale: locale.toLanguageTag(),
    title: (r) => r.track.title,
    artist: (r) => r.track.artist,
    album: (r) => r.track.album,
  );

  bool get _canReorder {
    final s = context.appRead.sources[_data.source];
    return _data.editable.isNotEmpty &&
        _removed.isEmpty &&
        _sort == 0 &&
        _filter.text.trim().isEmpty &&
        (s?.can(Op.movePlaylistTrack) ?? false);
  }

  void _writeOrder(List<int> ids) {
    final byId = {for (final e in _entries) e.id: e};
    final used = <int>{};
    final ordered = <_PlEntry>[];
    for (final id in ids) {
      final e = byId[id];
      if (e != null && used.add(id)) ordered.add(e);
    }
    ordered.addAll(_entries.where((e) => !used.contains(e.id)));
    _entries = ordered;
    _orderOverride = [for (final e in ordered) e.id];
    _entriesRevision++;
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (!_canReorder || _moving) return;
    final base = _baseRows;
    if (oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= base.length ||
        newIndex >= base.length) {
      return;
    }
    final before = [for (final e in base) e.id];
    final reordered = List<_PlEntry>.of(base);
    final row = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, row);
    final after = [for (final e in reordered) e.id];
    final app = context.appRead;
    final d = _data;
    setState(() {
      _moving = true;
      _writeOrder(after);
    });
    final ok = await app.movePlaylistTrack(
      d.source,
      d.editable,
      oldIndex,
      newIndex,
    );
    if (!mounted) return;
    setState(() {
      _moving = false;
      if (!ok) _writeOrder(before);
    });
  }

  Future<void> _rename() async {
    final d = _data;
    final name = await renamePlaylistFlow(
      context,
      source: d.source,
      id: d.editable,
      currentName: d.name,
    );
    if (name != null && mounted) setState(() => _nameOverride = name);
  }

  /// Plays this playlist from [t]; songs that can't be played are left out of the queue. For [shuffled] see [AppState.playList].
  void _play(Track? t, {bool? shuffled}) {
    final app = context.appRead;
    final d = _data;
    final ok = [
      for (final r in _baseRows)
        if (!(r.track.ref?.unavailable ?? false)) r.track,
    ];
    if (ok.isEmpty) return;
    app.playList(
      ok,
      start: t == null ? 0 : math.max(0, ok.indexOf(t)),
      name: d.name,
      from: d.from,
      shuffled: shuffled,
    );
  }

  Widget _dragProxy(Widget child, int index, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, child) {
        final t = Curves.easeOut.transform(animation.value);
        return Transform.scale(
          scale: 1 + t * 0.015,
          child: Container(
            decoration: squircle(
              12,
              color: P.surface,
              shadows: [
                BoxShadow(
                  color: ba(0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  Widget _row(List<_PlEntry> rows, int i, {required bool reorderable}) {
    final row = rows[i];
    return Padding(
      key: ValueKey(row.id),
      padding: const EdgeInsets.only(bottom: 4),
      child: FadeIn(
        delay: math.min(i, 20) * 20,
        child: _PlRowView(
          i: i,
          track: row.track,
          added: row.added,
          onPlay: () => _play(row.track),
          playlist: _data.editable,
          onRemoved: () => setState(() {
            _removed.add(row.track.key);
            _entriesRevision++;
          }),
          scroll: _tracksScroll,
          reorderHandle: reorderable
              ? ReorderableDragStartListener(
                  index: i,
                  enabled: !_moving,
                  child: const _DragGrip(),
                )
              : null,
        ),
      ),
    );
  }

  int? _rowIndex(Key key, List<_PlEntry> rows) {
    if (key is! ValueKey<int>) return null;
    final i = rows.indexWhere((e) => e.id == key.value);
    return i < 0 ? null : i;
  }

  Widget _trackList(List<_PlEntry> rows) {
    const padding = EdgeInsets.only(top: 11, bottom: 200);
    if (!_canReorder) {
      return ListView.builder(
        controller: _tracksScroll,
        padding: padding,
        itemCount: rows.length,
        itemBuilder: (_, i) => _row(rows, i, reorderable: false),
      );
    }
    return CustomScrollView(
      controller: _tracksScroll,
      slivers: [
        SliverPadding(
          padding: padding,
          sliver: SliverReorderableList(
            itemCount: rows.length,
            itemExtent: 56,
            itemBuilder: (_, i) => _row(rows, i, reorderable: true),
            findChildIndexCallback: (key) => _rowIndex(key, rows),
            onReorderItem: _reorder,
            proxyDecorator: _dragProxy,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = context.l10n;
    final rows = _rowsFor(Localizations.localeOf(context));
    if (_tracksScroll is RestoredScrollController &&
        widget.restorationKey.isNotEmpty) {
      _tracksScroll.retune(_tracksRestorationKey);
    }
    final source = app.sources[_data.source];
    final own = _data.editable.isNotEmpty;
    final canRename = own && (source?.can(Op.renamePlaylist) ?? false);
    final canDelete = own && (source?.can(Op.deletePlaylist) ?? false);
    // Phones are too narrow for the card and the track list side by side: stack them.
    if (mobileLayout) return _phone(context, rows);
    return Stack(
      children: [
        Positioned(left: 40, top: 20, child: BackBtn(onTap: app.back)),
        Positioned(
          left: 40,
          top: 84,
          child: FadeIn(
            dy: 20,
            child: _Panel(
              data: _data,
              onPlay: () => _play(null, shuffled: false),
              onShuffle: () => _play(null, shuffled: true),
              onRename: canRename ? _rename : null,
              onDelete: canDelete
                  ? () => deletePlaylistFlow(
                      context,
                      source: _data.source,
                      id: _data.editable,
                      name: _data.name,
                    )
                  : null,
            ),
          ),
        ),
        Positioned(
          left: 412,
          right: 40,
          top: 84,
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _focus.requestFocus,
                      child: AnimatedContainer(
                        duration: fast,
                        width: 240,
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: squircle(
                          20,
                          color: P.dark
                              ? (_focus.hasFocus ? wa(0.12) : wa(0.08))
                              : (_focus.hasFocus ? ba(0.10) : ba(0.06)),
                        ),
                        child: Row(
                          children: [
                            Ico('search', size: 16, color: P.faint),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InputBox(
                                controller: _filter,
                                focusNode: _focus,
                                placeholder: l.playlistSearchPlaceholder,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            if (_filter.text.isNotEmpty)
                              Tap(
                                onTap: () => setState(_filter.clear),
                                builder: (_, h, _) => Ico(
                                  'close',
                                  size: 16,
                                  color: h ? P.ink : P.faint,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    TextTabs(
                      labels: _sortLabels(l),
                      variants: _sortVariants(l),
                      selected: _sort,
                      onChanged: _chooseSort,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: tx('#', 12, w: w700, c: P.faint),
                    ),
                    SizedBox(
                      width: 336,
                      child: tx(l.playlistColTitle, 12, w: w700, c: P.faint),
                    ),
                    SizedBox(
                      width: 240,
                      child: tx(l.playlistColAlbum, 12, w: w700, c: P.faint),
                    ),
                    tx(l.playlistColAdded, 12, w: w700, c: P.faint),
                    const Spacer(),
                    Ico('clock', size: 16, color: P.faint),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Container(height: 1, color: P.line),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => OverflowBox(
                    alignment: Alignment.topCenter,
                    maxWidth: box.maxWidth + 16,
                    minWidth: box.maxWidth + 16,
                    child: rows.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(28, 51, 0, 0),
                            child: tx(
                              _filter.text.isEmpty
                                  ? l.playlistEmpty
                                  : l.playlistNoMatch(_filter.text),
                              14,
                              w: w600,
                              c: P.faint,
                            ),
                          )
                        : ScrollEdgeFade(
                            fadeStart: false,
                            child: _trackList(rows),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Height of the phone's floating bar (back button, then the shrunken cover
  /// and title once the card scrolls away).
  static const _barH = 56.0;

  /// Where the cover art starts on the page. The list itself starts under the
  /// bar, so the card is padded up to this point.
  static const _cardTop = 64.0;

  /// Height of the page's cover-colored wash, measured from the top of the page
  /// (under the status bar). The pinned strip paints the same wash over the same
  /// pixels, so both use this one value: the strip's copy then lines up with the
  /// background instead of showing its own, differently scaled gradient.
  static const _washH = 640.0;

  /// Size of the shrunken cover in the bar, and the font size the title ends at.
  static const _barArt = 34.0;
  static const _barTitle = 15.0;
  static const _barMeta = 10.0;
  static const _barDesc = 11.0;

  /// Where the cover and title morph to, in page coordinates.
  static const _barArtRect = Rect.fromLTWH(66, 11, _barArt, _barArt);
  static const _barTitleLeft = 110.0;

  final _coverKey = GlobalKey();
  final _titleKey = GlobalKey();
  final _metaKey = GlobalKey();
  final _descKey = GlobalKey();
  final _pageKey = GlobalKey();
  final _toolsKey = GlobalKey();

  /// Cover, title, owner line and description as laid out in the card, in
  /// scroll-content coordinates. Cached because the card is unmounted once it
  /// scrolls far away, while the morph still needs to know where it started.
  Rect? _coverRect, _titleRect, _metaRect, _descRect;

  /// Height of the pinned search box and sort tabs strip, measured so its
  /// sliver is exactly as tall as it lays out.
  double _toolsH = 0;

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

  /// Re-measures the morph start once layout settles; only rebuilds when the
  /// card geometry actually changed. Also tracks the tools strip's height, so
  /// the pinned header can be exactly as tall as the strip.
  void _measureHeader() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final off = _tracksScroll.hasClients ? _tracksScroll.offset : 0.0;
      final cover = _coverRect;
      final title = _titleRect;
      final meta = _metaRect;
      final desc = _descRect;
      final c = _measureCover(off);
      final t = _measure(_titleKey, off);
      final m = _measure(_metaKey, off);
      final s = _measure(_descKey, off);
      final tools = _measureTools();
      final moved =
          c != null &&
          t != null &&
          !(_sameRect(c, cover) &&
              _sameRect(t, title) &&
              _sameRect(m, meta) &&
              _sameRect(s, desc));
      final sized = tools != null && (tools - _toolsH).abs() >= 0.5;
      if (!moved && !sized) return;
      setState(() {
        if (c != null && t != null) {
          _coverRect = c;
          _titleRect = t;
          _metaRect = m;
          _descRect = s;
        }
        if (tools != null) _toolsH = tools;
      });
    });
  }

  /// The cover is the first row of the list, so it always starts the content at
  /// [_cardTop]. A rect that starts anywhere else was measured with an offset
  /// the layout had not applied yet — a restored scroll position is applied by a
  /// post-frame jump — and caching it would draw the morphing header that far
  /// from the card it belongs to.
  Rect? _measureCover(double off) {
    final rect = _measure(_coverKey, off);
    if (rect == null || (rect.top - _cardTop).abs() >= 1.5) return null;
    return Rect.fromLTWH(rect.left, _cardTop, rect.width, rect.height);
  }

  /// Height the tools strip lays out at, whatever the locale's tab labels are.
  double? _measureTools() {
    final box = _toolsKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.size.height;
  }

  /// 0 while the tools strip is still below the bar, 1 once it is pinned under
  /// it. The strip's text and the bar's subtitle fade from their page colours
  /// to white along this, so they turn on the way up instead of snapping when
  /// they stick.
  double _stripBlend() {
    final strip = _toolsKey.currentContext?.findRenderObject();
    final page = _pageKey.currentContext?.findRenderObject();
    if (strip is! RenderBox ||
        page is! RenderBox ||
        !strip.attached ||
        !page.attached) {
      return 0;
    }
    final y = page.globalToLocal(strip.localToGlobal(Offset.zero)).dy;
    return ((_barH + _stripBlendDist - y) / _stripBlendDist).clamp(0.0, 1.0);
  }

  static bool _sameRect(Rect? a, Rect? b) {
    if (a == null || b == null) return a == b;
    return (a.left - b.left).abs() < 0.5 &&
        (a.top - b.top).abs() < 0.5 &&
        (a.width - b.width).abs() < 0.5 &&
        (a.height - b.height).abs() < 0.5;
  }

  List<String> _sortLabels(AppLocalizations l) => [
    l.sortDefault,
    _sort == 1 && _sortDescending ? l.sortTitleZA : l.sortTitleAZ,
    _sort == 2 && _sortDescending ? l.sortAlbumZA : l.sortAlbumAZ,
  ];

  /// Every label each sort tab can show, so flipping a direction doesn't resize
  /// the tab and shift the strip around it.
  List<List<String>> _sortVariants(AppLocalizations l) => [
    [l.sortDefault],
    [l.sortTitleAZ, l.sortTitleZA],
    [l.sortAlbumAZ, l.sortAlbumZA],
  ];

  Widget _phone(BuildContext context, List<_PlEntry> rows) {
    final app = context.app;
    final l = context.l10n;
    final d = _data;
    final source = app.sources[d.source];
    final own = d.editable.isNotEmpty;
    // The wash runs up under the status bar, so the top edge isn't a strip of page background
    final topInset = MediaQuery.paddingOf(context).top;
    // Once the header geometry is known, the page draws the cover, title and
    // description itself, so they can shrink into the bar while it scrolls away
    final morphing = _coverRect != null && _titleRect != null;
    _measureHeader();
    // The rows scroll inside the page's own padding, so the header uses the
    // same width for the description's line measurement
    final width = MediaQuery.sizeOf(context).width - 40;
    final meta = d.owner.isNotEmpty ? d.owner : l.countTracks(d.total);
    final minutes = (rows.fold(0, (a, r) => a + r.track.seconds) / 60).round();
    return Stack(
      key: _pageKey,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: -topInset,
          bottom: 0,
          child: CoverWash(coverId: d.cover, height: _washH),
        ),
        // The list starts under the bar: the strip then pins right below it, and
        // everything that scrolls up is cut off at the bar's edge instead of
        // sliding up behind the strip
        Positioned(
          top: _barH,
          left: 0,
          right: 0,
          bottom: 0,
          child: CustomScrollView(
            controller: _tracksScroll,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, _cardTop - _barH, 20, 0),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Center(
                      child: FractionallySizedBox(
                        widthFactor: 0.62,
                        child: Opacity(
                          opacity: morphing ? 0 : 1,
                          child: _PlCover(key: _coverKey, id: d.cover),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Opacity(
                      opacity: morphing ? 0 : 1,
                      child: tx(
                        d.name,
                        _phoneTitleSizeFor(d.name),
                        key: _titleKey,
                        w: w900,
                        f: F.wide,
                        lines: 2,
                        h: 1.05,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Opacity(
                      opacity: morphing ? 0 : 1,
                      child: tx(
                        [
                          if (d.owner.isNotEmpty) d.owner,
                          l.countTracks(d.total),
                        ].join(' · '),
                        12,
                        key: _metaKey,
                        w: w700,
                        f: F.semi,
                        c: P.muted,
                      ),
                    ),
                    if (d.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Opacity(
                        opacity: morphing ? 0 : 1,
                        child: _Description(
                          text: d.description,
                          title: d.name,
                          lines: 3,
                          width: width,
                          textKey: _descKey,
                          color: P.muted,
                        ),
                      ),
                    ],
                    if (d.tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in d.tags)
                            Tap(
                              onTap: () => showToast(
                                l.playlistTagCount(
                                  t.$1,
                                  int.tryParse(t.$2) ?? 0,
                                ),
                              ),
                              builder: (_, h, _) => AnimatedContainer(
                                duration: fast,
                                height: 30,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: squircle(
                                  15,
                                  color: h ? P.raised : P.surface,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    tx(t.$1, 13, w: w700, f: F.semi),
                                    const SizedBox(width: 6),
                                    tx(t.$2, 12, w: w600, c: P.faint),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        PlayPill(
                          glass: true,
                          onTap: () => _play(null, shuffled: false),
                        ),
                        const SizedBox(width: 10),
                        RoundBtn(
                          icon: 'shuffle',
                          tip: l.actionShuffle,
                          glass: true,
                          onTap: (_) => _play(null, shuffled: true),
                        ),
                        if (d.onToggleSave != null) ...[
                          const SizedBox(width: 10),
                          RoundBtn(
                            icon: d.saved ? 'heart-filled' : 'heart',
                            tip: d.saved
                                ? l.actionUnsave
                                : l.actionSavePlaylist,
                            on: d.saved,
                            glass: true,
                            onTap: (_) => d.onToggleSave!(),
                          ),
                        ],
                        const SizedBox(width: 10),
                        RoundBtn(
                          icon: 'more',
                          tip: l.actionMore,
                          glass: true,
                          onTap: (ctx) => menuBelow(
                            ctx,
                            playlistMenu(
                              ctx,
                              title: d.name,
                              meta: meta,
                              cover: d.cover,
                              onPlay: () async => _play(null, shuffled: false),
                              saved: d.saved,
                              onToggleSave: d.onToggleSave,
                              onRename:
                                  own &&
                                      (source?.can(Op.renamePlaylist) ?? false)
                                  ? _rename
                                  : null,
                              onDelete:
                                  own &&
                                      (source?.can(Op.deletePlaylist) ?? false)
                                  ? () => deletePlaylistFlow(
                                      context,
                                      source: d.source,
                                      id: d.editable,
                                      name: d.name,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        tx(l.albumTracksTitle, 18, w: w700, f: F.semi),
                        const Spacer(),
                        tx(l.durationMinutes(minutes), 12, w: w600, c: P.faint),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(height: 1, color: P.line),
                  ]),
                ),
              ),
              // Search box and sort tabs: pinned right under the bar, so they
              // stay reachable while the cover and buttons scroll away
              SliverPersistentHeader(
                pinned: true,
                delegate: _PhoneToolsHeader(
                  tools: _toolsH,
                  toolsKey: _toolsKey,
                  child: _phoneTools(context, l),
                ),
              ),
              // Cut the rows off at the strip's lower edge: nothing scrolls
              // visibly behind the search box and tabs, and nothing there can
              // be tapped either
              if (rows.isEmpty)
                SliverClipRect(
                  sliver: SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      160 + phoneChromeHeight(context),
                    ),
                    sliver: SliverToBoxAdapter(
                      child: tx(
                        _filter.text.isEmpty
                            ? l.playlistEmpty
                            : l.playlistNoMatch(_filter.text),
                        14,
                        w: w600,
                        c: P.faint,
                      ),
                    ),
                  ),
                )
              else
                SliverClipRect(
                  sliver: SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      0,
                      20,
                      160 + phoneChromeHeight(context),
                    ),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _row(rows, i, reorderable: false),
                        childCount: rows.length,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Pinned bar: the back button always stays, and the header's cover,
        // title and description shrink into it as they scroll up. It has no
        // background of its own, so the page wash shows through.
        Positioned.fill(child: IgnorePointer(child: _phoneMorph(d, width))),
        Positioned(
          top: 8,
          left: 16,
          child: BackBtn(onTap: app.back, onWash: true),
        ),
      ],
    );
  }

  /// Shrinks the header's cover, title, owner line and description into the
  /// bar as the page scrolls up, and back out again when scrolling down: a
  /// scroll-driven scale, no fading.
  Widget _phoneMorph(PlaylistData d, double width) {
    final titleSize = _phoneTitleSizeFor(d.name);
    final l = context.l10n;
    return ListenableBuilder(
      listenable: _tracksScroll,
      builder: (context, _) {
        final off = _tracksScroll.hasClients ? _tracksScroll.offset : 0.0;
        final cover = _coverRect;
        final title = _titleRect;
        final meta = _metaRect;
        final desc = _descRect;
        // Leaving the page disposes the header's boxes: remounted mid-list the
        // page draws the bar with its own geometry instead, already collapsed
        final lost = cover == null || title == null;
        if (lost && off <= _barH) return const SizedBox.shrink();
        // Scroll back up and the header is laid out again: re-measure so the
        // morph picks its real start up
        if (lost) _measureHeader();
        final double p;
        if (cover != null && title != null) {
          // Starts as the cover reaches the bar's edge, and ends once the last
          // line below the title has scrolled past too.
          final below = desc ?? meta ?? title;
          final span = (below.top + below.height - cover.top).clamp(
            120.0,
            double.infinity,
          );
          p = Curves.easeOutCubic.transform(
            ((off - (cover.top - _barH)) / span).clamp(0.0, 1.0),
          );
        } else {
          p = 1;
        }
        final blend = _stripBlend();
        // Source art width, so the shadow and radius keep the header's scale
        final artW = cover?.width ?? _barArt;
        final art = Rect.lerp(
          cover?.translate(0, -off) ?? _barArtRect,
          _barArtRect,
          p,
        )!;
        final artScale = art.width / artW;
        final titleScale = lerpDouble(1, _barTitle / titleSize, p)!;
        // Bar slots: title (one line, ellipsised), owner line, description
        const titleH = _barTitle * 1.05;
        const metaH = _barMeta * 1.4;
        final metaLine = [
          if (d.owner.isNotEmpty) d.owner,
          l.countTracks(d.total),
        ].join(' · ');
        final line = d.description.split('\n').first.trim();
        final descH = line.isEmpty ? 0.0 : _barDesc * (22 / 14);
        final top = (_barH - titleH - metaH - descH) / 2;
        final titleTo = Offset(_barTitleLeft, top);
        final titlePos = Offset.lerp(
          title == null ? titleTo : Offset(title.left, title.top - off),
          titleTo,
          p,
        )!;
        final metaTo = Offset(_barTitleLeft, top + titleH + 1);
        final metaPos = Offset.lerp(
          meta == null ? metaTo : Offset(meta.left, meta.top - off),
          metaTo,
          p,
        )!;
        final metaScale = lerpDouble(1, _barMeta / 12, p)!;
        final descTo = Offset(_barTitleLeft, top + titleH + metaH + 1);
        final descPos = Offset.lerp(
          desc == null ? descTo : Offset(desc.left, desc.top - off),
          descTo,
          p,
        )!;
        final descScale = lerpDouble(1, _barDesc / 14, p)!;
        final radius = 20 * artW / 400;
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
                        blurRadius: 60 * artW / 400,
                        offset: Offset(0, 24 * artW / 400),
                        spreadRadius: -10 * artW / 400,
                      ),
                    ],
                  ),
                  child: Cover(
                    d.cover,
                    w: artW,
                    h: cover?.height ?? _barArt,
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
                  width: title?.width ?? width,
                  // The card lets the title wrap; the bar keeps it on one line
                  // with an ellipsis, once the morph is nearly done
                  child: CjkText(
                    d.name,
                    maxLines: p > 0.85 ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                      titleSize,
                      w: w900,
                      f: F.wide,
                      h: 1.05,
                      c: Color.lerp(P.ink, wa(0.9), blend),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: metaPos.dx,
              top: metaPos.dy,
              child: Transform.scale(
                scale: metaScale,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: meta?.width ?? width,
                  child: CjkText(
                    metaLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                      12,
                      w: w700,
                      f: F.semi,
                      c: Color.lerp(P.muted, wa(0.75), blend),
                      h: 1.4,
                    ),
                  ),
                ),
              ),
            ),
            if (line.isNotEmpty)
              Positioned(
                left: descPos.dx,
                top: descPos.dy,
                child: Transform.scale(
                  scale: descScale,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: desc?.width ?? width,
                    child: CjkText(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        14,
                        w: w500,
                        c: Color.lerp(P.muted, wa(0.75), blend),
                        h: 22 / 14,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Search box and sort tabs above the track list; they live in a pinned
  /// sliver so they stay under the bar while the rows scroll behind them.
  Widget _phoneTools(
    BuildContext context,
    AppLocalizations l,
  ) => ListenableBuilder(
    listenable: _tracksScroll,
    builder: (context, _) {
      // At rest the strip keeps the page's own colours; as it rises to its
      // pinned place it fades to white so it stays legible on the wash
      final blend = _stripBlend();
      final faint = Color.lerp(P.faint, white, blend)!;
      final ink = Color.lerp(P.ink, white, blend)!;
      final muted = Color.lerp(P.muted, white, blend)!;
      // Unselected tabs stay one step dimmer than the selected one when white
      final tab = Color.lerp(P.faint, wa(0.7), blend)!;
      final fill = Color.lerp(
        P.dark
            ? (_focus.hasFocus ? wa(0.12) : wa(0.08))
            : (_focus.hasFocus ? ba(0.10) : ba(0.06)),
        ba(_focus.hasFocus ? 0.32 : 0.20),
        blend,
      )!;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, _stripFade),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: _focus.requestFocus,
              child: AnimatedContainer(
                duration: fast,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: squircle(21, color: fill),
                child: Row(
                  children: [
                    Ico('search', size: 16, color: faint),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InputBox(
                        controller: _filter,
                        focusNode: _focus,
                        placeholder: l.playlistSearchPlaceholder,
                        color: ink,
                        placeholderColor: faint,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (_filter.text.isNotEmpty)
                      Tap(
                        onTap: () => setState(_filter.clear),
                        builder: (_, h, _) =>
                            Ico('close', size: 16, color: h ? muted : faint),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: TextTabs(
                labels: _sortLabels(l),
                variants: _sortVariants(l),
                selected: _sort,
                onChanged: _chooseSort,
                gap: 24,
                color: tab,
                selectedColor: ink,
                indicatorColor: ink,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Fade at the bottom of the pinned tools strip, so rows about to slide under
/// it dissolve instead of being cut off.
const _stripFade = 10.0;

/// How far below its pinned spot the tools strip starts fading its text to
/// white.
const _stripBlendDist = 220.0;

/// Pins the search box and sort tabs under the phone's floating bar.
class _PhoneToolsHeader extends SliverPersistentHeaderDelegate {
  const _PhoneToolsHeader({
    required this.tools,
    required this.toolsKey,
    required this.child,
  });

  /// Height of the strip: the tools plus [_stripFade].
  final double tools;

  /// Reads the strip's laid-out height, which sets [minExtent] and [maxExtent].
  final GlobalKey toolsKey;

  final Widget child;

  @override
  double get minExtent => tools;

  @override
  double get maxExtent => tools;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: KeyedSubtree(key: toolsKey, child: child),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(_PhoneToolsHeader old) =>
      old.tools != tools || old.child != child;
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.data,
    required this.onPlay,
    required this.onShuffle,
    this.onRename,
    this.onDelete,
  });
  final PlaylistData data;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;
  final VoidCallback? onRename;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final d = data;
    // Panel background is taken from the playlist cover
    return CoverTone(
      coverId: d.cover,
      builder: (context, pal) => _body(context, pal),
    );
  }

  Widget _body(BuildContext context, CoverPalette pal) {
    final l = context.l10n;
    final d = data;
    final meta = d.owner.isNotEmpty ? d.owner : l.countTracks(d.total);
    const cardW = 340.0;
    const pad = 20.0;
    final cover = cardW - pad * 2;
    final titleStyle = _titleStyle;
    // Title is at most three lines; past two lines the description loses two lines, so the play button isn't pushed down
    final titleLines = _lines(d.name, titleStyle, cover - 4, 3);
    final base = d.tags.isEmpty ? 5 : 3;
    final descLines = titleLines > 2 ? math.max(1, base - 2) : base;
    // Card height floats slightly with the content: the button is 24 from the bottom, same as from the left
    return Container(
      width: cardW,
      constraints: const BoxConstraints(minHeight: 600),
      padding: const EdgeInsets.all(pad),
      decoration: squircle(32, color: pal.deep),
      child: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: cover,
              height: cover,
              decoration: squircle(
                16,
                shadows: [
                  BoxShadow(
                    color: ba(0.33),
                    blurRadius: 32,
                    offset: const Offset(0, 12),
                    spreadRadius: -8,
                  ),
                ],
              ),
              child: Cover(d.cover, w: cover, h: cover, r: 16),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    tx(l.tabPlaylists, 13, w: w700, f: F.semi, c: wa(0.6)),
                    const SizedBox(height: 8),
                    Transform.translate(
                      offset: const Offset(-2, 0),
                      child: CjkText(
                        d.name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Color(0xFF6A3FB5),
                            shape: BoxShape.circle,
                          ),
                          child: tx(
                            d.owner.isEmpty ? '?' : d.owner.characters.first,
                            11,
                            w: w800,
                            c: white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        tx(meta, 13, w: w600, c: wa(0.75)),
                      ],
                    ),
                    if (d.description.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _Description(
                        text: d.description,
                        title: d.name,
                        lines: descLines,
                        width: cover - 8,
                      ),
                    ],
                    if (d.tags.isNotEmpty) const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in d.tags)
                          Tap(
                            onTap: () => showToast(
                              l.playlistTagCount(t.$1, int.tryParse(t.$2) ?? 0),
                            ),
                            builder: (_, h, _) => AnimatedContainer(
                              duration: fast,
                              height: 30,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: squircle(
                                15,
                                color: ba(h ? 0.35 : 0.2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  tx(t.$1, 13, w: w700, f: F.semi, c: white),
                                  const SizedBox(width: 6),
                                  tx(t.$2, 12, w: w600, c: wa(0.6)),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          PlayPill(onCover: true, onTap: onPlay),
                          const SizedBox(width: 10),
                          RoundBtn(
                            icon: 'shuffle',
                            tip: l.actionShuffle,
                            onCover: true,
                            onTap: (_) => onShuffle(),
                          ),
                          if (d.onToggleSave != null) ...[
                            const SizedBox(width: 10),
                            RoundBtn(
                              icon: d.saved ? 'heart-filled' : 'heart',
                              tip: d.saved
                                  ? l.actionUnsave
                                  : l.actionSavePlaylist,
                              onCover: true,
                              on: d.saved,
                              onTap: (_) => d.onToggleSave!(),
                            ),
                          ],
                          const SizedBox(width: 10),
                          RoundBtn(
                            icon: 'more',
                            tip: l.actionMore,
                            onCover: true,
                            onTap: (ctx) => menuBelow(
                              ctx,
                              playlistMenu(
                                ctx,
                                title: d.name,
                                meta: meta,
                                cover: d.cover,
                                onPlay: () async => onPlay(),
                                saved: d.saved,
                                onToggleSave: d.onToggleSave,
                                onRename: onRename,
                                onDelete: onDelete,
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
        ),
      ),
    );
  }
}

final _titleStyle = ts(34, w: w900, f: F.wide, c: white, h: 1.1);

/// Title size in the phone header; longer names step down so they still fit in
/// two lines, as the album page's phone header does.
double _phoneTitleSizeFor(String name) => name.length > 9 ? 26 : 32;

/// How many lines [text] takes in [style] at [width], at most [max].
int _lines(String text, TextStyle style, double width, int max) {
  final tp = TextPainter(
    text: cjkSpan(text, style),
    textDirection: TextDirection.ltr,
    maxLines: max,
  )..layout(maxWidth: width);
  final n = tp.computeLineMetrics().length;
  tp.dispose();
  return n.clamp(1, max);
}

/// Playlist description: over [lines] lines it's collapsed with an ellipsis; tap to see the full text in a dialog.
class _Description extends StatelessWidget {
  const _Description({
    required this.text,
    required this.title,
    required this.lines,
    this.width = 292,
    this.textKey,
    this.color,
  });
  final String text, title;
  final int lines;

  final double width;

  /// Attached to the text so the phone layout can measure it.
  final Key? textKey;

  /// Text colour; the phone header sits on the cover wash instead of the dark
  /// card, so it passes the page's body colour here.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = ts(14, w: w500, c: color ?? wa(0.75), h: 22 / 14);
    // Sources often end descriptions with blank lines; they would otherwise
    // render as empty lines and push the play button far below the text
    final body = text.trimRight();
    final tp = TextPainter(
      text: cjkSpan(body, style),
      textDirection: TextDirection.ltr,
      maxLines: lines,
    )..layout(maxWidth: width);
    final cut = tp.didExceedMaxLines;
    tp.dispose();
    Widget view(bool h) => SizedBox(
      width: width,
      child: CjkText(
        body,
        key: textKey,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: cut && h ? style.copyWith(color: color ?? white) : style,
      ),
    );
    if (!cut) return view(false);
    return Tap(
      tip: context.l10n.actionViewFullText,
      onTap: () => showTextDialog(context, title, text),
      builder: (_, h, _) => view(h),
    );
  }
}

class _PlRowView extends StatelessWidget {
  const _PlRowView({
    required this.i,
    required this.track,
    required this.added,
    required this.onPlay,
    this.playlist = '',
    this.onRemoved,
    this.reorderHandle,
    this.scroll,
  });
  final int i;
  final Track track;
  final String added;
  final VoidCallback onPlay;
  final String playlist;
  final VoidCallback? onRemoved;
  final Widget? reorderHandle;

  /// The list's controller; the playing row uses it to dim its fill as the row
  /// slides up against the pinned search and sort strip.
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final r = track;
    final off = track.ref?.unavailable ?? false;
    final current = app.track.key == track.key;
    final liked = app.liked.contains(track.key);
    void play() => current ? app.togglePlay() : onPlay();
    // Phones have no album or "date added" columns: index, cover, title, time
    if (mobileLayout) {
      return Tap(
        onTap: off ? null : play,
        onMenu: (p) => showMenu(
          context,
          p,
          trackMenu(context, track, playlist: playlist, onRemoved: onRemoved),
        ),
        builder: (_, h, _) {
          final body = Row(
            children: [
              RowIndex(
                n: i + 1,
                hover: h && !off,
                current: current,
                playing: app.playing,
                onTap: off ? null : play,
                width: 28,
              ),
              Cover(r.cover, w: 44, h: 44, r: 8),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tx(
                      r.title,
                      15,
                      w: w700,
                      c: current ? accent : (off ? P.faint : P.ink),
                    ),
                    const SizedBox(height: 4),
                    LinkText(
                      joinLinks([artistLinks(app, track)]),
                      style: ts(12, w: w500, c: P.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              tx(r.dur, 12, w: w600, c: P.faint, tnum: true),
            ],
          );
          final position = scroll?.hasClients == true ? scroll!.position : null;
          return AnimatedBuilder(
            // Only the playing row has a fill to fade, so it alone follows the
            // scroll. The position is the listenable here: the controller itself
            // only notifies when it attaches or detaches.
            animation: current && position != null
                ? position
                : const AlwaysStoppedAnimation<double>(0),
            child: body,
            builder: (context, child) => Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: squircle(12, color: _highlight(context)),
              child: child,
            ),
          );
        },
      );
    }
    return Tap(
      // Phones have no double tap: one tap plays
      onTap: mobileLayout && !off ? play : null,
      onDoubleTap: off || mobileLayout ? null : play,
      onMenu: (p) => showMenu(
        context,
        p,
        trackMenu(context, track, playlist: playlist, onRemoved: onRemoved),
      ),
      builder: (_, h, _) => AnimatedContainer(
        duration: fast,
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: squircle(
          12,
          color: current || h ? P.surface : P.surface.withValues(alpha: 0),
        ),
        child: Row(
          children: [
            RowIndex(
              n: i + 1,
              hover: h && !off,
              current: current,
              playing: app.playing,
              onTap: off ? null : play,
            ),
            Cover(r.cover, w: 40, h: 40, r: 6),
            const SizedBox(width: 12),
            SizedBox(
              width: 272,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tx(
                    r.title,
                    15,
                    w: w700,
                    c: current ? accent : (off ? P.faint : P.ink),
                  ),
                  const SizedBox(height: 5),
                  LinkText(
                    joinLinks([artistLinks(app, track)]),
                    style: ts(12, w: w500, c: P.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 228,
              child: LinkText(
                albumLinks(app, track),
                style: ts(13, w: w500, c: P.muted),
              ),
            ),
            const SizedBox(width: 12),
            tx(added, 13, w: w500, c: P.faint),
            const Spacer(),
            // Liked songs always show a red heart; others show an outlined heart only on hover
            if (h || liked) ...[
              HeartSmall(liked: liked, onTap: () => app.toggleLike(track)),
              const SizedBox(width: 8),
            ],
            tx(r.dur, 13, w: w600, c: P.faint, tnum: true),
            if (reorderHandle != null) ...[
              const SizedBox(width: 8),
              Opacity(opacity: h ? 1 : 0.45, child: reorderHandle!),
            ],
          ],
        ),
      ),
    );
  }

  /// Fill of the playing row: the normal surface further down the list, a
  /// dimmer tone once the row has slid up under the pinned strip, and the plain
  /// surface again when the list scrolls back.
  Color _highlight(BuildContext context) {
    if (context.app.track.key != track.key) {
      return P.surface.withValues(alpha: 0);
    }
    final dim = P.dark ? P.ground : Color.lerp(P.surface, P.ink, 0.14)!;
    return Color.lerp(dim, P.surface, _openness(context))!;
  }

  /// 1 while the row sits in the open list, 0 once its top has reached the top
  /// of the viewport (just under the pinned strip).
  double _openness(BuildContext context) {
    final scroll = this.scroll;
    final box = context.findRenderObject() as RenderBox?;
    if (scroll == null || !scroll.hasClients || box == null || !box.attached) {
      return 1;
    }
    // The offset the list must scroll to to put this row's top at the top of
    // the viewport; the difference with the current offset is how far below
    // the pinned strip the row currently sits.
    final target = RenderAbstractViewport.of(box)
        .getOffsetToReveal(box, 0)
        .offset;
    final gap = target - scroll.offset;
    return (gap / 200).clamp(0.0, 1.0);
  }
}

/// Six-dot desktop drag grip shown at the trailing edge of reorderable rows.
class _DragGrip extends StatelessWidget {
  const _DragGrip();

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(color: P.faint, shape: BoxShape.circle),
    );
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: SizedBox(
        width: 20,
        height: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var row = 0; row < 3; row++) ...[
              if (row > 0) const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [dot(), const SizedBox(width: 4), dot()],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Playlist cover in the phone header: square, rounded, with the same shadow
/// the album page's phone header uses.
class _PlCover extends StatelessWidget {
  const _PlCover({super.key, required this.id});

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
