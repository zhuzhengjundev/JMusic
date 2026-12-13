import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';

// ───────────── Floating phone chrome metrics ─────────────

/// Height of the floating bottom navigation capsule.
const phoneNavHeight = 56.0;

/// Height of the floating mini player capsule above it.
const phoneMiniHeight = 64.0;

/// Margin below the navigation capsule, and the gap between the two capsules.
const phoneChromeGap = 10.0;

/// Side margin of both capsules.
const phoneChromeEdge = 12.0;

/// What a page must leave free at the bottom so its last row clears the
/// floating chrome (both capsules, their margins and the gesture inset).
double phoneChromeHeight(BuildContext context) =>
    phoneNavHeight +
    phoneMiniHeight +
    phoneChromeGap * 2 +
    MediaQuery.paddingOf(context).bottom;

// ───────────── Frosted glass ─────────────

/// A bottom sheet's frost: rounds the sheet's top corners, blurs the page
/// behind it and lets the caller keep its own tint, so dense text stays
/// readable over whatever is underneath.
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    super.key,
    required this.child,
    this.radius = 24,
    this.sigma = 22,
    this.floating = false,
  });

  final Widget child;
  final double radius;

  /// Blur strength; larger reads as thicker glass and costs more.
  final double sigma;

  /// Rounds all four corners (a sheet that floats above the bottom edge)
  /// instead of only the top ones.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: floating
          ? BorderRadius.circular(radius)
          : BorderRadius.vertical(top: Radius.circular(radius)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: ui.TileMode.clamp,
        ),
        child: child,
      ),
    );
  }
}

/// Blurs whatever is painted behind [child], clipped to a squircle: small
/// surfaces (buttons, chips) use it so they read as a pane of glass rather
/// than a flat translucent fill.
class Frosted extends StatelessWidget {
  const Frosted({
    super.key,
    required this.child,
    required this.radius,
    this.sigma = 6,
  });

  final Widget child;
  final double radius;
  final double sigma;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: ShapeBorderClipper(
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: ui.TileMode.clamp,
        ),
        child: child,
      ),
    );
  }
}

/// A top-down highlight that gives a button the gloss of glass: a white veil
/// fading into [base]. The veil is composited into the fill's own alpha, so a
/// faint tint stays faint instead of turning into a solid block.
LinearGradient glassSheen(Color base) {
  final s = P.dark ? 0.1 : 0.2;
  final a = base.a;
  final alpha = 1 - (1 - s) * (1 - a);
  double channel(double c) =>
      alpha == 0 ? 0 : ((s + (1 - s) * a * c) / alpha).clamp(0.0, 1.0);
  final top = base.withValues(
    alpha: alpha,
    red: channel(base.r),
    green: channel(base.g),
    blue: channel(base.b),
  );
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [top, base],
    stops: const [0, 0.7],
  );
}

/// A frosted panel: blurs whatever is painted beneath it, then tints it and
/// adds the rim highlight and shadow that make it read as glass rather than a
/// flat translucent block. Needs content drawn underneath to be worth it.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 28,
    this.sigma = 20,
    this.tint,
    this.padding,
    this.shadow = true,
  });

  final Widget child;
  final double radius;

  /// Blur strength; larger reads as thicker glass and costs more.
  final double sigma;

  /// Frost colour; defaults to a white haze (light) or a smoke tint (dark).
  final Color? tint;
  final EdgeInsetsGeometry? padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final dark = P.dark;
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return DecoratedBox(
      // The shadow sits outside the clip, so it isn't blurred or cut off
      decoration: squircle(
        radius,
        shadows: shadow
            ? [
                BoxShadow(
                  color: ba(dark ? 0.42 : 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: ui.TileMode.clamp,
          ),
          child: DecoratedBox(
            decoration: squircle(
              radius,
              // Thin tint, so the page behind stays visible through the frost
              color: tint ?? (dark ? wa(0.1) : wa(0.28)),
              // Slight sheen toward the top, like light on a pane
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark ? [wa(0.05), wa(0)] : [wa(0.14), wa(0)],
              ),
              side: BorderSide(color: dark ? wa(0.14) : wa(0.5), width: 1),
            ),
            child: padding == null
                ? child
                : Padding(padding: padding!, child: child),
          ),
        ),
      ),
    );
  }
}
