import 'package:flutter/widgets.dart';

/// Shared breakpoints and layout helpers so every screen scales the same way
/// from a 320px phone to a 2560px desktop monitor.
class AppBreakpoints {
  static const double mobile = 640;
  static const double tablet = 1024;
  static const double desktop = 1280;
}

class Responsive {
  static const double contentMaxWidth = 1320;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isMobile(BuildContext context) =>
      width(context) < AppBreakpoints.mobile;

  static bool isTablet(BuildContext context) {
    final w = width(context);
    return w >= AppBreakpoints.mobile && w < AppBreakpoints.tablet;
  }

  static bool isDesktop(BuildContext context) =>
      width(context) >= AppBreakpoints.tablet;

  /// Horizontal gutters that grow with the viewport.
  static EdgeInsets pagePadding(BuildContext context, {double vertical = 0}) {
    final w = width(context);
    final double h;
    if (w >= AppBreakpoints.desktop) {
      h = 40;
    } else if (w >= AppBreakpoints.tablet) {
      h = 32;
    } else if (w >= AppBreakpoints.mobile) {
      h = 24;
    } else {
      h = 16;
    }
    return EdgeInsets.symmetric(horizontal: h, vertical: vertical);
  }

  static double sectionGap(BuildContext context) =>
      isMobile(context) ? 28 : 40;

  /// Wraps [child] in a centered, max-width column so content does not stretch
  /// across ultra-wide screens.
  static Widget centered(Widget child, {double maxWidth = contentMaxWidth}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
