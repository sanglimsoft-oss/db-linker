import 'package:flutter/material.dart';

/// Breakpoints for responsive layout.
class Breakpoints {
  Breakpoints._();
  static const double desktop = 768;
  static const double tablet = 600;
}

/// Returns true if the current screen width is desktop-sized.
bool isDesktop(BuildContext context) =>
    MediaQuery.of(context).size.width >= Breakpoints.desktop;

bool isTablet(BuildContext context) =>
    MediaQuery.of(context).size.width >= Breakpoints.tablet;

/// A widget that renders different layouts based on screen width.
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= Breakpoints.desktop && desktop != null) return desktop!;
    if (width >= Breakpoints.tablet && tablet != null) return tablet!;
    return mobile;
  }
}

/// A two-column desktop layout with a sidebar and main content area.
class DesktopTwoPanel extends StatelessWidget {
  final Widget sidebar;
  final Widget main;
  final double sidebarWidth;

  const DesktopTwoPanel({
    super.key,
    required this.sidebar,
    required this.main,
    this.sidebarWidth = 260,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: sidebarWidth, child: sidebar),
        const VerticalDivider(width: 1),
        Expanded(child: main),
      ],
    );
  }
}
