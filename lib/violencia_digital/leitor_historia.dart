import 'package:flutter/material.dart';

import '../app/pallet.dart';
import '../widgets/comum.dart';
import 'dados.dart';
import 'historias_lidas.dart';

// Mostra uma história em quadrinhos, com orientações e referências.
// As setas de baixo passam para a história anterior ou a próxima.
class LeitorHistoria extends StatefulWidget {
  final int indice;
  const LeitorHistoria({super.key, required this.indice});

  @override
  State<LeitorHistoria> createState() => _LeitorHistoriaState();
}

class _LeitorHistoriaState extends State<LeitorHistoria> {
  late int atual = widget.indice;
  final rolagem = ScrollController();

  @override
  void initState() {
    super.initState();
    // Depois do primeiro quadro, para não avisar outras telas no meio da montagem.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => HistoriasLidas.instancia.registrar(atual),
    );
  }

  void irPara(int indice) {
    setState(() => atual = (indice + historias.length) % historias.length);
    HistoriasLidas.instancia.registrar(atual);
    rolagem.jumpTo(0);
  }

  @override
  void dispose() {
    rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = historias[atual];
    final referencias = h.referencias.map((r) {
      final inicio = r[1], fim = r[2];
      final paginas = inicio == fim ? '$inicio' : '$inicio–$fim';
      return '${nomesDasFontes[r[0]] ?? r[0]} · p. $paginas';
    }).join('; ');

    return Scaffold(
      appBar: AppBar(title: Text('História ${atual + 1} de ${historias.length}')),
      body: ListView(
        controller: rolagem,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Pilula(texto: h.grupo.toUpperCase()),
          ),
          const SizedBox(height: 12),
          Text(
            h.tipo,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Pallet.rosaMagenta,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            h.titulo,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Pallet.roxoAmeixa,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),

          // Quadrinho: tocar abre em tela cheia com zoom
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _QuadrinhoTelaCheia(historia: h),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                h.imagem,
                fit: BoxFit.fitWidth,
                semanticLabel: 'História em seis quadros: ${h.titulo}',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.zoom_in_rounded, size: 18, color: Pallet.roxoLogo),
              SizedBox(width: 4),
              Text(
                'Toque no quadrinho para ampliar',
                style: TextStyle(color: Pallet.roxoLogo, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Falas em texto, para quem prefere ler sem a imagem
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              iconColor: Pallet.rosaMagenta,
              collapsedIconColor: Pallet.roxoAmeixa,
              title: const Text(
                'Ler as falas em texto',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Pallet.roxoAmeixa,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                for (final fala in h.falas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${fala.personagem}: ',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Pallet.rosaMagenta,
                            ),
                          ),
                          TextSpan(text: fala.texto),
                        ],
                      ),
                      style: const TextStyle(fontSize: 15, height: 1.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Orientações
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Orientações e proteção',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Pallet.roxoAmeixa,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(h.orientacao, style: const TextStyle(fontSize: 15, height: 1.4)),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Pallet.verdeAguaClaro,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      h.licao,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Pallet.roxoAmeixa,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Guarde evidências quando for seguro, não compartilhe conteúdo '
                    'abusivo e procure uma pessoa de confiança. O Ligue 180 orienta '
                    'e recebe denúncias de violência contra a mulher; em emergência, '
                    'ligue 190.',
                    style: TextStyle(fontSize: 14, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Referências: $referencias.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Pallet.roxoLogo,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => irPara(atual - 1),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Anterior'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => irPara(atual + 1),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Próxima'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuadrinhoTelaCheia extends StatelessWidget {
  final Historia historia;
  const _QuadrinhoTelaCheia({required this.historia});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pallet.preto,
      appBar: AppBar(
        backgroundColor: Pallet.preto,
        title: Text(historia.titulo),
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 5,
        child: Center(child: Image.asset(historia.imagem)),
      ),
    );
  }
}
