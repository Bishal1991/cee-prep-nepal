import 'package:cee_prep/core/widgets/latex_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LatexText.normalizeMathExpr collapses double-escaped backslashes', () {
    expect(
      LatexText.normalizeMathExpr(r'\\frac{\\sqrt{3}u^2}{2g}'),
      r'\frac{\sqrt{3}u^2}{2g}',
    );
    expect(
      LatexText.normalizeMathExpr(r'75\\%'),
      r'75\%',
    );
  });

  test('LatexText.latexToPlainUnicode converts TeX macros to readable Unicode', () {
    expect(
      LatexText.latexToPlainUnicode(r'3^\circ > 2^\circ \implies \text{stable}'),
      '3° > 2° ⇒ stable',
    );
  });

  testWidgets('LatexText renders italic scientific names without raw asterisks', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LatexText('Infected by *Plasmodium vivax* vector'),
        ),
      ),
    );

    final richText = tester.widget<RichText>(find.byType(RichText));
    final plain = richText.text.toPlainText();
    expect(plain, 'Infected by Plasmodium vivax vector');
    expect(plain.contains('*'), isFalse);
  });
}
