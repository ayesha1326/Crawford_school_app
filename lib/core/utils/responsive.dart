import 'package:flutter/material.dart';

/// Responsive layout breakpoints for Web Desktop, Tablet, and Android Mobile.
class AppResponsive {
  AppResponsive._();

  static const double tabletBreakpoint = 720;
  static const double desktopBreakpoint = 1080;

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return w >= tabletBreakpoint && w < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktopBreakpoint;

  static int gridColumns(
    BuildContext context, {
    int mobile = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    final w = MediaQuery.of(context).size.width;
    if (w >= desktopBreakpoint) return desktop;
    if (w >= tabletBreakpoint) return tablet;
    return mobile;
  }
}
