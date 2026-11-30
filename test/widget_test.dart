import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/app/app.dart';

void main() {
  testWidgets('Trilha abre com a primeira lição liberada', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Empodera Digital'), findsOneWidget);
    expect(find.text('Bem-vinda à trilha!'), findsOneWidget);
    expect(find.text('COMEÇAR'), findsOneWidget);
    // O certificado fica no fim da trilha, bloqueado até concluir tudo.
    await tester.scrollUntilVisible(find.text('Certificado'), 300);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Certificado'));
    await tester.pumpAndSettle();
    expect(find.text('Certificado bloqueado'), findsOneWidget);
  });
}
