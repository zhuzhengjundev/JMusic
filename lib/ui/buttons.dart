// Common widgets: buttons.

import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../theme.dart';
import 'glass.dart';
import 'icons.dart';
import 'tap.dart';

/// Frosts what is behind [child], clipped to a rounded rectangle: a button on
/// artwork then reads as a pane of glass instead of a flat translucent chip.
Widget _frost(Widget child, double radius) =>
    Frosted(radius: radius, sigma: 6, child: child);

// ───────────── Buttons (Sketch component spec: L 48 / M 40 / S 32 × primary / secondary) ─────────────

enum BtnSize {
  l(48, 18, 20, 8, 14),
  m(40, 18, 20, 8, 14),
  s(32, 12, 16, 6, 13);

  const BtnSize(this.height, this.padH, this.icon, this.gap, this.font);
  final double height, padH, icon, gap, font;

  static BtnSize fromHeight(double h) {
    if (h >= 46) return BtnSize.l;
    if (h <= 34) return BtnSize.s;
    return BtnSize.m;
  }
}

/// danger: irreversible actions like delete or sign out, white text on red.
/// accent: filled with the theme color, for actions that should stand out
/// without the weight of a black button.
enum BtnKind { primary, secondary, danger, accent }

({Color bg, Color hover, Color press, Color fg}) _btnColors(
  BtnKind kind, {
  bool onCover = false,
  bool onLightCover = false,
}) {
  final darkSurface = onCover ? !onLightCover : P.dark;
  if (kind == BtnKind.accent) {
    // The theme color carries the fill; the label takes the page background
    // color, which is white on the saturated light swatches and ink on the pastel dark ones.
    return (
      bg: accent,
      hover: accent.withValues(alpha: 0.88),
      press: accent.withValues(alpha: 0.76),
      fg: P.ground,
    );
  }
  if (kind == BtnKind.danger) {
    return (
      bg: const Color(0xFFE5484D),
      hover: const Color(0xFFEC5D62),
      press: const Color(0xFFCE3F44),
      fg: white,
    );
  }
  if (kind == BtnKind.primary) {
    if (darkSurface) {
      return (
        bg: const Color(0xFFF7F7F8),
        hover: white,
        press: const Color(0xFFE4E4E7),
        fg: darkInk,
      );
    }
    return (
      bg: darkInk,
      hover: const Color(0xFF242428),
      press: const Color(0xFF303036),
      fg: white,
    );
  }
  // Secondary buttons: white 8% on dark/cover backgrounds (hover 12%, pressed 4%), black 6% on light backgrounds (hover 10%, pressed 4%).
  if (darkSurface) {
    return (
      bg: wa(0.08),
      hover: wa(0.12),
      press: wa(0.04),
      fg: const Color(0xFFF7F7F8),
    );
  }
  return (
    bg: ba(onLightCover ? 0.08 : 0.06),
    hover: ba(onLightCover ? 0.12 : 0.10),
    press: ba(0.04),
    fg: darkInk,
  );
}

/// Standard capsule button (L 48 / M 40 / S 32 × primary / secondary, text or icon + text).
class Btn extends StatelessWidget {
  const Btn({
    super.key,
    required this.label,
    this.icon,
    this.iconWidget,
    this.size = BtnSize.m,
    this.kind = BtnKind.secondary,
    this.onTap,
    this.enabled = true,
    this.onCover = false,
    this.onLightCover = false,
    this.tip,
    this.tipOnCover = false,
    this.expand = false,
    this.glass = false,
  });

  /// Fills the given width (two equal-width buttons in a dialog), content centered.
  final bool expand;
  final String label;
  final String? icon;
  final Widget? iconWidget;
  final BtnSize size;
  final BtnKind kind;
  final VoidCallback? onTap;
  final bool enabled, onCover, onLightCover, tipOnCover;

  /// Blurs what is behind the button and adds the sheen of glass, keeping the
  /// kind's colours (on plain pages, not only on artwork).
  final bool glass;
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onTap != null;
    final c = _btnColors(kind, onCover: onCover, onLightCover: onLightCover);
    // Buttons on artwork frost what is behind them instead of only tinting it.
    final frosted = onCover || glass;
    final rim = onLightCover ? ba(0.14) : wa(0.22);
    Widget w = Tap(
      onTap: active ? onTap : null,
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      tip: tip,
      tipOnCover: tipOnCover || onCover,
      builder: (_, h, p) {
        final raw = active ? (p ? c.press : (h ? c.hover : c.bg)) : c.bg;
        // A glass primary stays translucent, so the artwork tints the pill
        // instead of being completely hidden behind it
        final fill = glass && kind == BtnKind.primary
            ? raw.withValues(alpha: 0.82)
            : raw;
        Widget surface = AnimatedContainer(
          duration: fast,
          height: size.height,
          padding: EdgeInsets.symmetric(horizontal: size.padH),
          decoration: squircle(
            size.height / 2,
            color: glass ? null : fill,
            gradient: glass ? glassSheen(fill) : null,
            side: onCover ? BorderSide(color: rim, width: 0.8) : null,
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconWidget != null) ...[
                iconWidget!,
                SizedBox(width: size.gap),
              ] else if (icon != null) ...[
                Ico(icon!, size: size.icon, color: c.fg),
                SizedBox(width: size.gap),
              ],
              expand
                  ? Flexible(
                      child: tx(
                        label,
                        size.font,
                        w: w700,
                        c: c.fg,
                        f: F.semi,
                        align: TextAlign.center,
                      ),
                    )
                  : tx(label, size.font, w: w700, c: c.fg, f: F.semi),
            ],
          ),
        );
        if (frosted) surface = _frost(surface, size.height / 2);
        return PressScale(pressed: p && active, down: 0.95, child: surface);
      },
    );
    if (!enabled) w = Opacity(opacity: 0.4, child: w);
    return w;
  }
}

/// Standard round icon button (L 48 / M 40 / S 32 × primary / secondary, icons L 20 / M 18 / S 16).
class IconBtn extends StatelessWidget {
  const IconBtn(
    this.icon, {
    super.key,
    this.size = BtnSize.m,
    this.kind = BtnKind.secondary,
    this.onTap,
    this.enabled = true,
    this.onCover = false,
    this.onLightCover = false,
    this.fg,
    this.tip,
    this.tipOnCover = false,
    this.glass = false,
  });

  final String icon;
  final BtnSize size;
  final BtnKind kind;
  final VoidCallback? onTap;
  final bool enabled, onCover, onLightCover, tipOnCover;

  /// Blurs what is behind the button and adds the sheen of glass.
  final bool glass;
  final Color? fg;
  final String? tip;

  /// Directional triangle icons look off-center when geometrically centered in a round button, so they're nudged to center visually.
  static double _opticalDx(String icon) => switch (icon) {
    'next' => 1.5,
    'previous' => -1.5,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) {
    final active = enabled && onTap != null;
    final c = _btnColors(kind, onCover: onCover, onLightCover: onLightCover);
    final frosted = onCover || glass;
    final rim = onLightCover ? ba(0.14) : wa(0.22);
    final dx = _opticalDx(icon);
    Widget ico = Ico(icon, size: size.icon, color: fg ?? c.fg);
    if (dx != 0) ico = Transform.translate(offset: Offset(dx, 0), child: ico);
    Widget w = Tap(
      onTap: active ? onTap : null,
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      tip: tip,
      tipOnCover: tipOnCover || onCover,
      builder: (_, h, p) {
        final fill = active ? (p ? c.press : (h ? c.hover : c.bg)) : c.bg;
        Widget circle = AnimatedContainer(
          duration: fast,
          width: size.height,
          height: size.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: glass ? null : fill,
            shape: BoxShape.circle,
            gradient: glass ? glassSheen(fill) : null,
            border: onCover ? Border.all(color: rim, width: 0.8) : null,
          ),
          child: ico,
        );
        if (frosted) circle = _frost(circle, size.height / 2);
        return PressScale(pressed: p && active, child: circle);
      },
    );
    if (!enabled) w = Opacity(opacity: 0.4, child: w);
    return w;
  }
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key, required this.onTap, this.onWash = false});
  final VoidCallback onTap;

  /// True when the button floats straight on a dark cover wash: the frosted
  /// disc from Now Playing's header (white icon, thin rim, drop shadow).
  final bool onWash;

  @override
  Widget build(BuildContext context) {
    if (!onWash) {
      return IconBtn(
        'chevron-left',
        size: BtnSize.m,
        onTap: onTap,
        tip: context.l10n.actionBack,
        glass: true,
      );
    }
    const disc = 38.0;
    return Tap(
      onTap: onTap,
      tip: context.l10n.actionBack,
      tipOnCover: true,
      builder: (_, h, p) => SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: PressScale(
            pressed: p,
            down: 0.86,
            child: Container(
              width: disc,
              height: disc,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: wa(p ? 0.24 : (h ? 0.18 : 0.12)),
                border: Border.all(color: wa(0.22), width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: ba(0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Ico('chevron-left', size: 20, color: white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Primary button: the spec's Primary capsule "▶ Play".
class PlayPill extends StatelessWidget {
  const PlayPill({
    super.key,
    this.label,
    this.height = 48,
    this.onTap,
    this.icon = 'play',
    this.onCover = false,
    this.glass = false,
  });
  final String? label;
  final String icon;
  final double height;
  final VoidCallback? onTap;
  final bool onCover;
  final bool glass;

  @override
  Widget build(BuildContext context) => Btn(
    label: label ?? context.l10n.actionPlay,
    icon: icon,
    size: BtnSize.fromHeight(height),
    kind: BtnKind.primary,
    onTap: onTap,
    onCover: onCover,
    glass: glass,
  );
}

/// Secondary button: the spec's Secondary capsule, optionally with an icon.
class SoftPill extends StatelessWidget {
  const SoftPill({
    super.key,
    required this.label,
    this.icon,
    this.height = 40,
    this.onTap,
    this.onCover = false,
    this.tip,
    this.glass = false,
  });
  final String label;
  final String? icon;
  final double height;
  final VoidCallback? onTap;
  final bool onCover;
  final String? tip;
  final bool glass;

  @override
  Widget build(BuildContext context) => Btn(
    label: label,
    icon: icon,
    size: BtnSize.fromHeight(height),
    kind: BtnKind.secondary,
    onTap: onTap,
    onCover: onCover,
    tip: tip,
    glass: glass,
  );
}
