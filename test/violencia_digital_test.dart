import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/violencia_digital/biblioteca_historias.dart';
import 'package:flutter_application_1/violencia_digital/dados.dart';
import 'package:flutter_application_1/violencia_digital/leitor_historia.dart';
import 'package:flutter_application_1/violencia_digital/progresso_detetive.dart';
import 'package:flutter_application_1/violencia_digital/quiz_detetive.dart';
import 'package:flutter_application_1/violencia_digital/violencia_digital_page.dart';

Widget _app(Widget tela) => MaterialApp(theme: tema(), home: tela);

// A rolagem da página da biblioteca (o campo de busca tem outra, interna).
Finder _rolagemDaBiblioteca() => find
    .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
    .first;

void main() {
  test('dados: 33 histórias, 33 perguntas e 6 níveis sem repetição', () {
    expect(historias.length, 33);
    expect(perguntasDetetive.length, 33);
    final ids = niveisDetetive.expand((n) => n.perguntas).toList()..sort();
    expect(ids, List.generate(33, (i) => i));
    for (final p in perguntasDetetive) {
      expect(p.correta, inInclusiveRange(0, p.alternativas.length - 1));
      expect(p.historia, inInclusiveRange(0, 32));
    }
  });

  testWidgets('aba Proteção abre e navega pelas partes', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const ViolenciaDigitalPage()));
    expect(find.text('Vamos entender a violência digital?'), findsOneWidget);

    await tester.tap(find.text('Detetive'));
    await tester.pumpAndSettle();
    expect(find.text('Qual caso vamos investigar?'), findsOneWidget);

    await tester.tap(find.text('Histórias'));
    await tester.pumpAndSettle();
    expect(find.text('33 de 33 histórias'), findsOneWidget);

    await tester.tap(find.text('Provas'));
    await tester.pumpAndSettle();
    expect(find.text('Como guardar provas digitais?'), findsOneWidget);

    await tester.tap(find.text('Ajuda'));
    await tester.pumpAndSettle();
    expect(find.text('Central de Atendimento à Mulher'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('biblioteca: assunto no celular, busca vazia e limpar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const BibliotecaHistorias()));
    await tester.tap(find.text('Todos os assuntos'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha um assunto'), findsOneWidget);
    await tester.tap(find.text('Apoio e proteção'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 33 histórias'), findsOneWidget);

    await tester.tap(find.text('Limpar filtros'));
    await tester.pump();
    expect(find.text('33 de 33 histórias'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'xyzxyz');
    await tester.pump();
    expect(find.text('Nenhuma história encontrada'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Limpar filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Limpar filtros'));
    await tester.pump();
    expect(find.text('33 de 33 histórias'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('biblioteca: assuntos em chips na tela larga', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const BibliotecaHistorias()));
    await tester.tap(find.text('Humilhação e discriminação · 7'));
    await tester.pump();
    expect(find.text('7 de 33 histórias'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('biblioteca filtra pela busca e abre o leitor', (tester) async {
    await tester.pumpWidget(_app(const BibliotecaHistorias()));
    await tester.scrollUntilVisible(find.text('33 de 33 histórias'), 100,
        scrollable: _rolagemDaBiblioteca());
    expect(find.text('33 de 33 histórias'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'chantagem');
    await tester.pump();
    expect(find.text('33 de 33 histórias'), findsNothing);

    await tester.pumpWidget(_app(const LeitorHistoria(indice: 32)));
    expect(find.text('História 33 de 33'), findsOneWidget);
    await tester.tap(find.text('Próxima'));
    await tester.pump();
    expect(find.text('História 1 de 33'), findsOneWidget);
  });

  testWidgets('quiz: responder um nível inteiro mostra o resultado', (tester) async {
    // Tela bem alta para tudo caber sem rolar
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final progresso = ProgressoDetetive.instancia;
    await tester.pumpWidget(_app(const QuizDetetive()));
    await tester.tap(find.text('Reconhecer e respeitar'));
    await tester.pumpAndSettle();

    final nivel = niveisDetetive[0];
    for (var i = 0; i < nivel.perguntas.length; i++) {
      final p = perguntasDetetive[nivel.perguntas[i]];
      await tester.tap(find.text(p.alternativas[p.correta]));
      await tester.pump();
      final botao = find.text(i == nivel.perguntas.length - 1
          ? 'Concluir este nível'
          : 'Próxima missão');
      await tester.tap(botao);
      await tester.pump();
    }
    expect(find.text('Nível 1 concluído!'), findsOneWidget);
    expect(progresso.estrelasDo(0), nivel.perguntas.length);
  });
}
