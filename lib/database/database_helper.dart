import 'api_cliente.dart';

// Guarda o progresso da aluna no PostgreSQL, através da API (pasta server/).
//
// Tabelas no banco (cada aluna só acessa as próprias linhas):
//   tentativas          lesson_id, erros, data  (uma linha por lição concluída)
//   perfis              dados (JSON): avatar, roupa, acessorio, compradas,
//                       gemasGastas, som
//   respostas_detetive  nivel, ordem, alternativa, respondido_em  (quiz da aba Proteção)
//   historias_lidas     historia, lida_em
//   missoes_resgatadas  missao_id, periodo, gemas, xp
class DatabaseHelper {
  static final DatabaseHelper instancia = DatabaseHelper._();

  DatabaseHelper._();

  final _api = ApiCliente.instancia;

  // Lê o perfil (avatar, roupinhas, gemas gastas). null se ainda não existe.
  Future<Map<String, dynamic>?> buscarPerfil() async {
    final resposta = await _api.get('/perfil') as Map<String, dynamic>;
    return resposta['dados'] as Map<String, dynamic>?;
  }

  // Grava o perfil inteiro de uma vez.
  Future<void> salvarPerfil(Map<String, dynamic> dados) async {
    await _api.put('/perfil', {'dados': dados});
  }

  // Salva uma tentativa assim que a lição é concluída.
  Future<void> salvarTentativa({
    required int lessonId,
    required int erros,
  }) async {
    await _api.post('/tentativas', {
      'lesson_id': lessonId,
      'erros': erros,
      'data': DateTime.now().toIso8601String(),
    });
  }

  // Recupera todas as tentativas da aluna, da mais antiga para a mais nova.
  Future<List<Map<String, dynamic>>> buscarTentativas() async {
    final lista = await _api.get('/tentativas') as List;
    return lista.cast<Map<String, dynamic>>();
  }

  // Respostas do Detetive Virtual: nível -> alternativas escolhidas, em ordem.
  // Também devolve a hora de cada resposta (usada nas missões diárias).
  Future<(Map<int, List<int>>, List<DateTime>)> buscarRespostasDetetive() async {
    final resposta = await _api.get('/detetive') as Map<String, dynamic>;
    final porNivel = resposta['respostas'] as Map<String, dynamic>;
    final horas = (resposta['respondidas_em'] as List? ?? const [])
        .map((h) => DateTime.parse(h as String).toLocal())
        .toList();
    return (
      {
        for (final e in porNivel.entries)
          int.parse(e.key): (e.value as List).cast<int>(),
      },
      horas,
    );
  }

  Future<void> salvarRespostaDetetive(int nivel, int alternativa) async {
    await _api.post('/detetive/$nivel', {'alternativa': alternativa});
  }

  Future<void> apagarRespostasDetetive(int nivel) async {
    await _api.delete('/detetive/$nivel');
  }

  // Histórias abertas na biblioteca: (índice da história, quando foi lida).
  Future<List<(int, DateTime)>> buscarHistoriasLidas() async {
    final lista = await _api.get('/historias/lidas') as List;
    return [
      for (final l in lista.cast<Map<String, dynamic>>())
        (l['historia'] as int, DateTime.parse(l['lida_em'] as String).toLocal()),
    ];
  }

  Future<void> marcarHistoriaLida(int historia) async {
    await _api.post('/historias/$historia/lida');
  }

  // Recompensas de missões já resgatadas.
  Future<List<Map<String, dynamic>>> buscarResgates() async {
    final lista = await _api.get('/missoes') as List;
    return lista.cast<Map<String, dynamic>>();
  }

  Future<void> resgatarMissao({
    required String missao,
    required String periodo,
    required int gemas,
    required int xp,
  }) async {
    await _api.post('/missoes/resgatar', {
      'missao_id': missao,
      'periodo': periodo,
      'gemas': gemas,
      'xp': xp,
    });
  }
}
