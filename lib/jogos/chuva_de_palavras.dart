import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app/pallet.dart';
import 'comum_jogos.dart';

// Minijogo da Lição 8 — "Chuva de palavras"
// Bolhas com frases caem do alto da tela. A aluna toca nas frases que
// fortalecem para guardá-las no pote. As frases que machucam devem cair sem
// ser tocadas: tocar numa delas tira um coração. O jogo dura 45 segundos ou
// até acabarem os 3 corações. Acertos seguidos valem pontos extras.

class _Frase {
  final String texto;
  final bool fortalece;
  final String porque; // aparece quando a aluna toca numa frase que machuca
  const _Frase(this.texto, this.fortalece, [this.porque = '']);
}

const List<_Frase> _frases = [
  // Fortalecem
  _Frase('Você consegue!', true),
  _Frase('Conta comigo', true),
  _Frase('Que ideia incrível!', true),
  _Frase('Posso te ajudar?', true),
  _Frase('Adorei seu desenho', true),
  _Frase('Vem com a gente!', true),
  _Frase('Tenho orgulho de você', true),
  _Frase('Errar faz parte', true),
  _Frase('Sua opinião importa', true),
  _Frase('Obrigada pela ajuda', true),
  _Frase('Você foi corajosa', true),
  _Frase('Vamos juntas?', true),
  _Frase('Estou te ouvindo', true),
  _Frase('Parabéns pela nota!', true),

  // Machucam
  _Frase('Você é muito lenta', false,
      'Comparar e apelidar diminui a colega. Cada uma tem o seu ritmo.'),
  _Frase('Isso não é coisa de menina', false,
      'Menina pode gostar do que quiser: futebol, robótica, ciência...'),
  _Frase('Ninguém quer você aqui', false,
      'Excluir machuca muito. Tem lugar para todas.'),
  _Frase('Que roupa feia', false,
      'Julgar a aparência da colega magoa e não ajuda em nada.'),
  _Frase('Só podia ser você', false,
      'Jogar o erro na cara humilha. Todo mundo erra.'),
  _Frase('Fica quieta!', false,
      'Mandar calar tira a voz da colega. A opinião dela também importa.'),
  _Frase('Kkkk que vergonha', false,
      'Rir da colega deixa ela envergonhada e sozinha.'),
  _Frase('Vou contar seu segredo', false,
      'Espalhar o que a colega confiou a você quebra a confiança dela.'),
  _Frase('Você não sabe nada', false,
      'Desmerecer a colega desanima. Dá para discordar com respeito.'),
  _Frase('Manda o print pra todo mundo', false,
      'Expor a colega na internet é violência. Não repasse.'),
  _Frase('Ela se acha', false,
      'Fofoca sobre a colega pelas costas machuca e afasta.'),
  _Frase('Chorona!', false,
      'Sentir é normal. Zombar de quem chora não é sororidade.'),
];

class _Bolha {
  final int id;
  final _Frase frase;
  final double x; // posição horizontal, de 0 a 1
  final double velocidade; // pixels por segundo
  final double balanco; // fase do vaivém lateral
  double y;
  _Bolha(this.id, this.frase, this.x, this.velocidade, this.balanco, this.y);
}

// Texto que sobe e some no lugar do toque ("+12", "Ai!")
class _Pop {
  final int id;
  final Offset onde;
  final String texto;
  final Color cor;
  const _Pop(this.id, this.onde, this.texto, this.cor);
}

class ChuvaDePalavras extends StatefulWidget {
  const ChuvaDePalavras({super.key});

  @override
  State<ChuvaDePalavras> createState() => _ChuvaDePalavrasState();
}

class _ChuvaDePalavrasState extends State<ChuvaDePalavras>
    with SingleTickerProviderStateMixin {
  static const _duracao = 45.0; // segundos
  static const _coracoesIniciais = 3;

  late final Ticker _ticker = createTicker(_passo);
  final _sorteio = Random();
  final som = SomDoJogo();

  bool comecou = false;
  bool acabou = false;
  Duration _ultimo = Duration.zero;
  double tempo = 0;
  double _proximaBolha = 0;
  int _ids = 0;

  final List<_Bolha> bolhas = [];
  final List<_Pop> pops = [];
  List<_Frase> _fila = [];

  int pontos = 0;
  int combo = 0;
  int melhorCombo = 0;
  int pegas = 0; // frases que fortalecem guardadas
  int erros = 0; // toques em frases que machucam
  int coracoes = _coracoesIniciais;
  _Frase? ultimaErrada;
  int _avisoId = 0;

  Size _area = Size.zero;

  @override
  void dispose() {
    _ticker.dispose();
    som.dispose();
    super.dispose();
  }

  void _comecar() {
    setState(() {
      comecou = true;
      acabou = false;
      tempo = 0;
      _proximaBolha = 0.3;
      _ultimo = Duration.zero;
      bolhas.clear();
      pops.clear();
      _fila = [];
      pontos = 0;
      combo = 0;
      melhorCombo = 0;
      pegas = 0;
      erros = 0;
      coracoes = _coracoesIniciais;
      ultimaErrada = null;
    });
    _ticker.start();
  }

  void _terminar() {
    _ticker.stop();
    setState(() => acabou = true);
  }

  // Sorteia sem repetir até a lista acabar; mais ou menos 55% fortalecem.
  _Frase _proximaFrase() {
    if (_fila.isEmpty) {
      final boas = _frases.where((f) => f.fortalece).toList()..shuffle(_sorteio);
      final ruins = _frases.where((f) => !f.fortalece).toList()..shuffle(_sorteio);
      _fila = [...boas.take(11), ...ruins.take(9)]..shuffle(_sorteio);
    }
    return _fila.removeLast();
  }

  void _passo(Duration agora) {
    final dt = _ultimo == Duration.zero
        ? 0.0
        : (agora - _ultimo).inMicroseconds / 1e6;
    _ultimo = agora;
    if (dt <= 0 || _area == Size.zero) return;

    setState(() {
      tempo += dt;
      final ritmo = (tempo / _duracao).clamp(0.0, 1.0); // fica mais rápido

      _proximaBolha -= dt;
      if (_proximaBolha <= 0 && bolhas.length < 5) {
        _proximaBolha = 1.5 - 0.5 * ritmo;
        bolhas.add(_Bolha(
          _ids++,
          _proximaFrase(),
          0.12 + _sorteio.nextDouble() * 0.76,
          (_area.height / 7.5) * (1 + 0.5 * ritmo) * (0.9 + _sorteio.nextDouble() * 0.2),
          _sorteio.nextDouble() * 2 * pi,
          -70,
        ));
      }

      for (final b in bolhas) {
        b.y += b.velocidade * dt;
      }
      bolhas.removeWhere((b) {
        if (b.y < _area.height + 10) return false;
        if (b.frase.fortalece) combo = 0; // deixou cair uma frase boa
        return true;
      });
    });

    if (tempo >= _duracao) _terminar();
  }

  void _tocar(_Bolha b, Offset onde) {
    if (acabou || !bolhas.contains(b)) return;
    final certo = b.frase.fortalece;
    som.tocar(certo);
    setState(() {
      bolhas.remove(b);
      if (certo) {
        pegas++;
        combo++;
        melhorCombo = max(melhorCombo, combo);
        final ganho = 10 + min(combo - 1, 5) * 2;
        pontos += ganho;
        pops.add(_Pop(_ids++, onde, combo >= 3 ? '+$ganho  x$combo' : '+$ganho', Pallet.verdeAgua));
      } else {
        erros++;
        combo = 0;
        coracoes--;
        ultimaErrada = b.frase;
        _avisoId++;
        pops.add(_Pop(_ids++, onde, 'Essa machuca!', Pallet.vermelhoCoral));
      }
    });
    if (coracoes <= 0) _terminar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chuva de palavras')),
      body: SafeArea(
        child: !comecou
            ? _instrucoes()
            : acabou
                ? _resultado()
                : _jogo(),
      ),
    );
  }

  Widget _instrucoes() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(color: Pallet.azulCeu, shape: BoxShape.circle),
                child: const Icon(Icons.water_drop_rounded, color: Pallet.branco, size: 60),
              ),
              const SizedBox(height: 20),
              const Text(
                'Palavras têm poder!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
              ),
              const SizedBox(height: 16),
              _regra(Icons.touch_app_rounded, Pallet.verdeAgua,
                  'Toque nas frases que FORTALECEM para guardar no pote.'),
              _regra(Icons.do_not_touch_rounded, Pallet.vermelhoCoral,
                  'Deixe cair as frases que MACHUCAM. Tocar nelas tira um coração.'),
              _regra(Icons.timer_rounded, Pallet.roxoLogo,
                  'Você tem 45 segundos e 3 corações. A chuva vai ficando mais rápida!'),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _comecar,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Começar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _regra(IconData icone, Color cor, String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
            child: Icon(icone, color: Pallet.branco),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(texto, style: const TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _resultado() {
    final semCoracao = coracoes <= 0;
    final estrelas = semCoracao ? 1 : estrelasPorErros(erros);
    return ResultadoJogo(
      destaque: Container(
        width: 120,
        height: 120,
        decoration: const BoxDecoration(color: Pallet.azulCeu, shape: BoxShape.circle),
        child: const Icon(Icons.favorite_rounded, color: Pallet.branco, size: 64),
      ),
      titulo: semCoracao
          ? 'Os corações acabaram!'
          : estrelas == 3
              ? 'Pote cheio de carinho!'
              : 'Muito bem!',
      mensagem: semCoracao
          ? 'Algumas frases que machucam passaram por você. Jogue de novo e deixe só elas caírem!'
          : estrelas == 3
              ? 'Você não tocou em nenhuma frase que machuca. Suas palavras fortalecem as colegas!'
              : 'Você já reconhece as palavras que fortalecem. Jogue de novo para não errar nenhuma!',
      pontos: pontos,
      estrelas: estrelas,
      detalhes: [
        (Icons.favorite_rounded, '$pegas frases que fortalecem guardadas'),
        (Icons.heart_broken_rounded,
            erros == 0 ? 'Nenhuma frase que machuca tocada' : '$erros ${erros == 1 ? 'frase' : 'frases'} que machucam tocadas'),
        (Icons.local_fire_department_rounded, 'Maior sequência: $melhorCombo'),
      ],
      jogarDeNovo: _comecar,
    );
  }

  Widget _jogo() {
    return Column(
      children: [
        _placar(),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            _area = c.biggest;
            final larguraBolha = min(190.0, c.maxWidth * 0.46);
            return ClipRect(
              child: Stack(
                children: [
                  // Céu
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Pallet.lavanda, Pallet.creme],
                        ),
                      ),
                    ),
                  ),
                  for (final b in bolhas) _bolha(b, larguraBolha, c.maxWidth),
                  for (final p in pops) _pop(p),
                  if (ultimaErrada != null) _aviso(ultimaErrada!),
                ],
              ),
            );
          }),
        ),
        _pote(),
      ],
    );
  }

  Widget _placar() {
    final resta = max(0, (_duracao - tempo).ceil());
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 1 - (tempo / _duracao).clamp(0.0, 1.0),
              minHeight: 12,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: Pallet.amareloSol),
              Text(
                '$pontos',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Pallet.rosaMagenta),
              ),
              const SizedBox(width: 14),
              const Icon(Icons.timer_rounded, color: Pallet.roxoLogo, size: 20),
              const SizedBox(width: 2),
              Text(
                '${resta}s',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
              ),
              const Spacer(),
              for (var i = 0; i < _coracoesIniciais; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    i < coracoes ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: Pallet.vermelhoCoral,
                    size: 26,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bolha(_Bolha b, double largura, double larguraTela) {
    final centroX = b.x * larguraTela + sin(b.y / 60 + b.balanco) * 12;
    final esquerda = (centroX - largura / 2).clamp(4.0, larguraTela - largura - 4);
    return Positioned(
      key: ValueKey(b.id),
      left: esquerda,
      top: b.y,
      width: largura,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _tocar(b, Offset(esquerda + d.localPosition.dx, b.y + d.localPosition.dy)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Pallet.branco,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: Pallet.azulCeu, width: 3),
            boxShadow: [
              BoxShadow(
                color: Pallet.roxoAmeixa.withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            b.frase.texto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: Pallet.textoEscuro,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pop(_Pop p) {
    return Positioned(
      key: ValueKey('pop${p.id}'),
      left: p.onde.dx - 60,
      top: p.onde.dy - 20,
      width: 120,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          onEnd: () {
            if (mounted) setState(() => pops.removeWhere((x) => x.id == p.id));
          },
          builder: (context, v, child) => Opacity(
            opacity: v < 0.6 ? 1 : (1 - v) / 0.4,
            child: Transform.translate(offset: Offset(0, -40 * v), child: child),
          ),
          child: Text(
            p.texto,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.cor),
          ),
        ),
      ),
    );
  }

  // Faixa que explica por que a frase tocada machuca. Some sozinha.
  Widget _aviso(_Frase f) {
    return Positioned(
      left: 12,
      right: 12,
      bottom: 12,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_avisoId),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 3200),
          onEnd: () {
            if (mounted) setState(() => ultimaErrada = null);
          },
          builder: (context, v, child) => Opacity(
            opacity: v < 0.1 ? v / 0.1 : (v > 0.85 ? (1 - v) / 0.15 : 1),
            child: child,
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Pallet.vermelhoCoral,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.heart_broken_rounded, color: Pallet.branco, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '"${f.texto}" machuca. ${f.porque}',
                    style: const TextStyle(color: Pallet.branco, fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Pote no pé da tela que mostra quantas frases boas foram guardadas.
  Widget _pote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Pallet.roxoAmeixa,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            key: ValueKey(pegas),
            tween: Tween(begin: 1.35, end: 1),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            builder: (context, v, child) => Transform.scale(scale: v, child: child),
            child: const Icon(Icons.savings_rounded, color: Pallet.amareloSol, size: 32),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'Pote do carinho: $pegas',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Pallet.branco, fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
