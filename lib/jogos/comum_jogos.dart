import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../app/pallet.dart';
import '../app/perfil_aluna.dart';
import '../widgets/comum.dart';

// Peças usadas pelos dois minijogos.

// Toca o som de acerto/erro, respeitando a configuração de som da aluna.
class SomDoJogo {
  final AudioPlayer _player = AudioPlayer();

  Future<void> tocar(bool acerto) async {
    if (!PerfilAluna.instancia.som) return;
    try {
      await _player.stop();
      await _player.play(
        AssetSource(acerto ? 'sounds/correct.mp3' : 'sounds/wrong.mp3'),
      );
    } catch (e) {
      debugPrint('Não foi possível tocar o som: $e');
    }
  }

  void dispose() => _player.dispose();
}

// Estrelas do minijogo: 0 erros = 3, até 2 erros = 2, mais que isso = 1.
int estrelasPorErros(int erros) => erros == 0 ? 3 : (erros <= 2 ? 2 : 1);

// Chuva de confetes que cai uma vez quando a tela aparece.
class Confete extends StatefulWidget {
  const Confete({super.key});

  @override
  State<Confete> createState() => _ConfeteState();
}

class _ConfeteState extends State<Confete> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..forward();

  final List<_Papel> _papeis = () {
    final r = Random();
    const cores = [
      Pallet.rosaMagenta,
      Pallet.verdeAgua,
      Pallet.amareloSol,
      Pallet.roxoLogo,
      Pallet.azulCeu,
      Pallet.vermelhoCoral,
    ];
    return List.generate(60, (_) {
      return _Papel(
        x: r.nextDouble(),
        atraso: r.nextDouble() * 0.35,
        velocidade: 0.7 + r.nextDouble() * 0.6,
        balanco: r.nextDouble() * 2 * pi,
        giro: (r.nextDouble() - 0.5) * 12,
        tamanho: 6 + r.nextDouble() * 6,
        cor: cores[r.nextInt(cores.length)],
      );
    });
  }();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _PintorConfete(_papeis, _anim.value),
        ),
      ),
    );
  }
}

class _Papel {
  final double x, atraso, velocidade, balanco, giro, tamanho;
  final Color cor;
  const _Papel({
    required this.x,
    required this.atraso,
    required this.velocidade,
    required this.balanco,
    required this.giro,
    required this.tamanho,
    required this.cor,
  });
}

class _PintorConfete extends CustomPainter {
  final List<_Papel> papeis;
  final double t;
  _PintorConfete(this.papeis, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in papeis) {
      final local = ((t - p.atraso) / (1 - p.atraso)).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final y = -20 + local * p.velocidade * (size.height + 40);
      final x = p.x * size.width + sin(local * 10 + p.balanco) * 18;
      final opacidade = local > 0.8 ? (1 - local) / 0.2 : 1.0;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * p.giro);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.tamanho, height: p.tamanho * 0.5),
        Paint()..color = p.cor.withValues(alpha: opacidade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintorConfete old) => old.t != t;
}

// Tela final dos minijogos: destaque, pontos, estrelas e botões.
// Devolve `true` no Navigator.pop quando a aluna quer ir para as perguntas.
class ResultadoJogo extends StatelessWidget {
  final Widget destaque;
  final String titulo;
  final String mensagem;
  final int pontos;
  final int estrelas;
  final List<(IconData, String)> detalhes;
  final VoidCallback jogarDeNovo;

  const ResultadoJogo({
    super.key,
    required this.destaque,
    required this.titulo,
    required this.mensagem,
    required this.pontos,
    required this.estrelas,
    required this.detalhes,
    required this.jogarDeNovo,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.elasticOut,
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: destaque,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Pallet.roxoAmeixa,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mensagem,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 20),
                  Estrelas(quantidade: estrelas, tamanho: 40),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.bolt_rounded, color: Pallet.amareloSol, size: 30),
                              const SizedBox(width: 6),
                              Text(
                                '$pontos pontos',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: Pallet.rosaMagenta,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final (icone, texto) in detalhes)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Icon(icone, color: Pallet.verdeAgua, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      texto,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.quiz_rounded),
                      label: const Text('Responder as perguntas'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: jogarDeNovo,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Jogar de novo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Positioned.fill(child: Confete()),
      ],
    );
  }
}
