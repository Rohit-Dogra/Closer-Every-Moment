import 'package:flutter/material.dart';

/// Shared breakpoints and spacing for small phones.
class R {
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool compact(BuildContext context) => width(context) < 380;

  static bool medium(BuildContext context) => width(context) >= 380 && width(context) < 600;

  static EdgeInsets pagePadding(BuildContext context) {
    final w = width(context);
    final h = MediaQuery.sizeOf(context).height;
    final horizontal = w < 360 ? 16.0 : w < 420 ? 18.0 : 20.0;
    final bottom = h < 700 ? 20.0 : 28.0;
    return EdgeInsets.fromLTRB(horizontal, 10, horizontal, bottom);
  }

  static double mapPanelHeight(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    if (h < 640) return h * 0.38;
    if (h < 780) return h * 0.44;
    return h * 0.48;
  }
}
