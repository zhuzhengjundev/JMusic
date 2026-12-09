// Comments on the Now Playing page (final · Now Playing · Comments): every comment the same size, with avatar, name,
// time, body, likes and reply; a reply is a normal comment quoting the one it replies to under the body.
// Writing a comment or reply opens the common dialog with a multiline input.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../comments.dart';
import '../data.dart';
import '../l10n/l10n.dart';
import '../music/models.dart' as m;
import '../music/source.dart';
import '../state.dart';
import '../theme.dart';
import '../ui.dart';
import 'common.dart';
import 'home_sections.dart' show playsText;

String _err(Object e, String fallback) =>
    e is SourceError && e.reason.isNotEmpty ? e.reason : fallback;

/// Width of the comments area (the action row above and every comment row below share it,
/// so their right edges align); three quarters of the original 760.
const commentsWidth = 570.0;

/// 3 days ago, May 12 (this year), Jan 3, 2024.
String commentTime(int ms, AppLocalizations l) {
  if (ms <= 0) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return l.timeJustNow;
  if (d.inHours < 1) return l.timeMinutesAgo(d.inMinutes);
  if (d.inDays < 1) return l.timeHoursAgo(d.inHours);
  if (d.inDays < 30) return l.timeDaysAgo(d.inDays);
  return t.year == DateTime.now().year
      ? l.dateMonthDay(t.month, t.day)
      : l.dateYearMonthDay(t.year, t.month, t.day);
}

class CommentsPanel extends StatefulWidget {
  const CommentsPanel({super.key, required this.track});
  final Track track;

  @override
  State<CommentsPanel> createState() => _CommentsPanelState();
}

class _CommentsPanelState extends State<CommentsPanel> {
  CommentSort _sort = CommentSort.hot;

  @override
  Widget build(BuildContext context) {
    final feed = context.app.commentsOf(widget.track, _sort);
    if (feed == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: feed,
      builder: (context, _) => Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(
          width: commentsWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 32,
                child: Row(
                  children: [
                    for (final s in CommentSort.values) ...[
                      _SortTab(
                        label: s == CommentSort.hot
                            ? context.l10n.commentSortHot
                            : context.l10n.commentSortLatest,
                        active: s == _sort,
                        onTap: () => setState(() => _sort = s),
                      ),
                      const SizedBox(width: 16),
                    ],
                    // Absorbs the slack and keeps the write button at the content edge; the count
                    // is right-aligned and shrinks with an ellipsis when the space gets tight.
                    Expanded(
                      child: feed.total > 0
                          ? tx(
                              context.l10n.countComments(playsText(feed.total)),
                              13,
                              c: wa(0.5),
                              align: TextAlign.end,
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (feed.canPost) ...[
                      const SizedBox(width: 16),
                      Btn(
                        label: context.l10n.commentWrite,
                        icon: 'edit',
                        size: BtnSize.s,
                        onCover: true,
                        onTap: () => openComposer(context, widget.track, feed),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Expanded(child: _list(feed)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(CommentFeed feed) {
    final l = context.l10n;
    if (feed.items.isEmpty) {
      final s = feed.loading || feed.more
          ? l.stateLoading
          : feed.error ?? l.commentEmpty;
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: tx(s, 15, w: w600, c: wa(0.5)),
      );
    }
    return ScrollEdgeFade(
      child: ScrollConfiguration(
        behavior: const NoBars(),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.extentAfter < 400) feed.loadMore();
            return false;
          },
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: feed.items.length + (feed.more ? 1 : 0),
            itemBuilder: (context, i) {
              if (i == feed.items.length) {
                // Keep fetching even when the list is too short to scroll
                scheduleMicrotask(feed.loadMore);
                return Padding(
                  padding: const EdgeInsets.only(left: 44, top: 4),
                  child: tx(l.stateLoading, 13, c: wa(0.45)),
                );
              }
              final c = feed.items[i];
              return FadeIn(
                key: ValueKey(c.id),
                delay: math.min(i, 8) * 30,
                child: _CommentRow(
                  comment: c,
                  onLike: feed.canLike ? () => _like(feed, c) : null,
                  onReply: feed.canPost
                      ? () => openComposer(
                          context,
                          widget.track,
                          feed,
                          replyTo: c,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _like(CommentFeed feed, m.Comment c) async {
    try {
      await feed.like(c);
    } catch (e) {
      showToast(_err(e, L.commentLikeFailed));
    }
  }
}

class _SortTab extends StatelessWidget {
  const _SortTab({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    builder: (_, h, _) => AnimatedDefaultTextStyle(
      duration: fast,
      style: ts(14, w: w700, c: wa(active ? 1 : (h ? 0.75 : 0.5))),
      child: CjkText(label),
    ),
  );
}

/// Commenter avatar: the image if the source gives one, otherwise the first character of the name.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.url});
  final String name, url;

  static const size = 32.0;

  @override
  Widget build(BuildContext context) {
    if (url.isNotEmpty) return Cover(url, w: size, h: size, r: size / 2);
    final first = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: wa(0.14), shape: BoxShape.circle),
      child: tx(first.toUpperCase(), size * 0.42, w: w700, c: wa(0.85)),
    );
  }
}

/// The comment being replied to: a vertical line on the left, "@name:" followed by the body, at most two lines.
class _Quote extends StatelessWidget {
  const _Quote(this.q);
  final m.CommentQuote q;

  static const size = 13.0;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(width: 2, decoration: squircle(1, color: wa(0.2))),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: CjkText.rich(
              TextSpan(
                children: [
                  if (q.userName.isNotEmpty)
                    TextSpan(
                      text: '@${q.userName}：',
                      style: ts(size, w: w700, c: wa(0.6)),
                    ),
                  TextSpan(text: q.text),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ts(size, w: w500, c: wa(0.6), h: 1.5),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment, this.onLike, this.onReply});
  final m.Comment comment;
  final VoidCallback? onLike, onReply;

  @override
  Widget build(BuildContext context) {
    final c = comment;
    final likeColor = c.liked ? accent : wa(0.55);
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(name: c.userName, url: c.userImageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tx(
                  c.userName.isEmpty
                      ? context.l10n.commentAnonymous
                      : c.userName,
                  13,
                  w: w700,
                  c: white,
                ),
                const SizedBox(height: 4),
                CjkText(
                  c.text,
                  style: ts(14, w: w500, c: wa(0.85), h: 1.57),
                ),
                if (c.replyTo != null) ...[
                  const SizedBox(height: 8),
                  _Quote(c.replyTo!),
                ],
                const SizedBox(height: 8),
                // Time at the bottom left, likes and reply at the bottom right
                Row(
                  children: [
                    tx(
                      commentTime(c.time, context.l10n),
                      12,
                      w: w500,
                      c: wa(0.45),
                    ),
                    const Spacer(),
                    Tap(
                      onTap: onLike,
                      cursor: onLike == null
                          ? MouseCursor.defer
                          : SystemMouseCursors.click,
                      builder: (_, h, _) => Opacity(
                        opacity: h && onLike != null ? 1 : 0.9,
                        child: Row(
                          children: [
                            Ico('thumbs-up', size: 16, color: likeColor),
                            if (c.likes > 0) ...[
                              const SizedBox(width: 6),
                              tx(playsText(c.likes), 12, w: w600, c: likeColor),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (onReply != null) ...[
                      const SizedBox(width: 20),
                      Tap(
                        onTap: onReply,
                        builder: (_, h, _) => tx(
                          context.l10n.commentReply,
                          12,
                          w: w600,
                          c: wa(h ? 0.85 : 0.55),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───── Input layer ─────

/// Opens the comment composer: the app's common dialog, for a comment or a reply to [replyTo].
void openComposer(
  BuildContext context,
  Track track,
  CommentFeed feed, {
  m.Comment? replyTo,
}) {
  final l = context.l10n;
  final text = TextEditingController();
  final focus = FocusNode();
  final ready = ValueNotifier(false);
  var finished = false;
  late VoidCallback close;
  text.addListener(() => ready.value = text.text.trim().isNotEmpty);

  void finish() {
    if (finished) return;
    finished = true;
    close();
    // Free the controllers once the dialog (and the field showing them) is gone
    WidgetsBinding.instance.addPostFrameCallback((_) {
      text.dispose();
      focus.dispose();
      ready.dispose();
    });
  }

  void submit() {
    final body = text.text.trim();
    if (body.isEmpty || finished) return;
    ready.value = false;
    feed
        .post(body, replyTo: replyTo)
        .then((_) {
          showToast(replyTo == null ? L.commentPosted : L.commentReplyPosted);
          finish();
        })
        .catchError((Object e) {
          showToast(_err(e, L.commentPostFailed));
          if (!finished) ready.value = text.text.trim().isNotEmpty;
        });
  }

  openActionDialog(
    context,
    icon: 'edit',
    title: replyTo == null ? l.commentWrite : l.commentReply,
    message: replyTo == null ? track.title : replyTo.userName,
    content: _CommentField(
      controller: text,
      focus: focus,
      placeholder: replyTo == null
          ? l.commentPlaceholder
          : l.commentReplyPlaceholder(replyTo.userName),
    ),
    action: replyTo == null ? l.commentPost : l.commentReply,
    canSubmit: ready,
    onSubmit: submit,
    onCancel: finish,
    bindClose: (c) => close = c,
  );
  // The dialog focuses its own layer first (for Esc); the field takes focus after that
  WidgetsBinding.instance.addPostFrameCallback((_) => focus.requestFocus());
}

/// The multiline input inside the composer: placeholder on top, character count at the bottom left.
class _CommentField extends StatelessWidget {
  const _CommentField({
    required this.controller,
    required this.focus,
    required this.placeholder,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final style = ts(15, w: w500, c: P.ink, h: 1.5);
    return Container(
      height: 148,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: squircle(20, color: P.dark ? wa(0.08) : ba(0.06)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                ListenableBuilder(
                  listenable: controller,
                  builder: (_, _) => controller.text.isEmpty
                      ? IgnorePointer(
                          child: CjkText(
                            placeholder,
                            style: style.copyWith(color: P.faint),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                ScrollConfiguration(
                  behavior: const NoBars(),
                  child: SelectionGestures(
                    builder: (_, key) => EditableText(
                      key: key,
                      rendererIgnoresPointer: true,
                      controller: controller,
                      focusNode: focus,
                      autofocus: true,
                      style: style,
                      cursorColor: accent,
                      backgroundCursorColor: P.muted,
                      selectionColor: accent.withValues(alpha: 0.35),
                      cursorWidth: 2,
                      cursorRadius: const Radius.circular(1),
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(commentLimit),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: controller,
            builder: (_, _) => tx(
              '${controller.text.characters.length} / $commentLimit',
              12,
              w: w600,
              c: P.dark ? wa(0.35) : P.faint,
              tnum: true,
            ),
          ),
        ],
      ),
    );
  }
}
