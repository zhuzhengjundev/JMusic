import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../music/models.dart' as m;
import '../music/source.dart';
import '../state.dart';
import '../theme.dart';
import '../ui.dart';
import 'common.dart';

/// Imports a playlist from a list of song names: pasted text or a text file.
/// Reading and matching happen in a dialog, which also names the playlist and
/// creates it once every line has been searched.
class ImportPlaylistPage extends StatefulWidget {
  const ImportPlaylistPage({super.key});

  @override
  State<ImportPlaylistPage> createState() => _ImportPlaylistPageState();
}

class _ImportPlaylistPageState extends State<ImportPlaylistPage> {
  final _list = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _list.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// "1. 晴天 - 周杰伦  04:29" → "晴天 - 周杰伦": strips list numbers and the
  /// duration some exports put at the end of the line.
  static String query(String line) => line
      .replaceFirst(RegExp(r'^\s*\d+\s*[.、)]\s*'), '')
      .replaceFirst(RegExp(r'\s+\d{1,2}:\d{2}(:\d{2})?\s*$'), '')
      .trim();

  /// Every non-empty line, with list numbers and durations stripped.
  static List<String> parse(String text) => [
    for (final line in text.split('\n'))
      if (line.trim().isNotEmpty) query(line),
  ];

  Future<void> _pickFile() async {
    const group = XTypeGroup(
      label: 'text',
      extensions: ['txt', 'csv', 'json', 'm3u', 'm3u8'],
    );
    final file = await openFile(acceptedTypeGroups: const [group]);
    if (file == null) return;
    try {
      final text = await file.readAsString();
      if (!mounted) return;
      _list.text = text;
      _open(text);
    } catch (_) {
      if (mounted) showToast(context.l10n.importPlaylistFileFailed);
    }
  }

  void _open([String? text]) {
    final lines = parse(text ?? _list.text);
    if (lines.isEmpty) {
      showToast(context.l10n.importPlaylistEmpty);
      return;
    }
    _focus.unfocus();
    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ImportDialog(
        lines: lines,
        onClose: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final l = context.l10n;
    final source = app.sources[app.sourceId];
    final supported =
        source != null &&
        source.can(Op.createPlaylist) &&
        source.can(Op.addToPlaylist);
    return ScrollEdgeFade(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          mobileLayout ? 20 : 40,
          12,
          mobileLayout ? 20 : 40,
          140,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackBtn(onTap: app.back),
            const SizedBox(height: 18),
            tx(l.importPlaylistTitle, 26, w: w900, f: F.wide),
            const SizedBox(height: 6),
            tx(l.importPlaylistHint, 13, w: w500, c: P.muted),
            const SizedBox(height: 24),
            if (!supported) ...[
              tx(l.importPlaylistUnsupported, 14, w: w600, c: P.muted),
              const SizedBox(height: 20),
            ],
            tx(l.importPlaylistSource, 12, w: w700, c: P.muted),
            const SizedBox(height: 8),
            Container(
              height: 200,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: squircle(
                14,
                color: P.dark ? wa(0.06) : ba(0.04),
                side: BorderSide(color: P.dark ? wa(0.08) : ba(0.06)),
              ),
              child: InputBox(
                controller: _list,
                focusNode: _focus,
                placeholder: l.importPlaylistPlaceholder,
                size: 14,
                expands: true,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Btn(
                    label: l.importPlaylistPickFile,
                    icon: 'folder',
                    expand: true,
                    onTap: _pickFile,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _list,
                    builder: (_, value, _) => Btn(
                      label: l.importPlaylistMatch,
                      icon: 'search',
                      kind: BtnKind.accent,
                      expand: true,
                      enabled: supported && value.text.trim().isNotEmpty,
                      onTap: _open,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One parsed line, and the song it was matched to (null when nothing matched).
class _Entry {
  _Entry(this.query);
  final String query;
  m.Track? track;
}

/// The matching and naming step: searches every line on open, lists what was
/// found, and creates the playlist from the bottom of the card.
class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.lines, required this.onClose});
  final List<String> lines;
  final VoidCallback onClose;

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  final _entries = <_Entry>[];
  bool _busy = true;
  bool _creating = false;
  int _done = 0;

  @override
  void initState() {
    super.initState();
    // Matches run after the first frame, so the dialog is on screen already
    WidgetsBinding.instance.addPostFrameCallback((_) => _match());
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _match() async {
    final app = context.appRead;
    final source = app.sources[app.sourceId];
    _entries.addAll([for (final line in widget.lines) _Entry(line)]);
    if (source == null) {
      setState(() => _busy = false);
      return;
    }
    setState(() {});
    for (var i = 0; i < _entries.length; i++) {
      final e = _entries[i];
      if (e.query.isNotEmpty) {
        try {
          final r = await source.search(e.query, m.SearchKind.tracks);
          e.track = _best(r.tracks, e.query);
        } catch (_) {
          // Leave the line unmatched: it can be dropped or retried by hand
        }
      }
      if (!mounted) return;
      setState(() => _done = i + 1);
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  /// Search results come ranked; prefer a title that the line actually contains,
  /// so "晴天 - 周杰伦" does not land on a cover version.
  static m.Track? _best(List<m.Track> tracks, String query) {
    if (tracks.isEmpty) return null;
    final low = query.toLowerCase();
    for (final t in tracks) {
      if (low.contains(t.name.toLowerCase())) return t;
    }
    return tracks.first;
  }

  /// The user's playlists in the current source; an empty list when they can't
  /// be listed, so the import still goes through without the duplicate prompt.
  Future<List<m.Playlist>> _existingPlaylists(AppState app) async {
    try {
      return await app.editablePlaylists(app.sourceId);
    } catch (_) {
      return const [];
    }
  }

  /// "导入歌单" when free, otherwise the first free "导入歌单2", "导入歌单3"…
  static String _nextName(String base, List<m.Playlist> existing) {
    final names = {for (final p in existing) p.name};
    for (var i = 2; ; i++) {
      final candidate = '$base$i';
      if (!names.contains(candidate)) return candidate;
    }
  }

  /// Asks whether to merge into the playlist that already has the default name:
  /// true = merge, false = create the numbered copy, null = dismissed.
  Future<bool?> _askMerge(String name, String next) {
    final l = context.l10n;
    final done = Completer<bool?>();
    showDialogCard(
      context,
      title: l.importPlaylistSameNameTitle,
      onClose: () {
        if (!done.isCompleted) done.complete(null);
      },
      body: (close) {
        void finish(bool merge) {
          if (!done.isCompleted) done.complete(merge);
          close();
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tx(
              l.importPlaylistSameNameMessage(name, next),
              14,
              w: w500,
              c: P.muted,
              lines: null,
              h: 22 / 14,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Btn(
                    label: l.importPlaylistCreate,
                    size: BtnSize.l,
                    expand: true,
                    onTap: () => finish(false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Btn(
                    label: l.importPlaylistMerge,
                    kind: BtnKind.accent,
                    size: BtnSize.l,
                    expand: true,
                    onTap: () => finish(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    return done.future;
  }

  Future<void> _create() async {
    final l = context.l10n;
    final app = context.appRead;
    final ids = [
      for (final e in _entries)
        if (e.track != null) e.track!.id,
    ];
    final typed = _name.text.trim();
    final base = typed.isEmpty ? l.importPlaylistDefaultName : typed;
    var name = base;
    setState(() => _creating = true);
    if (typed.isEmpty) {
      final existing = await _existingPlaylists(app);
      if (!mounted) return;
      m.Playlist? same;
      for (final p in existing) {
        if (p.name == base) {
          same = p;
          break;
        }
      }
      if (same != null) {
        final next = _nextName(base, existing);
        final merge = await _askMerge(base, next);
        if (!mounted) return;
        if (merge == null) {
          setState(() => _creating = false);
          return;
        }
        if (merge) {
          final ok = await app.addTracksToPlaylist(same.id, ids);
          if (!mounted) return;
          setState(() => _creating = false);
          if (!ok) {
            showToast(l.importPlaylistMergeFailed);
            return;
          }
          widget.onClose();
          showToast(l.importPlaylistMerged(same.name));
          return;
        }
        name = next;
      }
    }
    final ok = await app.createPlaylistFrom(name, ids);
    if (!mounted) return;
    setState(() => _creating = false);
    if (!ok) {
      showToast(l.importPlaylistCreateFailed);
      return;
    }
    widget.onClose();
    showToast(l.importPlaylistCreated(name));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final matched = _entries.where((e) => e.track != null).length;
    final missed = _entries.length - matched;
    final ready = !_busy && !_creating && matched > 0;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onClose,
            child: ColoredBox(color: ba(0.45)),
          ),
        ),
        Center(
          child: Container(
            width: size.width > 520 ? 460 : size.width - 32,
            height: size.height * 0.66,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: squircle(
              24,
              color: P.dark ? const Color(0xFF1C1C1F) : P.floating,
              side: BorderSide(color: P.dark ? wa(0.08) : ba(0.08)),
              shadows: [
                BoxShadow(
                  color: ba(P.dark ? 0.6 : 0.2),
                  blurRadius: 48,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.centerLeft,
                        decoration: squircle(
                          12,
                          color: P.dark ? wa(0.06) : ba(0.04),
                        ),
                        child: InputBox(
                          controller: _name,
                          focusNode: _nameFocus,
                          placeholder: l.importPlaylistNameHint,
                          size: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconBtn('close', size: BtnSize.m, onTap: widget.onClose),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _busy
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Spinner(size: 22),
                              const SizedBox(height: 14),
                              tx(
                                l.importPlaylistLoading,
                                14,
                                w: w600,
                                c: P.muted,
                              ),
                              const SizedBox(height: 6),
                              tx(
                                l.importPlaylistProgress(
                                  _done,
                                  _entries.length,
                                ),
                                12,
                                w: w500,
                                c: P.faint,
                              ),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                tx(
                                  l.importPlaylistMatched(matched),
                                  12,
                                  w: w700,
                                  c: P.ink,
                                ),
                                const SizedBox(width: 10),
                                if (missed > 0)
                                  tx(
                                    l.importPlaylistUnmatched(missed),
                                    12,
                                    w: w600,
                                    c: P.muted,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                itemCount: _entries.length,
                                itemBuilder: (context, i) => _row(context, i),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: Btn(
                    label: l.importPlaylistCreate,
                    kind: BtnKind.accent,
                    expand: true,
                    enabled: ready,
                    onTap: _create,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, int i) {
    final e = _entries[i];
    final t = e.track;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            if (t != null)
              Cover(t.album.imageUrl, w: 32, h: 32, r: 6)
            else
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: squircle(6, color: P.dark ? wa(0.06) : ba(0.04)),
                child: Ico('music', size: 15, color: P.faint),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tx(
                    t?.name ?? e.query,
                    13,
                    w: w600,
                    c: t == null ? P.faint : P.ink,
                    lines: 1,
                  ),
                  if (t != null)
                    tx(t.artistNames, 11, w: w500, c: P.muted, lines: 1),
                ],
              ),
            ),
            IconBtn(
              'close',
              size: BtnSize.s,
              onTap: () => setState(() => _entries.removeAt(i)),
            ),
          ],
        ),
      ),
    );
  }
}
