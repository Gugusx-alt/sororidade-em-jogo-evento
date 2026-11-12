import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../app/pallet.dart';
import '../widgets/comum.dart';
import 'comum_vd.dart';
import 'dados.dart';
import 'leitor_historia.dart';
import 'progresso_detetive.dart';

// Tela de escolha dos 6 níveis do quiz Detetive Virtual.
class QuizDetetive extends StatelessWidget {
  // true quando aparece dentro da aba Proteção (sem barra de título própria)
  final bool embutida;
  const QuizDetetive({super.key, this.embutida = false});

  @override
  Widget build(BuildContext context) {
    final progresso = ProgressoDetetive.instancia;

    return ListenableBuilder(
      listenable: progresso,
      builder: (context, _) {
        final lista = ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Chamada('Violência digital'),
                      SizedBox(height: 6),
                      TituloSecao('Qual caso vamos investigar?'),
                      SizedBox(height: 8),
                      Text(
                        'Faça um nível de cada vez, na ordem que preferir. '
                        'Cada acerto vale uma estrela.',
                        style: TextStyle(fontSize: 15, height: 1.4),
                      ),
                    ],
                  ),
                ),
                Image.asset(PersonagensVD.radiaDetetive, height: 130),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progresso.totalRespondidas / perguntasDetetive.length,
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 20),
            for (var i = 0; i < niveisDetetive.length; i++)
              _cartaoNivel(context, i),
            const SizedBox(height: 8),
            const Text(
              'Missões baseadas nas 33 histórias fictícias da biblioteca. Referência: '
              'Guia de Orientação sobre Violência Digital contra Mulheres (2026), '
              'Ministério das Mulheres e Secom/PR. Este quiz é educativo e não avalia '
              'o risco de uma situação pessoal.',
              style: TextStyle(
                fontSize: 12,
                color: Pallet.roxoLogo,
                height: 1.4,
              ),
            ),
          ],
        );

        if (embutida) return LarguraLeitura(child: lista);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detetive Virtual'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Pallet.branco),
                    const SizedBox(width: 4),
                    Text(
                      '${progresso.totalEstrelas}/33',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: LarguraLeitura(child: lista),
        );
      },
    );
  }

  Widget _cartaoNivel(BuildContext context, int nivel) {
    final progresso = ProgressoDetetive.instancia;
    final n = niveisDetetive[nivel];
    final total = n.perguntas.length;
    final feitas = progresso.respondidas(nivel);
    final concluido = progresso.concluido(nivel);

    final String situacao;
    if (concluido) {
      situacao =
          'Concluído · ${progresso.estrelasDo(nivel)} de $total estrelas';
    } else if (feitas > 0) {
      situacao = 'Continuar · $feitas de $total respondidas';
    } else {
      situacao = '$total missões · investigar este caso';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Pallet.branco,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NivelDetetiveTela(nivel: nivel)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: concluido ? Pallet.verdeAgua : Pallet.rosaMagenta,
                    shape: BoxShape.circle,
                  ),
                  child: concluido
                      ? const Icon(
                          Icons.check_rounded,
                          color: Pallet.branco,
                          size: 30,
                        )
                      : Text(
                          '${nivel + 1}',
                          style: const TextStyle(
                            color: Pallet.branco,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.nome,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Pallet.roxoAmeixa,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        n.descricao,
                        style: const TextStyle(fontSize: 14, height: 1.3),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        situacao,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: concluido
                              ? Pallet.verdeAgua
                              : Pallet.rosaMagenta,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Pallet.roxoLogo),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Perguntas de um nível e o resultado no final.
class NivelDetetiveTela extends StatefulWidget {
  final int nivel;
  const NivelDetetiveTela({super.key, required this.nivel});

  @override
  State<NivelDetetiveTela> createState() => _NivelDetetiveTelaState();
}

class _NivelDetetiveTelaState extends State<NivelDetetiveTela> {
  final progresso = ProgressoDetetive.instancia;
  final player = AudioPlayer();
  late int nivel = widget.nivel;
  int? escolhida; // resposta da missão atual (antes de avançar)

  NivelDetetive get dados => niveisDetetive[nivel];
  int get missao => progresso.respondidas(nivel) - (escolhida == null ? 0 : 1);
  PerguntaDetetive get pergunta => perguntasDetetive[dados.perguntas[missao]];

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> responder(int alternativa) async {
    if (escolhida != null) return;
    setState(() => escolhida = alternativa);
    progresso.responder(nivel, alternativa);
    try {
      await player.play(
        AssetSource(
          alternativa == pergunta.correta
              ? 'sounds/correct.mp3'
              : 'sounds/wrong.mp3',
        ),
      );
    } catch (_) {
      // Sem som não é problema
    }
  }

  void avancar() => setState(() => escolhida = null);

  void abrirHistoria(int indice) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LeitorHistoria(indice: indice)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final terminou = progresso.concluido(nivel) && escolhida == null;
    return Scaffold(
      appBar: AppBar(title: Text('Nível ${nivel + 1} · ${dados.nome}')),
      body: SafeArea(child: terminou ? _resultado() : _pergunta()),
    );
  }

  Widget _pergunta() {
    final p = pergunta;
    final respondida = escolhida != null;
    final acertou = escolhida == p.correta;
    final total = dados.perguntas.length;
    final ultima = missao == total - 1;

    // A key nova faz cada missão começar do topo da tela
    return ListView(
      key: ValueKey('missao-$nivel-$missao'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Pilula(texto: 'MISSÃO ${missao + 1} DE $total'),
            _estrelasDoNivel(),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: (missao + (respondida ? 1 : 0)) / total,
            minHeight: 10,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          p.categoria.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: Pallet.rosaMagenta,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          p.pergunta,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: Pallet.roxoAmeixa,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < p.alternativas.length; i++) ...[
          _alternativa(i, p),
          const SizedBox(height: 12),
        ],
        if (respondida) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: acertou ? Pallet.verdeAguaClaro : Pallet.lavanda,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      acertou ? Icons.star_rounded : Icons.favorite_rounded,
                      color: acertou ? Pallet.verdeAgua : Pallet.rosaMagenta,
                      size: 26,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        acertou
                            ? 'Resposta correta. Você conquistou uma estrela.'
                            : 'Confira a resposta e a explicação.',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Pallet.roxoAmeixa,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  p.explicacao,
                  style: const TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Pallet.roxoAmeixa,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => abrirHistoria(p.historia),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: const Text(
                    'Rever o quadrinho',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: avancar,
            child: Text(ultima ? 'Concluir este nível' : 'Próxima missão'),
          ),
        ],
      ],
    );
  }

  Widget _alternativa(int indice, PerguntaDetetive p) {
    final respondida = escolhida != null;
    Color fundo = Pallet.branco;
    Color borda = Pallet.lavanda;
    Color letraFundo = Pallet.lavanda;
    Color letraCor = Pallet.roxoAmeixa;

    if (respondida && indice == p.correta) {
      fundo = Pallet.verdeAguaClaro;
      borda = Pallet.verdeAgua;
      letraFundo = Pallet.verdeAgua;
      letraCor = Pallet.branco;
    } else if (respondida && indice == escolhida) {
      fundo = Pallet.lavanda;
      borda = Pallet.rosaMagenta;
      letraFundo = Pallet.rosaMagenta;
      letraCor = Pallet.branco;
    }

    return GestureDetector(
      onTap: respondida ? null : () => responder(indice),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borda, width: 2.5),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: letraFundo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                String.fromCharCode(65 + indice),
                style: TextStyle(color: letraCor, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                p.alternativas[indice],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estrelasDoNivel() {
    final total = dados.perguntas.length;
    final ganhas = progresso.estrelasDo(nivel);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        return Icon(
          i < ganhas ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 20,
          color: i < ganhas ? Pallet.rosaMagenta : Pallet.roxoLogo,
        );
      }),
    );
  }

  Widget _resultado() {
    final total = dados.perguntas.length;
    final ganhas = progresso.estrelasDo(nivel);
    final proximo = progresso.proximoNivel;

    return ListView(
      key: ValueKey('resultado-$nivel'),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Pallet.roxoAmeixa,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 64,
                color: Pallet.branco,
              ),
              const SizedBox(height: 12),
              Text(
                'Nível ${nivel + 1} concluído!',
                style: const TextStyle(
                  color: Pallet.branco,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Você terminou $total missões sobre ${dados.nome.toLowerCase()}. '
                'Total acumulado: ${progresso.totalEstrelas} de 33 estrelas.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Pallet.lavanda,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Pallet.branco,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: _estrelasDoNivel(),
              ),
              const SizedBox(height: 10),
              Text(
                ganhas == total
                    ? 'Todas as estrelas deste nível conquistadas.'
                    : '$ganhas de $total estrelas. Continue aprendendo.',
                style: const TextStyle(
                  color: Pallet.branco,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Chamada('Relembre os quadrinhos'),
        const SizedBox(height: 6),
        const TituloSecao('Aprendizados deste nível'),
        const SizedBox(height: 12),
        for (final id in dados.perguntas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                title: Text(
                  perguntasDetetive[id].tituloAprendizado,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Pallet.roxoAmeixa,
                  ),
                ),
                subtitle: Text(perguntasDetetive[id].aprendizado),
                trailing: const Icon(
                  Icons.menu_book_rounded,
                  color: Pallet.rosaMagenta,
                ),
                onTap: () => abrirHistoria(perguntasDetetive[id].historia),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (proximo >= 0)
          ElevatedButton(
            onPressed: () => setState(() {
              nivel = proximo;
              escolhida = null;
            }),
            child: Text('Ir para o nível ${proximo + 1}'),
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => setState(() {
            progresso.refazer(nivel);
            escolhida = null;
          }),
          child: const Text('Refazer este nível'),
        ),
        const SizedBox(height: 20),
        const Text(
          'A responsabilidade pela violência é sempre de quem agride. Você não está '
          'sozinha. Para orientação, ligue 180; em risco imediato, ligue 190.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Pallet.roxoAmeixa, height: 1.4),
        ),
      ],
    );
  }
}
