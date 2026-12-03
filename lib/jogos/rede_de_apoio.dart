import 'dart:math';

import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_jogos.dart';

// Minijogo da Lição 10 — "Rede de apoio"
// Jogo da memória: as cartas começam viradas para baixo. Metade traz uma
// SITUAÇÃO (uma colega precisando de algo) e metade traz um APOIO (o que
// fazer). A aluna vira duas cartas por vez e precisa juntar cada situação
// com o apoio certo. Cada par formado vira um nó da rede de apoio.

class _Par {
  final String situacao;
  final IconData iconeSituacao;
  final String apoio;
  final IconData iconeApoio;
  final String porque;
  const _Par(this.situacao, this.iconeSituacao, this.apoio, this.iconeApoio, this.porque);
}

const List<_Par> _pares = [
  _Par('A colega está triste num canto', Icons.sentiment_dissatisfied_rounded,
      'Sentar perto e perguntar como ela está', Icons.chat_bubble_rounded,
      'Às vezes, ser ouvida já ajuda muito.'),
  _Par('Mandaram ofensas para ela no celular', Icons.phone_android_rounded,
      'Não repassar e contar a um adulto de confiança', Icons.shield_rounded,
      'Na internet também é violência. Repassar espalha; pedir ajuda protege.'),
  _Par('Ela não entendeu a lição', Icons.help_rounded,
      'Estudar junto no intervalo', Icons.menu_book_rounded,
      'Cooperar faz as duas aprenderem mais.'),
  _Par('Ninguém chamou ela para o time', Icons.person_off_rounded,
      'Convidar para jogar com vocês', Icons.group_add_rounded,
      'Incluir mostra que ela tem lugar com vocês.'),
  _Par('Ela contou que tem medo de alguém', Icons.warning_rounded,
      'Acreditar nela e buscar ajuda juntas', Icons.volunteer_activism_rounded,
      'Acreditar é o primeiro passo. Um adulto de confiança pode proteger.'),
  _Par('Ela conseguiu algo muito difícil', Icons.emoji_events_rounded,
      'Comemorar a conquista dela', Icons.celebration_rounded,
      'Ficar feliz com a vitória da colega também é sororidade.'),
];

class _Carta {
  final int par;
  final bool ehApoio;
  bool virada = false;
  bool formada = false;
  _Carta(this.par, this.ehApoio);

  String get texto => ehApoio ? _pares[par].apoio : _pares[par].situacao;
  IconData get icone => ehApoio ? _pares[par].iconeApoio : _pares[par].iconeSituacao;
}

class RedeDeApoio extends StatefulWidget {
  const RedeDeApoio({super.key});

  @override
  State<RedeDeApoio> createState() => _RedeDeApoioState();
}

class _RedeDeApoioState extends State<RedeDeApoio> {
  final som = SomDoJogo();
  late List<_Carta> cartas;
  final List<int> abertas = []; // índices das cartas viradas agora (no máximo 2)
  int tentativas = 0;
  int erros = 0;
  int formados = 0;
  int pontos = 0;
  int combo = 0;
  bool travado = false;
  String? dica; // explicação do último par ou aviso do erro
  bool dicaBoa = true;

  @override
  void initState() {
    super.initState();
    _novaRodada();
  }

  @override
  void dispose() {
    som.dispose();
    super.dispose();
  }

  void _novaRodada() {
    cartas = [
      for (var i = 0; i < _pares.length; i++) ...[_Carta(i, false), _Carta(i, true)],
    ]..shuffle(Random());
    abertas.clear();
    tentativas = 0;
    erros = 0;
    formados = 0;
    pontos = 0;
    combo = 0;
    travado = false;
    dica = 'Vire duas cartas: junte cada SITUAÇÃO com o APOIO certo.';
    dicaBoa = true;
  }

  bool get terminou => formados == _pares.length;

  // Na memória, errar faz parte: as estrelas aceitam alguns erros.
  int get estrelas => erros <= 3 ? 3 : (erros <= 7 ? 2 : 1);

  Future<void> _virar(int i) async {
    final c = cartas[i];
    if (travado || c.virada || c.formada) return;
    setState(() => c.virada = true);
    abertas.add(i);
    if (abertas.length < 2) return;

    travado = true;
    tentativas++;
    final a = cartas[abertas[0]];
    final b = cartas[abertas[1]];
    final certo = a.par == b.par && a.ehApoio != b.ehApoio;

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    som.tocar(certo);

    if (certo) {
      setState(() {
        a.formada = true;
        b.formada = true;
        formados++;
        combo++;
        pontos += 20 + (combo - 1) * 5;
        dica = _pares[a.par].porque;
        dicaBoa = true;
        abertas.clear();
        travado = false;
      });
      return;
    }

    setState(() {
      erros++;
      combo = 0;
      dicaBoa = false;
      dica = a.ehApoio == b.ehApoio
          ? 'Duas cartas de ${a.ehApoio ? 'APOIO' : 'SITUAÇÃO'}. Junte uma de cada tipo!'
          : 'Esse apoio não combina com essa situação. Lembre onde elas estão!';
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      a.virada = false;
      b.virada = false;
      abertas.clear();
      travado = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rede de apoio')),
      body: SafeArea(child: terminou ? _resultado() : _jogo()),
    );
  }

  Widget _resultado() {
    return ResultadoJogo(
      destaque: Container(
        width: 120,
        height: 120,
        decoration: const BoxDecoration(color: Pallet.roxoLogo, shape: BoxShape.circle),
        child: const Icon(Icons.hub_rounded, color: Pallet.branco, size: 64),
      ),
      titulo: estrelas == 3 ? 'Rede completa!' : 'Rede formada!',
      mensagem: estrelas == 3
          ? 'Memória afiada! Você sabe exatamente como apoiar cada colega.'
          : 'Todas as colegas agora têm apoio. Jogue de novo para formar a rede com menos tentativas!',
      pontos: pontos,
      estrelas: estrelas,
      detalhes: [
        (Icons.hub_rounded, '${_pares.length} pares formados'),
        (Icons.touch_app_rounded, '$tentativas tentativas'),
      ],
      jogarDeNovo: () => setState(_novaRodada),
    );
  }

  Widget _jogo() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            _placar(),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                // Grade que cabe inteira na tela: 3 colunas em pé, 4 deitada.
                final colunas = c.maxWidth > c.maxHeight * 1.1 ? 4 : 3;
                final linhas = (cartas.length / colunas).ceil();
                const espaco = 10.0;
                final largura = ((c.maxWidth - 32 - espaco * (colunas - 1)) / colunas).floorToDouble();
                final altura = ((c.maxHeight - 16 - espaco * (linhas - 1)) / linhas).floorToDouble();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Wrap(
                    spacing: espaco,
                    runSpacing: espaco,
                    children: [
                      for (var i = 0; i < cartas.length; i++)
                        SizedBox(
                          width: largura,
                          height: altura,
                          child: _carta(i),
                        ),
                    ],
                  ),
                );
              }),
            ),
            _faixaDica(),
          ],
        ),
      ),
    );
  }

  Widget _placar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: Pallet.amareloSol),
          Text(
            '$pontos',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Pallet.rosaMagenta),
          ),
          const Spacer(),
          // Nós da rede: um por par formado
          for (var i = 0; i < _pares.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(left: 4),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < formados ? Pallet.verdeAgua : Pallet.lavanda,
                border: Border.all(color: Pallet.roxoLogo, width: 2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _carta(int i) {
    final c = cartas[i];
    final aberta = c.virada || c.formada;
    return GestureDetector(
      onTap: () => _virar(i),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: aberta ? 1 : 0),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        builder: (context, v, _) {
          // Gira em torno do eixo vertical; na metade troca verso por frente.
          final mostrandoFrente = v >= 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(pi * v + (mostrandoFrente ? pi : 0)),
            child: mostrandoFrente ? _frente(c) : _verso(),
          );
        },
      ),
    );
  }

  Widget _verso() {
    return Container(
      decoration: BoxDecoration(
        color: Pallet.roxoAmeixa,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Pallet.roxoLogo, width: 3),
      ),
      child: const Center(
        child: Icon(Icons.favorite_rounded, color: Pallet.rosaMagenta, size: 36),
      ),
    );
  }

  Widget _frente(_Carta c) {
    final cor = c.ehApoio ? Pallet.verdeAgua : Pallet.rosaMagenta;
    return LayoutBuilder(builder: (context, k) {
      final pequena = k.maxWidth < 120 || k.maxHeight < 120;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.all(pequena ? 6 : 10),
        decoration: BoxDecoration(
          color: c.formada ? cor.withValues(alpha: 0.18) : Pallet.branco,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cor, width: c.formada ? 4 : 3),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(50)),
              child: Text(
                c.ehApoio ? 'APOIO' : 'SITUAÇÃO',
                style: TextStyle(
                  color: Pallet.branco,
                  fontSize: pequena ? 9 : 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            SizedBox(height: pequena ? 2 : 6),
            Icon(c.formada ? Icons.check_circle_rounded : c.icone, color: cor, size: pequena ? 22 : 30),
            SizedBox(height: pequena ? 2 : 4),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: k.maxWidth - (pequena ? 12 : 20),
                    child: Text(
                      c.texto,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: pequena ? 12 : 14,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Pallet.textoEscuro,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _faixaDica() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey('$dica$tentativas'),
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: dicaBoa ? Pallet.verdeAguaClaro : Pallet.lavanda,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              dicaBoa ? Icons.lightbulb_rounded : Icons.replay_rounded,
              color: dicaBoa ? Pallet.verdeAgua : Pallet.roxoLogo,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                dica ?? '',
                style: const TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
