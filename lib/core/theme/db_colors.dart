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
  static const terminalBgDark = Color(0xFF101113);
  static const terminalBgLight = Color(0xFF1E2023);
  static const terminalText = Color(0xFFECECEC);
  static const terminalPrompt = Color(0xFF89B4FA);
  static const terminalError = Color(0xFFF38BA8);
  static const terminalDim = Color(0xFF9A9DA3);
  static const terminalChipBgDark = Color(0xFF1E2023);
  static const terminalChipBgLight = Color(0xFF2A2D31);
  static const terminalChipBorderDark = Color(0xFF34363B);
  static const terminalChipBorderLight = Color(0xFF34363B);
}
