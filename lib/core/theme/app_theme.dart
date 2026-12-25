import 'package:flutter/material.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

/// The shared SanglimSoft theme in both brightnesses.
class AppTheme {
  AppTheme._();

  static ThemeData get light => sanglimTheme(Brightness.light);

  static ThemeData get dark => sanglimTheme(Brightness.dark);
}
