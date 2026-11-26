import 'dart:math';

import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_jogos.dart';

// Minijogo da Lição 4 — "Apoia ou compete?"
// Uma carta com uma atitude aparece por vez. A aluna arrasta a carta para a
// direita (APOIA) ou para a esquerda (COMPETE), ou toca nos botões.
// Acertos seguidos formam uma sequência que vale pontos extras.

class Atitude {
  final String texto;
  final bool apoia;
  final String porque;
  final IconData icone;

  const Atitude(this.texto, this.apoia, this.porque, this.icone);
}

const List<Atitude> _atitudes = [
  // Apoiam
  Atitude('Parabenizar a colega que foi bem na prova', true,
      'Ficar feliz com a conquista da colega é sororidade: o sucesso dela não tira nada de você.',
      Icons.celebration_rounded),
  Atitude('Emprestar o caderno para quem faltou à aula', true,
      'Ajudar a colega a não ficar para trás é apoio. Todo mundo falta um dia.',
      Icons.menu_book_rounded),
  Atitude('Chamar a colega nova para o seu grupo', true,
      'Incluir quem chegou agora mostra que ela tem lugar com vocês.',
      Icons.group_add_rounded),
  Atitude('Explicar a matéria para quem não entendeu', true,
      'Explicar ajuda a colega e ainda ajuda você a aprender mais.',
      Icons.lightbulb_rounded),
  Atitude('Torcer pela colega na apresentação', true,
      'Uma torcida faz a colega se sentir segura e mais confiante.',
      Icons.campaign_rounded),
  Atitude('Dizer "você consegue!" para a amiga nervosa', true,
      'Uma palavra de força na hora certa é um grande apoio.',
      Icons.favorite_rounded),
  Atitude('Elogiar o desenho da colega', true,
      'Reconhecer o talento da outra é um jeito simples de apoiar.',
      Icons.palette_rounded),
  Atitude('Dividir a sua ideia com o grupo no trabalho', true,
      'Juntas, as ideias ficam melhores. Cooperar é apoiar.',
      Icons.handshake_rounded),

  // Competem
  Atitude('Torcer para a colega errar', false,
      'Torcer contra é competir. O erro dela não faz você melhor.',
      Icons.thumb_down_alt_rounded),
  Atitude('Esconder a resposta para ser a única a acertar', false,
      'Esconder para ganhar sozinha é competir. Dividir faz todas crescerem.',
      Icons.visibility_off_rounded),
  Atitude('Falar mal da colega que ganhou o prêmio', false,
      'Diminuir a conquista da outra é competição, não apoio.',
      Icons.record_voice_over_rounded),
  Atitude('Rir de quem errou na frente da turma', false,
      'Rir do erro machuca e afasta. Apoiar é ajudar a tentar de novo.',
      Icons.sentiment_very_dissatisfied_rounded),
  Atitude('Dizer que a colega só tirou nota boa por sorte', false,
      'Desmerecer o esforço da colega é competir com ela.',
      Icons.casino_rounded),
  Atitude('Não deixar a colega entrar na brincadeira', false,
      'Excluir é o contrário de apoiar. Tem lugar para todas.',
      Icons.block_rounded),
];

class ApoiaOuCompete extends StatefulWidget {
  const ApoiaOuCompete({super.key});

  @override
  State<ApoiaOuCompete> createState() => _ApoiaOuCompeteState();
}

class _ApoiaOuCompeteState extends State<ApoiaOuCompete>
    with SingleTickerProviderStateMixin {
  static const int _porRodada = 10;

  late List<Atitude> cartas;
  int indice = 0;
  int pontos = 0;
  int combo = 0;
  int melhorCombo = 0;
  int acertos = 0;
  int erros = 0;
  Atitude? errada; // carta errada esperando a aluna ler a explicação
  String? aviso; // "+12" que aparece rapidinho depois de um acerto
  int avisoId = 0;
  bool ocupado = false;

  Offset arrasto = Offset.zero;
  late final AnimationController anim;
  Animation<Offset>? animOffset;
  final som = SomDoJogo();

  @override
  void initState() {
    super.initState();
    anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 260))
      ..addListener(() {
        if (animOffset != null) setState(() => arrasto = animOffset!.value);
      });
    _novaRodada();
  }

  // Metade das cartas apoia e metade compete, em ordem aleatória.
  void _novaRodada() {
    final apoiam = _atitudes.where((a) => a.apoia).toList()..shuffle();
    final competem = _atitudes.where((a) => !a.apoia).toList()..shuffle();
    cartas = [
      ...apoiam.take(_porRodada ~/ 2),
      ...competem.take(_porRodada ~/ 2),
    ]..shuffle();
    indice = 0;
    pontos = 0;
    combo = 0;
    melhorCombo = 0;
    acertos = 0;
    erros = 0;
    errada = null;
    aviso = null;
    arrasto = Offset.zero;
    ocupado = false;
  }

  @override
  void dispose() {
    anim.dispose();
    som.dispose();
    super.dispose();
  }

  bool get terminou => indice >= cartas.length && errada == null;

  Future<void> _animarPara(Offset alvo, {Curve curva = Curves.easeOut}) {
    animOffset = Tween(begin: arrasto, end: alvo)
        .animate(CurvedAnimation(parent: anim, curve: curva));
    return anim.forward(from: 0);
  }

  void _soltar(double largura) {
    if (arrasto.dx.abs() > largura * 0.22) {
      _decidir(arrasto.dx > 0);
    } else {
      _animarPara(Offset.zero, curva: Curves.elasticOut);
    }
  }

  Future<void> _decidir(bool escolheuApoia) async {
    if (ocupado || indice >= cartas.length || errada != null) return;
    ocupado = true;

    final carta = cartas[indice];
    final certo = carta.apoia == escolheuApoia;
    som.tocar(certo);

    final largura = MediaQuery.sizeOf(context).width;
    await _animarPara(Offset((escolheuApoia ? 1 : -1) * largura * 1.2, arrasto.dy + 60));
    if (!mounted) return;

    setState(() {
      if (certo) {
        acertos++;
        combo++;
        melhorCombo = max(melhorCombo, combo);
        final ganho = 10 + (combo - 1) * 2;
        pontos += ganho;
        aviso = combo >= 3 ? '+$ganho  ·  $combo seguidas!' : '+$ganho';
        avisoId++;
      } else {
        erros++;
        combo = 0;
        errada = carta;
      }
      animOffset = null;
      arrasto = Offset.zero;
      indice++;
    });
    ocupado = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apoia ou compete?')),
      body: SafeArea(
        child: terminou ? _resultado() : _jogo(),
      ),
    );
  }

  Widget _resultado() {
    final estrelas = estrelasPorErros(erros);
    return ResultadoJogo(
      destaque: Container(
        width: 120,
        height: 120,
        decoration: const BoxDecoration(color: Pallet.verdeAgua, shape: BoxShape.circle),
        child: const Icon(Icons.volunteer_activism_rounded, color: Pallet.branco, size: 64),
      ),
      titulo: estrelas == 3 ? 'Mestra do apoio!' : 'Muito bem!',
      mensagem: estrelas == 3
          ? 'Você acertou todas. Sabe direitinho a diferença entre apoiar e competir.'
          : 'Você já sabe reconhecer o apoio. Jogue de novo para gabaritar!',
      pontos: pontos,
      estrelas: estrelas,
      detalhes: [
        (Icons.check_circle_rounded, '$acertos de ${cartas.length} acertos'),
        (Icons.local_fire_department_rounded, 'Maior sequência: $melhorCombo'),
      ],
      jogarDeNovo: () => setState(_novaRodada),
    );
  }

  Widget _jogo() {
    return LayoutBuilder(builder: (context, c) {
      final largura = c.maxWidth;
      final larguraCarta = min(largura - 64, 360.0);

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              _placar(),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // Próxima carta, atrás
                    if (indice + 1 < cartas.length)
                      Transform.translate(
                        offset: const Offset(0, 14),
                        child: Transform.scale(
                          scale: 0.92,
                          child: _carta(cartas[indice + 1], larguraCarta, sombreada: true),
                        ),
                      ),
                    if (indice < cartas.length) _cartaAtual(larguraCarta, largura),
                    if (aviso != null) _avisoAcerto(),
                    if (errada != null) _explicacao(errada!),
                  ],
                ),
              ),
              _botoes(),
            ],
          ),
        ),
      );
    });
  }

  Widget _placar() {
    final total = cartas.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: indice / total),
                    duration: const Duration(milliseconds: 300),
                    builder: (context, v, _) =>
                        LinearProgressIndicator(value: v, minHeight: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${min(indice + 1, total)}/$total',
                style: const TextStyle(fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: Pallet.amareloSol),
              Text(
                '$pontos',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Pallet.rosaMagenta,
                ),
              ),
              const Spacer(),
              AnimatedOpacity(
                opacity: combo >= 2 ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded, color: Pallet.vermelhoCoral),
                    Text(
                      'x$combo',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Pallet.vermelhoCoral,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cartaAtual(double larguraCarta, double largura) {
    final progressoArrasto = (arrasto.dx / (largura * 0.22)).clamp(-1.0, 1.0);

    return GestureDetector(
      onPanStart: ocupado || errada != null ? null : (_) => anim.stop(),
      onPanUpdate: ocupado || errada != null
          ? null
          : (d) => setState(() => arrasto += d.delta),
      onPanEnd: ocupado || errada != null ? null : (_) => _soltar(largura),
      child: Transform.translate(
        offset: arrasto,
        child: Transform.rotate(
          angle: arrasto.dx / largura * 0.35,
          child: Stack(
            children: [
              _carta(cartas[indice], larguraCarta),
              // Selo que aparece conforme a aluna arrasta
              Positioned(
                top: 18,
                left: 18,
                child: Opacity(
                  opacity: max(0, progressoArrasto),
                  child: _selo('APOIA', Pallet.verdeAgua, -0.25),
                ),
              ),
              Positioned(
                top: 18,
                right: 18,
                child: Opacity(
                  opacity: max(0, -progressoArrasto),
                  child: _selo('COMPETE', Pallet.vermelhoCoral, 0.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selo(String texto, Color cor, double angulo) {
    return Transform.rotate(
      angle: angulo,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: cor, width: 4),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          texto,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: cor, letterSpacing: 1.5),
        ),
      ),
    );
  }

  Widget _carta(Atitude a, double largura, {bool sombreada = false}) {
    return Container(
      width: largura,
      height: largura * 1.15,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: sombreada ? Pallet.lavanda : Pallet.branco,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Pallet.lavanda, width: 3),
        boxShadow: sombreada
            ? null
            : [
                BoxShadow(
                  color: Pallet.roxoAmeixa.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: sombreada
          ? null
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(color: Pallet.lavanda, shape: BoxShape.circle),
                  child: Icon(a.icone, size: 52, color: Pallet.roxoAmeixa),
                ),
                const SizedBox(height: 24),
                Text(
                  a.texto,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: Pallet.textoEscuro,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _avisoAcerto() {
    return Positioned(
      top: 8,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(avisoId),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        onEnd: () {
          if (mounted) setState(() => aviso = null);
        },
        builder: (context, v, child) => Opacity(
          opacity: v < 0.7 ? 1 : (1 - v) / 0.3,
          child: Transform.translate(offset: Offset(0, -30 * v), child: child),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Pallet.verdeAgua,
            borderRadius: BorderRadius.circular(50),
          ),
          child: Text(
            aviso!,
            style: const TextStyle(color: Pallet.branco, fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  // Painel que explica o erro; a aluna toca em "Entendi" para seguir.
  Widget _explicacao(Atitude a) {
    final cor = a.apoia ? Pallet.verdeAgua : Pallet.vermelhoCoral;
    return Positioned.fill(
      child: Container(
        color: Pallet.creme.withValues(alpha: 0.85),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.8, end: 1),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Quase!',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"${a.texto}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(50)),
                    child: Text(
                      a.apoia ? 'ISSO É APOIAR' : 'ISSO É COMPETIR',
                      style: const TextStyle(color: Pallet.branco, fontWeight: FontWeight.w700, letterSpacing: 1),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    a.porque,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => setState(() => errada = null),
                      child: const Text('Entendi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _botoes() {
    final ativo = !ocupado && errada == null && indice < cartas.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          const Text(
            'Arraste a carta ou toque em um botão',
            style: TextStyle(color: Pallet.roxoLogo, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _botao('Compete', Icons.arrow_back_rounded, Pallet.vermelhoCoral,
                    ativo ? () => _decidir(false) : null),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _botao('Apoia', Icons.favorite_rounded, Pallet.verdeAgua,
                    ativo ? () => _decidir(true) : null),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _botao(String texto, IconData icone, Color cor, VoidCallback? acao) {
    return ElevatedButton.icon(
      onPressed: acao,
      style: ElevatedButton.styleFrom(
        backgroundColor: cor,
        padding: const EdgeInsets.symmetric(vertical: 18),
      ),
      icon: Icon(icone),
      label: Text(texto),
    );
  }
}
