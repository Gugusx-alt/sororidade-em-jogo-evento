import 'dart:math';

import 'package:flutter/material.dart';

import '../app/buttons.dart';
import '../app/pallet.dart';
import '../app/perfil_aluna.dart';
import '../app/progresso.dart';
import '../data/quizzes.dart';
import '../widgets/avatar.dart';
import '../widgets/comum.dart';
import 'loja.dart';
import 'missoes_tela.dart';
import 'perfil.dart';
import '../app/missoes.dart';
import '../violencia_digital/violencia_digital_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final progresso = Progresso.instancia;

  // Aba selecionada na barra de baixo:
  // 0 = Trilha, 1 = Missões, 2 = Proteção, 3 = Perfil
  int aba = 0;

  // Botão "Ir" de uma missão: abre a aba (ou tela) onde ela é feita.
  void _irPara(DestinoMissao destino) {
    switch (destino) {
      case DestinoMissao.trilha:
        setState(() => aba = 0);
      case DestinoMissao.detetive:
        ViolenciaDigitalPage.parteSolicitada.value = ParteProtecao.detetive;
        setState(() => aba = 2);
      case DestinoMissao.historias:
        ViolenciaDigitalPage.parteSolicitada.value = ParteProtecao.historias;
        setState(() => aba = 2);
      case DestinoMissao.loja:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const Loja()),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mantém a posição da rolagem ao trocar de aba
      body: IndexedStack(
        index: aba,
        children: [
          _trilha(),
          MissoesTela(irPara: _irPara),
          const ViolenciaDigitalPage(),
          const Perfil(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: aba,
        onDestinationSelected: (i) => setState(() => aba = i),
        backgroundColor: Pallet.branco,
        indicatorColor: Pallet.lavanda,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.route_outlined, color: Pallet.roxoLogo),
            selectedIcon: Icon(Icons.route_rounded, color: Pallet.rosaMagenta),
            label: 'Trilha',
          ),
          NavigationDestination(
            icon: _comSelo(
              const Icon(Icons.flag_outlined, color: Pallet.roxoLogo),
            ),
            selectedIcon: _comSelo(
              const Icon(Icons.flag_rounded, color: Pallet.rosaMagenta),
            ),
            label: 'Missões',
          ),
          const NavigationDestination(
            icon: Icon(Icons.shield_outlined, color: Pallet.roxoLogo),
            selectedIcon: Icon(Icons.shield_rounded, color: Pallet.rosaMagenta),
            label: 'Proteção',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_circle_outlined, color: Pallet.roxoLogo),
            selectedIcon: Icon(
              Icons.account_circle_rounded,
              color: Pallet.rosaMagenta,
            ),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  // Número de recompensas prontas para resgatar, em cima do ícone de Missões.
  Widget _comSelo(Widget icone) {
    final missoes = Missoes.instancia;
    return ListenableBuilder(
      listenable: missoes.atividade,
      builder: (context, _) {
        final prontas = missoes.paraResgatar;
        return Badge(
          isLabelVisible: prontas > 0,
          backgroundColor: Pallet.rosaMagenta,
          label: Text('$prontas'),
          child: icone,
        );
      },
    );
  }

  Widget _trilha() {
    // Redesenha a trilha sempre que o progresso muda
    return ListenableBuilder(
      listenable: Listenable.merge([progresso, PerfilAluna.instancia]),
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Sororidade em Jogo'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Pallet.branco),
                    const SizedBox(width: 4),
                    Text(
                      '${progresso.totalEstrelas}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 14),
                    SaldoDeGemas(gemas: PerfilAluna.instancia.gemas),
                  ],
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              _boasVindas(),
              const SizedBox(height: 32),
              for (var i = 0; i < quizzes.length; i++) _itemDaTrilha(i),
            ],
          ),
        );
      },
    );
  }

  // Faixa "Bem-vinda" no topo com o progresso da trilha
  Widget _boasVindas() {
    final total = quizzes.length;
    final feitas = progresso.totalConcluidas;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      decoration: const BoxDecoration(
        color: Pallet.roxoAmeixa,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          // Logo
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Pallet.roxoLogo,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.diversity_1_rounded,
              color: Pallet.branco,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bem-vinda à trilha!',
                  style: TextStyle(
                    color: Pallet.branco,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Aprenda sobre sororidade, empatia e respeito.',
                  style: TextStyle(color: Pallet.lavanda, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : feitas / total,
                    minHeight: 10,
                    backgroundColor: Pallet.roxoLogo,
                  ),
                ),
                const SizedBox(height: 10),
                Pilula(texto: '$feitas DE $total LIÇÕES'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Cada lição fica deslocada para um lado, formando um caminho em zigue-zague
  Widget _itemDaTrilha(int indice) {
    final deslocamento = sin(indice * pi / 2) * 70;

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Transform.translate(
        offset: Offset(deslocamento, 0),
        child: Center(child: Buttons(licao: quizzes[indice])),
      ),
    );
  }
}
