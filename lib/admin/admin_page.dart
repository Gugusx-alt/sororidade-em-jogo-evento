import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'admin_licoes.dart';
import 'admin_usuarias.dart';

// Área administrativa: gerenciar usuárias e lições.
// Só aparece para contas com admin = true (o servidor também confere).
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Área administrativa'),
          bottom: const TabBar(
            labelColor: Pallet.branco,
            unselectedLabelColor: Pallet.lavanda,
            indicatorColor: Pallet.branco,
            labelStyle: TextStyle(fontFamily: Pallet.fonte, fontWeight: FontWeight.w700),
            tabs: [
              Tab(icon: Icon(Icons.group_rounded), text: 'Usuárias'),
              Tab(icon: Icon(Icons.menu_book_rounded), text: 'Lições'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [AdminUsuarias(), AdminLicoes()],
        ),
      ),
    );
  }
}

// Mostra uma mensagem rápida no rodapé.
void avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(backgroundColor: Pallet.roxoAmeixa, content: Text(mensagem)));
}

// Pergunta "tem certeza?" antes de uma ação que não dá para desfazer.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  String botao = 'Excluir',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: Pallet.rosaMagenta),
          child: Text(botao),
        ),
      ],
    ),
  );
  return ok == true;
}
