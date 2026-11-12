import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'ajuda_vd.dart';
import 'biblioteca_historias.dart';
import 'inicio_vd.dart';
import 'progresso_detetive.dart';
import 'provas_vd.dart';
import 'quiz_detetive.dart';

// Partes da aba Proteção, na ordem da barra de navegação.
enum ParteProtecao {
  inicio('Início', Icons.home_outlined, Icons.home_rounded),
  historias('Histórias', Icons.menu_book_outlined, Icons.menu_book_rounded),
  detetive('Detetive', Icons.search_outlined, Icons.manage_search_rounded),
  provas('Provas', Icons.photo_camera_outlined, Icons.photo_camera_rounded),
  ajuda('Ajuda', Icons.support_agent_outlined, Icons.support_agent_rounded);

  final String rotulo;
  final IconData icone;
  final IconData iconeAtivo;
  const ParteProtecao(this.rotulo, this.icone, this.iconeAtivo);
}

// Aba "Proteção": conteúdo de Violência Digital do outro grupo, separado em
// partes com uma barra de navegação no topo.
class ViolenciaDigitalPage extends StatefulWidget {
  const ViolenciaDigitalPage({super.key});

  // Outra tela pode pedir para abrir uma parte (ex.: o "Ir" das missões).
  static final parteSolicitada = ValueNotifier<ParteProtecao?>(null);

  @override
  State<ViolenciaDigitalPage> createState() => _ViolenciaDigitalPageState();
}

class _ViolenciaDigitalPageState extends State<ViolenciaDigitalPage>
    with SingleTickerProviderStateMixin {
  late final TabController _abas = TabController(
    length: ParteProtecao.values.length,
    vsync: this,
  )..addListener(() => setState(() {}));

  @override
  void initState() {
    super.initState();
    ViolenciaDigitalPage.parteSolicitada.addListener(_abrirSolicitada);
    _abrirSolicitada();
  }

  void _abrirSolicitada() {
    final parte = ViolenciaDigitalPage.parteSolicitada.value;
    if (parte == null) return;
    _abas.animateTo(parte.index);
    ViolenciaDigitalPage.parteSolicitada.value = null;
  }

  @override
  void dispose() {
    ViolenciaDigitalPage.parteSolicitada.removeListener(_abrirSolicitada);
    _abas.dispose();
    super.dispose();
  }

  void _irPara(ParteProtecao parte) => _abas.animateTo(parte.index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proteção'),
        actions: [
          ListenableBuilder(
            listenable: ProgressoDetetive.instancia,
            builder: (context, _) => Tooltip(
              message: 'Estrelas do Detetive Virtual',
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Pallet.branco),
                    const SizedBox(width: 4),
                    Text(
                      '${ProgressoDetetive.instancia.totalEstrelas}/33',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: _BarraDePartes(controle: _abas),
        ),
      ),
      body: TabBarView(
        controller: _abas,
        children: [
          InicioVD(irPara: _irPara),
          const BibliotecaHistorias(embutida: true),
          const QuizDetetive(embutida: true),
          const ProvasVD(),
          const AjudaVD(),
        ],
      ),
    );
  }
}

// Barra branca com as partes (ícone em cima, nome embaixo). As cinco cabem
// lado a lado no celular; em telas largas a barra fica centralizada.
class _BarraDePartes extends StatelessWidget {
  final TabController controle;
  const _BarraDePartes({required this.controle});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Pallet.branco,
      child: SizedBox(
        height: 64,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: TabBar(
              controller: controle,
              dividerColor: Colors.transparent,
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              indicator: BoxDecoration(
                color: Pallet.lavanda,
                borderRadius: BorderRadius.circular(16),
              ),
              labelColor: Pallet.rosaMagenta,
              unselectedLabelColor: Pallet.roxoAmeixa,
              labelPadding: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              labelStyle: const TextStyle(
                fontFamily: Pallet.fonte,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: Pallet.fonte,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              tabs: [
                for (final parte in ParteProtecao.values)
                  Tab(
                    height: 64,
                    iconMargin: const EdgeInsets.only(bottom: 2),
                    icon: Icon(
                      controle.index == parte.index ? parte.iconeAtivo : parte.icone,
                      size: 22,
                    ),
                    child: Text(parte.rotulo, maxLines: 1, overflow: TextOverflow.fade),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
