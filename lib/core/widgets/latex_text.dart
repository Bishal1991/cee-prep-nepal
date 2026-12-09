import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Renders plain Unicode text, inline `*italic*` / `**bold**` scientific names,
/// and inline `$LaTeX$` math expressions cleanly on Flutter Web.
/// Also normalizes double-escaped SQL/JSON LaTeX (`\\frac`, `\\sqrt`, `\\text`, etc.).
class LatexText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const LatexText(this.text, {super.key, this.style});

  /// Normalizes accidental double-backslashes inside LaTeX math expressions
  /// (e.g. `\\frac` -> `\frac`, `\\%` -> `\%`, `\\,` -> `\,`, `\AA` -> `\text{Å}`).
  static String normalizeMathExpr(String expr) {
    var s = expr.trim();
    // Collapse multiple backslashes before LaTeX commands or escaped symbols (\%, \,)
    s = s.replaceAllMapped(
      RegExp(r'\\{2,}([A-Za-z%,;!: ])'),
      (m) => '\\${m.group(1)}',
    );
    // flutter_math_fork does not support \AA directly inside \text or math mode
    s = s.replaceAll(r'\text{ \AA}', r'\text{ Å}');
    s = s.replaceAll(r'\AA', r'\text{Å}');
    return s;
  }

  /// Human-readable Unicode fallback if a TeX expression contains an unsupported macro.
  static String latexToPlainUnicode(String rawExpr) {
    var s = normalizeMathExpr(rawExpr);
    s = s.replaceAllMapped(RegExp(r'\\text\{([^}]*)\}'), (m) => m.group(1) ?? '');
    s = s.replaceAllMapped(
      RegExp(r'\\frac\{([^{}]+)\}\{([^{}]+)\}'),
      (m) => '(${m.group(1)})/(${m.group(2)})',
    );
    s = s.replaceAllMapped(RegExp(r'\\sqrt\{([^{}]+)\}'), (m) => '√(${m.group(1)})');
    const replacements = <String, String>{
      r'^\circ': '°',
      r'\circ': '°',
      r'\implies': '⇒',
      r'\Rightarrow': '⇒',
      r'\to': '→',
      r'\rightarrow': '→',
      r'\leftrightarrow': '↔',
      r'\rightleftharpoons': '⇌',
      r'\approx': '≈',
      r'\neq': '≠',
      r'\leq': '≤',
      r'\geq': '≥',
      r'\times': '×',
      r'\cdot': '·',
      r'\pm': '±',
      r'\propto': '∝',
      r'\infty': '∞',
      r'\alpha': 'α',
      r'\beta': 'β',
      r'\gamma': 'γ',
      r'\delta': 'δ',
      r'\Delta': 'Δ',
      r'\theta': 'θ',
      r'\lambda': 'λ',
      r'\mu': 'μ',
      r'\nu': 'ν',
      r'\pi': 'π',
      r'\sigma': 'σ',
      r'\phi': 'φ',
      r'\omega': 'ω',
      r'\Omega': 'Ω',
      r'\%': '%',
      r'\,': ' ',
    };
    for (final e in replacements.entries) {
      s = s.replaceAll(e.key, e.value);
    }
    return s;
  }

  /// Appends plain text while parsing `**bold**` and `*italic*` (e.g. *Plasmodium vivax*).
  static void _appendMarkdownSpans(
    String segment,
    TextStyle baseStyle,
    List<InlineSpan> out,
  ) {
    final mdRegex = RegExp(r'\*\*([^*]+)\*\*|\*([^*\n]+)\*');
    var idx = 0;
    for (final m in mdRegex.allMatches(segment)) {
      if (m.start > idx) {
        out.add(TextSpan(text: segment.substring(idx, m.start), style: baseStyle));
      }
      if (m.group(1) != null) {
        out.add(
          TextSpan(
            text: m.group(1),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(2) != null) {
        out.add(
          TextSpan(
            text: m.group(2),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      idx = m.end;
    }
    if (idx < segment.length) {
      out.add(TextSpan(text: segment.substring(idx), style: baseStyle));
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.bodyMedium!;
    final regex = RegExp(r'\$([^\$]+)\$');
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > cursor) {
        _appendMarkdownSpans(text.substring(cursor, match.start), baseStyle, spans);
      }
      final rawExpr = match.group(1) ?? '';
      final expr = normalizeMathExpr(rawExpr);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Math.tex(
            expr,
            textStyle: baseStyle,
            onErrorFallback: (_) => Text(
              latexToPlainUnicode(rawExpr),
              style: baseStyle,
            ),
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      _appendMarkdownSpans(text.substring(cursor), baseStyle, spans);
    }

    return Text.rich(TextSpan(children: spans, style: baseStyle));
  }
}
