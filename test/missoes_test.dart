import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/app/app.dart';
import 'package:flutter_application_1/app/missoes.dart';
import 'package:flutter_application_1/app/perfil_aluna.dart';
import 'package:flutter_application_1/app/progresso.dart';
import 'package:flutter_application_1/screens/missoes_tela.dart';
import 'package:flutter_application_1/violencia_digital/historias_lidas.dart';
import 'package:flutter_application_1/violencia_digital/progresso_detetive.dart';

void main() {
  setUp(() {
    Progresso.instancia.limpar();
    ProgressoDetetive.instancia.limpar();
    HistoriasLidas.instancia.limpar();
    Missoes.instancia.limpar();
    PerfilAluna.instancia.limpar();
  });

  test('missão diária só pode ser resgatada quando feita, e uma vez', () async {
    final missoes = Missoes.instancia;
    final licao = missoes.diarias.firstWhere((m) => m.id == 'dia_licao');

    expect(missoes.podeResgatar(licao), isFalse);
    expect(await missoes.resgatar(licao), isNull);
    expect(missoes.xp, 0);

    final gemasAntes = PerfilAluna.instancia.gemas;
    Progresso.instancia.concluir(1, 2);
    expect(missoes.podeResgatar(licao), isTrue);

    await missoes.resgatar(licao);
    expect(missoes.resgatada(licao), isTrue);
    expect(missoes.xp, licao.xp);
    expect(PerfilAluna.instancia.gemas - gemasAntes,
        Progresso.gemasPor(2, primeiraVez: true) + licao.gemas);

    await missoes.resgatar(licao);
    expect(missoes.xp, licao.xp, reason: 'não pode resgatar duas vezes');
  });

  test('nível sobe a cada 100 XP', () async {
    final missoes = Missoes.instancia;
    Progresso.instancia.concluir(1, 3);
    HistoriasLidas.instancia.registrar(0);
    for (var i = 0; i < 3; i++) {
      ProgressoDetetive.instancia.responder(0, 0);
    }
    var subiu = <int?>[];
    for (final m in missoes.todas.where(missoes.podeResgatar).toList()) {
      subiu.add(await missoes.resgatar(m));
    }
    // dia_licao 20 + dia_gabarito 30 + dia_detetive 20 + dia_historia 15
    // + primeiros passos 50 = 135 XP
    expect(missoes.xp, 135);
    expect(missoes.nivel, 2);
    expect(subiu.whereType<int>(), [2]);
  });

  testWidgets('aba Missões mostra as missões e resgata', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    Progresso.instancia.concluir(1, 3);
    await tester.pumpWidget(MaterialApp(
      theme: tema(),
      home: MissoesTela(irPara: (_) {}),
    ));
    expect(find.text('Missões de hoje'), findsOneWidget);
    expect(find.text('Hora de aprender'), findsOneWidget);

    expect(tester.takeException(), isNull, reason: 'antes de resgatar');
    await tester.tap(find.text('Resgatar').first);
    await tester.pumpAndSettle();
    expect(find.text('+10 gemas e +20 XP!'), findsOneWidget);
    expect(find.text('Resgatada'), findsOneWidget);
    expect(find.text('Faltam 80 XP para o nível 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
