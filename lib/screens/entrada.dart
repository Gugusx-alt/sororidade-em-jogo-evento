import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/licoes.dart';
import '../app/pallet.dart';
import '../app/perfil_aluna.dart';
import '../app/progresso.dart';
import '../app/missoes.dart';
import '../violencia_digital/historias_lidas.dart';
import '../violencia_digital/progresso_detetive.dart';
import 'home_page.dart';
import 'login.dart';

// "Porteiro" do app: sem aluna logada mostra o Login;
// com aluna logada carrega o progresso dela e abre a trilha.
class Entrada extends StatelessWidget {
  const Entrada({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Autenticacao.instancia;

    // Nos testes não há servidor: abre direto, sem login.
    if (!auth.disponivel) return const HomePage();

    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final usuario = auth.usuario;
        if (usuario == null) return const Login();
        // A key faz a trilha recomeçar do zero quando outra aluna entra.
        return _Logada(key: ValueKey(usuario.id));
      },
    );
  }
}

class _Logada extends StatefulWidget {
  const _Logada({super.key});

  @override
  State<_Logada> createState() => _LogadaState();
}

class _LogadaState extends State<_Logada> {
  late final Future<void> _carregando = Future.wait([
    Licoes.instancia.carregar(),
    Progresso.instancia.carregar(),
    PerfilAluna.instancia.carregar(),
    ProgressoDetetive.instancia.carregar(),
    HistoriasLidas.instancia.carregar(),
    Missoes.instancia.carregar(),
  ]);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _carregando,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Pallet.rosaMagenta),
            ),
          );
        }
        return const HomePage();
      },
    );
  }
}
