import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/missoes.dart';
import '../app/pallet.dart';
import '../app/perfil_aluna.dart';
import '../widgets/avatar.dart';

// Aba "Missões": tarefas diárias e da jornada que dão gemas e XP.
class MissoesTela extends StatelessWidget {
  // Leva a aluna para onde a missão é feita.
  final void Function(DestinoMissao) irPara;
  const MissoesTela({super.key, required this.irPara});

  @override
  Widget build(BuildContext context) {
    final missoes = Missoes.instancia;

    return ListenableBuilder(
      listenable: missoes.atividade,
      builder: (context, _) {
        final diariasFeitas = missoes.diarias.where(missoes.resgatada).length;
        // Na jornada: primeiro as prontas para resgatar, depois as em andamento,
        // e por último as já resgatadas.
        int ordem(Missao m) =>
            missoes.podeResgatar(m) ? 0 : (missoes.resgatada(m) ? 2 : 1);
        final jornada = [...missoes.jornada]
          ..sort((a, b) => ordem(a).compareTo(ordem(b)));

        return Scaffold(
          appBar: AppBar(
            title: const Text('Missões'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: SaldoDeGemas(gemas: PerfilAluna.instancia.gemas),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              // Sem const: precisa redesenhar quando o XP muda.
              _CabecalhoNivel(),
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TituloSecao(
                          titulo: 'Missões de hoje',
                          subtitulo:
                              'Renovam à meia-noite · $diariasFeitas de '
                              '${missoes.diarias.length} resgatadas',
                          icone: Icons.today_rounded,
                        ),
                        const SizedBox(height: 12),
                        for (final m in missoes.diarias)
                          _CartaoMissao(missao: m, irPara: irPara),
                        const SizedBox(height: 24),
                        _TituloSecao(
                          titulo: 'Jornada',
                          subtitulo: 'Missões maiores, que valem uma vez só',
                          icone: Icons.explore_rounded,
                        ),
                        const SizedBox(height: 12),
                        for (final m in jornada)
                          _CartaoMissao(missao: m, irPara: irPara),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Faixa roxa com o nível, a barra de XP e as gemas ganhas em missões.
class _CabecalhoNivel extends StatelessWidget {
  const _CabecalhoNivel();

  @override
  Widget build(BuildContext context) {
    final m = Missoes.instancia;
    final falta = Missoes.xpPorNivel - m.xpNoNivel;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Pallet.roxoAmeixa,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Pallet.rosaMagenta,
                    shape: BoxShape.circle,
                    border: Border.all(color: Pallet.branco, width: 3),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'NÍVEL',
                        style: TextStyle(
                          color: Pallet.branco,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        '${m.nivel}',
                        style: const TextStyle(
                          color: Pallet.branco,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Suas missões',
                        style: TextStyle(
                          color: Pallet.branco,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Faltam $falta XP para o nível ${m.nivel + 1}',
                        style: const TextStyle(
                          color: Pallet.lavanda,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: m.xpNoNivel / Missoes.xpPorNivel,
                          minHeight: 10,
                          backgroundColor: Pallet.roxoLogo,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _Selo(icone: Icons.bolt_rounded, texto: '${m.xp} XP'),
                          _Selo(
                            icone: Icons.diamond_rounded,
                            texto: '${m.gemasGanhas} gemas ganhas',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Selo extends StatelessWidget {
  final IconData icone;
  final String texto;
  const _Selo({required this.icone, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Pallet.verdeAguaClaro,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 15, color: Pallet.roxoAmeixa),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Pallet.roxoAmeixa,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TituloSecao extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icone;
  const _TituloSecao({
    required this.titulo,
    required this.subtitulo,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, color: Pallet.rosaMagenta, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Pallet.roxoAmeixa,
                ),
              ),
              Text(
                subtitulo,
                style: const TextStyle(fontSize: 13, color: Pallet.roxoLogo),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CartaoMissao extends StatelessWidget {
  final Missao missao;
  final void Function(DestinoMissao) irPara;
  const _CartaoMissao({required this.missao, required this.irPara});

  Future<void> _resgatar(BuildContext context) async {
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      final subiu = await Missoes.instancia.resgatar(missao);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Pallet.verdeAgua,
            content: Text('+${missao.gemas} gemas e +${missao.xp} XP!'),
          ),
        );
      if (subiu != null && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(
              Icons.military_tech_rounded,
              size: 56,
              color: Pallet.rosaMagenta,
            ),
            title: Text('Nível $subiu!', textAlign: TextAlign.center),
            content: const Text(
              'Você subiu de nível. Continue fazendo missões!',
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Oba!'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Pallet.rosaMagenta,
            content: Text(Autenticacao.mensagemDeErro(e)),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final missoes = Missoes.instancia;
    final resgatada = missoes.resgatada(missao);
    final pronta = missoes.podeResgatar(missao);
    final carregando = missoes.resgatando == missao.id;

    final corIcone = resgatada
        ? Pallet.verdeAgua
        : (pronta ? Pallet.rosaMagenta : Pallet.roxoLogo);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: resgatada
              ? Pallet.branco.withValues(alpha: 0.6)
              : Pallet.branco,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: pronta ? Pallet.rosaMagenta : Colors.transparent,
            width: 2,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: corIcone,
                shape: BoxShape.circle,
              ),
              child: Icon(
                resgatada ? Icons.check_rounded : missao.icone,
                color: Pallet.branco,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    missao.titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Pallet.roxoAmeixa,
                    ),
                  ),
                  Text(
                    missao.descricao,
                    style: const TextStyle(fontSize: 13, height: 1.3),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: missao.progresso / missao.meta,
                            minHeight: 8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${missao.progresso}/${missao.meta}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Pallet.roxoAmeixa,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    children: [
                      _Recompensa(
                        icone: Icons.diamond_rounded,
                        texto: '${missao.gemas}',
                        cor: Pallet.gema,
                      ),
                      _Recompensa(
                        icone: Icons.bolt_rounded,
                        texto: '${missao.xp} XP',
                        cor: Pallet.verdeAgua,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 100,
              child: resgatada
                  ? const Column(
                      children: [
                        Icon(Icons.verified_rounded, color: Pallet.verdeAgua),
                        Text(
                          'Resgatada',
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Pallet.verdeAgua,
                          ),
                        ),
                      ],
                    )
                  : pronta
                  ? ElevatedButton(
                      onPressed: carregando ? null : () => _resgatar(context),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(
                          fontFamily: Pallet.fonte,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: carregando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Resgatar'),
                            ),
                    )
                  : OutlinedButton(
                      onPressed: () => irPara(missao.destino),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(
                          fontFamily: Pallet.fonte,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Ir'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Recompensa extends StatelessWidget {
  final IconData icone;
  final String texto;
  final Color cor;
  const _Recompensa({
    required this.icone,
    required this.texto,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16, color: cor),
        const SizedBox(width: 3),
        Text(
          texto,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: cor,
          ),
        ),
      ],
    );
  }
}
