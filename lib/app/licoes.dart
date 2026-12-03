import 'package:flutter/foundation.dart';

import '../data/quizzes.dart';
import '../database/api_cliente.dart';
import 'autenticacao.dart';

// Todas as lições da trilha: as 10 que vêm no app (lib/data/quizzes.dart) e,
// depois delas, as criadas pela área administrativa (tabela "licoes").
//
// Cada lição é um Map no mesmo formato de quizzes.dart. As criadas pelo admin
// têm 'numero' = 1000 + id (é o que vai para a tabela "tentativas") e
// 'extra' = true. A posição na trilha fica em 'posicao'.
class Licoes extends ChangeNotifier {
  Licoes._();
  static final Licoes instancia = Licoes._();

  static const deslocamento = 1000;

  List<Map<String, dynamic>> _extras = const [];

  late List<Map<String, dynamic>> _todas = _montar();

  List<Map<String, dynamic>> get todas => _todas;

  int get total => _todas.length;

  Map<String, dynamic>? porNumero(int numero) {
    for (final l in _todas) {
      if (l['numero'] == numero) return l;
    }
    return null;
  }

  // Posição da lição na trilha (1, 2, 3...), ou null se ela não existe mais.
  int? posicaoDe(int numero) => porNumero(numero)?['posicao'] as int?;

  // Endereço do vídeo enviado pelo admin (o servidor entrega em /videos/{id}).
  static String urlDoVideo(int id) => '${ApiCliente.urlBase}/videos/$id';

  List<Map<String, dynamic>> _montar() {
    final lista = <Map<String, dynamic>>[
      ...quizzes,
      for (final e in _extras)
        {
          'numero': e['numero'],
          'id': e['id'],
          'extra': true,
          'tituloOriginal': e['titulo'],
          'tipoApresentacao': e['tipo'],
          'conteudo': (e['conteudo'] as String? ?? '').trim().isEmpty ? null : e['conteudo'],
          'video': e['video_id'] == null ? null : urlDoVideo(e['video_id'] as int),
          'perguntas': e['perguntas'],
        },
    ];
    return [
      for (var i = 0; i < lista.length; i++)
        {
          ...lista[i],
          'posicao': i + 1,
          if (lista[i]['extra'] == true)
            'titulo': 'Lição ${i + 1} — ${lista[i]['tituloOriginal']}',
        },
    ];
  }

  // Busca as lições criadas pelo admin. Sem internet, a trilha fica só com as
  // lições do app.
  Future<void> carregar() async {
    if (!Autenticacao.instancia.disponivel) return;
    try {
      final lista = await ApiCliente.instancia
          .get('/licoes')
          .timeout(const Duration(seconds: 10)) as List;
      _extras = lista.cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Não foi possível carregar as lições extras: $e');
      _extras = const [];
    }
    _todas = _montar();
    notifyListeners();
  }

  void limpar() {
    _extras = const [];
    _todas = _montar();
    notifyListeners();
  }
}
