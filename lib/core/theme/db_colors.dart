import 'package:flutter/material.dart';

/// Semantic colors for database types and score indicators.
class DbColors {
  DbColors._();

  // Database provider brand colors
  static const supabase = Color(0xFF34D399);
  static const pinecone = Color(0xFF6366F1);

  // Score indicator colors
  static const scoreHigh = Color(0xFF22C55E);
  static const scoreMedium = Color(0xFFF59E0B);
  static const scoreLow = Color(0xFFEF4444);

  /// Returns the score indicator color based on a similarity score.
  static Color scoreColor(double score) {
    if (score >= 0.9) return scoreHigh;
    if (score >= 0.7) return scoreMedium;
    return scoreLow;
  }

  // Terminal theme colors
  static const terminalBgDark = Color(0xFF0D0D14);
  static const terminalBgLight = Color(0xFF1E1E2E);
  static const terminalText = Color(0xFFCDD6F4);
  static const terminalPrompt = Color(0xFF89B4FA);
  static const terminalError = Color(0xFFF38BA8);
  static const terminalDim = Color(0xFF6C7086);
  static const terminalChipBgDark = Color(0xFF1E1E2E);
  static const terminalChipBgLight = Color(0xFF2A2A3C);
  static const terminalChipBorderDark = Color(0xFF313244);
  static const terminalChipBorderLight = Color(0xFF3A3A4C);
}
