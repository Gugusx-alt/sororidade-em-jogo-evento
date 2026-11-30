import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../violencia_digital/dados.dart';
import '../violencia_digital/historias_lidas.dart';
import '../violencia_digital/progresso_detetive.dart';
import 'autenticacao.dart';
import 'licoes.dart';
import 'perfil_aluna.dart';
import 'progresso.dart';

// Onde a aluna faz a missão (o botão "Ir" leva para lá).
enum DestinoMissao { trilha, detetive, historias, loja }

// Uma missão: o que fazer, quanto já fez e quanto ganha ao resgatar.
class Missao {
  final String id;
  final String titulo;
  final String descricao;
  final IconData icone;
  final int meta;
  final int gemas;
  final int xp;
  final bool diaria; // true = renova todo dia; false = jornada (uma vez só)
  final DestinoMissao destino;
  final int Function() feito;

  const Missao({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.meta,
    required this.gemas,
    required this.xp,
    required this.diaria,
    required this.destino,
    required this.feito,
  });

  int get progresso => feito().clamp(0, meta);
  bool get completa => feito() >= meta;
}

// Missões diárias e da jornada, recompensas resgatadas, XP e nível.
// As recompensas resgatadas ficam salvas no banco (tabela missoes_resgatadas).
class Missoes extends ChangeNotifier {
  Missoes._();
  static final Missoes instancia = Missoes._();

  static const xpPorNivel = 100;

  // missao_id|periodo -> (gemas, xp)
  final Map<String, (int, int)> _resgates = {};

  // Missão sendo resgatada agora (para o botão mostrar carregando).
  String? resgatando;

  static String get hoje {
    final d = DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static String periodoDe(Missao m) => m.diaria ? hoje : 'sempre';

  bool resgatada(Missao m) => _resgates.containsKey('${m.id}|${periodoDe(m)}');

  bool podeResgatar(Missao m) => m.completa && !resgatada(m);

  int get gemasGanhas => _resgates.values.fold(0, (s, r) => s + r.$1);
  int get xp => _resgates.values.fold(0, (s, r) => s + r.$2);
  int get nivel => xp ~/ xpPorNivel + 1;
  int get xpNoNivel => xp % xpPorNivel;

  int get paraResgatar => todas.where(podeResgatar).length;

  // Toda a atividade que faz uma missão andar.
  Listenable get atividade => Listenable.merge([
    this,
    Licoes.instancia,
    Progresso.instancia,
    ProgressoDetetive.instancia,
    HistoriasLidas.instancia,
    PerfilAluna.instancia,
  ]);

  void limpar() {
    _resgates.clear();
    resgatando = null;
    notifyListeners();
  }

  Future<void> carregar() async {
    limpar();
    if (!Autenticacao.instancia.disponivel) return;
    try {
      for (final r in await DatabaseHelper.instancia.buscarResgates()) {
        _resgates['${r['missao_id']}|${r['periodo']}'] = (
          r['gemas'] as int,
          r['xp'] as int,
        );
      }
    } catch (e) {
      debugPrint('Não foi possível carregar as missões: $e');
    }
    notifyListeners();
  }

  // Resgata a recompensa. Devolve o nível novo se a aluna subiu de nível.
  // Lança ErroApi se o servidor recusar ou estiver fora do ar.
  Future<int?> resgatar(Missao m) async {
    if (!podeResgatar(m) || resgatando != null) return null;
    final periodo = periodoDe(m);
    final nivelAntes = nivel;

    resgatando = m.id;
    notifyListeners();
    try {
      if (Autenticacao.instancia.disponivel) {
        await DatabaseHelper.instancia.resgatarMissao(
          missao: m.id,
          periodo: periodo,
          gemas: m.gemas,
          xp: m.xp,
        );
      }
      _resgates['${m.id}|$periodo'] = (m.gemas, m.xp);
    } finally {
      resgatando = null;
      notifyListeners();
      // O saldo de gemas mora no perfil; avisa as telas que mostram o saldo.
      PerfilAluna.instancia.avisarSaldo();
    }
    return nivel > nivelAntes ? nivel : null;
  }

  List<Missao> get todas => [...diarias, ...jornada];

  final List<Missao> diarias = [
    Missao(
      id: 'dia_licao',
      titulo: 'Hora de aprender',
      descricao: 'Conclua 1 lição da trilha.',
      icone: Icons.menu_book_rounded,
      meta: 1,
      gemas: 10,
      xp: 20,
      diaria: true,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.licoesHoje,
    ),
    Missao(
      id: 'dia_gabarito',
      titulo: 'Sem errar nada',
      descricao: 'Tire 3 estrelas em uma lição.',
      icone: Icons.bolt_rounded,
      meta: 1,
      gemas: 15,
      xp: 30,
      diaria: true,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.gabaritadasHoje,
    ),
    Missao(
      id: 'dia_detetive',
      titulo: 'Olhar de detetive',
      descricao: 'Responda 3 missões do Detetive Virtual.',
      icone: Icons.manage_search_rounded,
      meta: 3,
      gemas: 10,
      xp: 20,
      diaria: true,
      destino: DestinoMissao.detetive,
      feito: () => ProgressoDetetive.instancia.respostasHoje,
    ),
    Missao(
      id: 'dia_historia',
      titulo: 'Hora da leitura',
      descricao: 'Leia 1 história da biblioteca.',
      icone: Icons.auto_stories_rounded,
      meta: 1,
      gemas: 5,
      xp: 15,
      diaria: true,
      destino: DestinoMissao.historias,
      feito: () => HistoriasLidas.instancia.hoje,
    ),
  ];

  // Getter (e não lista fixa) porque o total de lições muda quando o admin
  // cria ou exclui uma lição.
  List<Missao> get jornada => [
    Missao(
      id: 'jornada_primeira_licao',
      titulo: 'Primeiros passos',
      descricao: 'Conclua sua primeira lição.',
      icone: Icons.flag_rounded,
      meta: 1,
      gemas: 20,
      xp: 50,
      diaria: false,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.totalConcluidas,
    ),
    Missao(
      id: 'jornada_meio_caminho',
      titulo: 'Meio caminho',
      descricao: 'Conclua 4 lições da trilha.',
      icone: Icons.route_rounded,
      meta: 4,
      gemas: 30,
      xp: 80,
      diaria: false,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.totalConcluidas,
    ),
    Missao(
      id: 'jornada_trilha_completa',
      titulo: 'Trilha completa',
      descricao: 'Conclua todas as ${Licoes.instancia.total} lições.',
      icone: Icons.emoji_events_rounded,
      meta: Licoes.instancia.total,
      gemas: 60,
      xp: 150,
      diaria: false,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.totalConcluidas,
    ),
    Missao(
      id: 'jornada_constancia',
      titulo: 'Constância',
      descricao: 'Estude 3 dias seguidos.',
      icone: Icons.local_fire_department_rounded,
      meta: 3,
      gemas: 25,
      xp: 60,
      diaria: false,
      destino: DestinoMissao.trilha,
      feito: () => Progresso.instancia.diasSeguidos,
    ),
    Missao(
      id: 'jornada_detetive_nivel',
      titulo: 'Caso resolvido',
      descricao: 'Termine 1 nível do Detetive Virtual.',
      icone: Icons.search_rounded,
      meta: 1,
      gemas: 20,
      xp: 50,
      diaria: false,
      destino: DestinoMissao.detetive,
      feito: () => List.generate(
        niveisDetetive.length,
        ProgressoDetetive.instancia.concluido,
      ).where((c) => c).length,
    ),
    Missao(
      id: 'jornada_detetive_estrelas',
      titulo: 'Detetive experiente',
      descricao: 'Junte 20 estrelas no Detetive Virtual.',
      icone: Icons.star_rounded,
      meta: 20,
      gemas: 40,
      xp: 100,
      diaria: false,
      destino: DestinoMissao.detetive,
      feito: () => ProgressoDetetive.instancia.totalEstrelas,
    ),
    Missao(
      id: 'jornada_leitora',
      titulo: 'Leitora dedicada',
      descricao: 'Leia 10 histórias diferentes da biblioteca.',
      icone: Icons.local_library_rounded,
      meta: 10,
      gemas: 30,
      xp: 80,
      diaria: false,
      destino: DestinoMissao.historias,
      feito: () => HistoriasLidas.instancia.diferentes,
    ),
    Missao(
      id: 'jornada_estilosa',
      titulo: 'Estilosa',
      descricao: 'Compre uma roupinha na loja.',
      icone: Icons.checkroom_rounded,
      meta: 1,
      gemas: 15,
      xp: 30,
      diaria: false,
      destino: DestinoMissao.loja,
      feito: () => PerfilAluna.instancia.totalCompradas,
    ),
  ];
}
