import 'package:flutter/material.dart';

const _keywords = {
  'SELECT',
  'FROM',
  'WHERE',
  'AND',
  'OR',
  'NOT',
  'IN',
  'IS',
  'NULL',
  'AS',
  'ON',
  'JOIN',
  'LEFT',
  'RIGHT',
  'INNER',
  'OUTER',
  'FULL',
  'CROSS',
  'INSERT',
  'INTO',
  'VALUES',
  'UPDATE',
  'SET',
  'DELETE',
  'CREATE',
  'DROP',
  'TABLE',
  'INDEX',
  'VIEW',
  'TRIGGER',
  'PROCEDURE',
  'FUNCTION',
  'DATABASE',
  'ALTER',
  'ADD',
  'COLUMN',
  'CONSTRAINT',
  'PRIMARY',
  'KEY',
  'FOREIGN',
  'REFERENCES',
  'UNIQUE',
  'DEFAULT',
  'NOT NULL',
  'ORDER',
  'BY',
  'GROUP',
  'HAVING',
  'LIMIT',
  'OFFSET',
  'DISTINCT',
  'ALL',
  'UNION',
  'INTERSECT',
  'EXCEPT',
  'CASE',
  'WHEN',
  'THEN',
  'ELSE',
  'END',
  'IF',
  'EXISTS',
  'WITH',
  'RECURSIVE',
  'RETURNING',
  'LIKE',
  'ILIKE',
  'BETWEEN',
  'OVER',
  'PARTITION',
  'ROWS',
  'RANGE',
  'ASC',
  'DESC',
  'NULLS',
  'FIRST',
  'LAST',
  'TRUE',
  'FALSE',
  'BEGIN',
  'COMMIT',
  'ROLLBACK',
  'TRANSACTION',
};

const _functions = {
  'COUNT',
  'SUM',
  'AVG',
  'MIN',
  'MAX',
  'COALESCE',
  'NULLIF',
  'CAST',
  'CONVERT',
  'UPPER',
  'LOWER',
  'LENGTH',
  'TRIM',
  'SUBSTRING',
  'REPLACE',
  'CONCAT',
  'NOW',
  'CURRENT_TIMESTAMP',
  'DATE',
  'EXTRACT',
  'TO_CHAR',
  'TO_DATE',
  'ARRAY_AGG',
  'JSON_AGG',
  'ROW_NUMBER',
  'RANK',
  'DENSE_RANK',
  'LAG',
  'LEAD',
  'FIRST_VALUE',
  'LAST_VALUE',
  'STRING_AGG',
};

bool _isDigit(String ch) {
  final code = ch.codeUnitAt(0);
  return code >= 0x30 && code <= 0x39;
}

bool _isDigitOrDot(String ch) => ch == '.' || _isDigit(ch);

bool _isAlpha(String ch) {
  final code = ch.codeUnitAt(0);
  return (code >= 0x41 && code <= 0x5A) ||
      (code >= 0x61 && code <= 0x7A) ||
      ch == '_';
}

bool _isWordChar(String ch) => _isAlpha(ch) || _isDigit(ch);

/// Tokenizes a SQL string into colored spans.
List<TextSpan> tokenizeSql(String sql, {required bool isDark}) {
  final keywordColor = isDark
      ? const Color(0xFF569CD6)
      : const Color(0xFF0000FF);
  final functionColor = isDark
      ? const Color(0xFFDCDCAA)
      : const Color(0xFF795E26);
  final stringColor = isDark
      ? const Color(0xFFCE9178)
      : const Color(0xFFA31515);
  final numberColor = isDark
      ? const Color(0xFFB5CEA8)
      : const Color(0xFF098658);
  final commentColor = isDark
      ? const Color(0xFF6A9955)
      : const Color(0xFF008000);
  final defaultColor = isDark
      ? const Color(0xFFD4D4D4)
      : const Color(0xFF000000);

  final spans = <TextSpan>[];
  int i = 0;

  while (i < sql.length) {
    // Single-line comment
    if (i + 1 < sql.length && sql[i] == '-' && sql[i + 1] == '-') {
      final end = sql.indexOf('\n', i);
      final comment = end == -1 ? sql.substring(i) : sql.substring(i, end);
      spans.add(
        TextSpan(
          text: comment,
          style: TextStyle(color: commentColor),
        ),
      );
      i = end == -1 ? sql.length : end;
      continue;
    }

    // Block comment
    if (i + 1 < sql.length && sql[i] == '/' && sql[i + 1] == '*') {
      final end = sql.indexOf('*/', i + 2);
      final comment = end == -1 ? sql.substring(i) : sql.substring(i, end + 2);
      spans.add(
        TextSpan(
          text: comment,
          style: TextStyle(color: commentColor),
        ),
      );
      i = end == -1 ? sql.length : end + 2;
      continue;
    }

    // String literal
    if (sql[i] == "'" || sql[i] == '"') {
      final quote = sql[i];
      int j = i + 1;
      while (j < sql.length) {
        if (sql[j] == quote) {
          if (j + 1 < sql.length && sql[j + 1] == quote) {
            j += 2;
          } else {
            j++;
            break;
          }
        } else {
          j++;
        }
      } // end string literal
      spans.add(
        TextSpan(
          text: sql.substring(i, j),
          style: TextStyle(color: stringColor),
        ),
      );
      i = j;
      continue;
    }

    // Number
    if (_isDigit(sql[i])) {
      int j = i;
      while (j < sql.length && _isDigitOrDot(sql[j])) {
        j++;
      }
      spans.add(
        TextSpan(
          text: sql.substring(i, j),
          style: TextStyle(color: numberColor),
        ),
      );
      i = j;
      continue;
    }

    // Identifier or keyword
    if (_isAlpha(sql[i])) {
      int j = i;
      while (j < sql.length && _isWordChar(sql[j])) {
        j++;
      }
      final word = sql.substring(i, j);
      final upper = word.toUpperCase();

      Color color = defaultColor;
      if (_keywords.contains(upper)) {
        color = keywordColor;
      } else if (_functions.contains(upper)) {
        color = functionColor;
      }
      spans.add(
        TextSpan(
          text: word,
          style: TextStyle(
            color: color,
            fontWeight: _keywords.contains(upper)
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
      );
      i = j;
      continue;
    }

    spans.add(
      TextSpan(
        text: sql[i],
        style: TextStyle(color: defaultColor),
      ),
    );
    i++;
  }

  return spans;
}

/// A widget that renders SQL text with syntax highlighting.
class SqlHighlightText extends StatelessWidget {
  final String sql;
  final double fontSize;

  const SqlHighlightText({super.key, required this.sql, this.fontSize = 13});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SelectableText.rich(
      TextSpan(
        children: tokenizeSql(sql, isDark: isDark),
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: fontSize,
          height: 1.4,
        ),
      ),
    );
  }
}
