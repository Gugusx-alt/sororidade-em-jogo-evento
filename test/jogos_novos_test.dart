import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/data/quizzes.dart';
import 'package:flutter_application_1/jogos/chuva_de_palavras.dart';
import 'package:flutter_application_1/jogos/rede_de_apoio.dart';

void main() {
  test('a trilha do app tem 10 lições com 3 perguntas válidas cada', () {
    expect(quizzes.length, 10);
    for (final q in quizzes) {
      final perguntas = q['perguntas'] as List;
      expect(perguntas.length, 3);
      for (final p in perguntas) {
        final alternativas = p['alternativas'] as List;
        expect(p['respostaCorreta'], inInclusiveRange(0, alternativas.length - 1));
      }
    }
  });

  for (final tamanho in const [Size(390, 760), Size(1200, 800)]) {
    testWidgets('chuva de palavras roda até o fim em $tamanho', (tester) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: ChuvaDePalavras()));
      await tester.tap(find.text('Começar'));
      await tester.pump();

      // Deixa as bolhas caírem por um tempo e toca em algumas.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        final bolhas = find.byType(GestureDetector);
        if (i % 6 == 0 && bolhas.evaluate().isNotEmpty) {
          await tester.tap(bolhas.first, warnIfMissed: false);
        }
      }
      // Passa o tempo restante: o jogo termina e mostra o resultado.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Responder as perguntas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rede de apoio vira cartas sem erro em $tamanho', (tester) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: RedeDeApoio()));
      final cartas = find.byIcon(Icons.favorite_rounded);
      expect(cartas, findsNWidgets(12));

      await tester.tap(cartas.at(0));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byIcon(Icons.favorite_rounded).first);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  }
}
