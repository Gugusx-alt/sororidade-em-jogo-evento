import 'package:flutter/foundation.dart';

import '../app/autenticacao.dart';
import '../database/database_helper.dart';
import 'dados.dart';

// Respostas do quiz Detetive Virtual, salvas no PostgreSQL da versão do evento.
// Cada acerto vale uma estrela (33 no total), como no site original.
class ProgressoDetetive extends ChangeNotifier {
  ProgressoDetetive._();
  static final ProgressoDetetive instancia = ProgressoDetetive._();

  // respostas[nivel][missao] = alternativa escolhida
  final List<List<int>> _respostas =
      List.generate(niveisDetetive.length, (_) => <int>[]);

  // Hora de cada resposta dada (para a missão diária do Detetive).
  final List<DateTime> _horas = [];

  int get respostasHoje {
    final h = DateTime.now();
    return _horas.where((d) => d.year == h.year && d.month == h.month && d.day == h.day).length;
  }

  List<int> respostasDo(int nivel) => List.unmodifiable(_respostas[nivel]);

  int respondidas(int nivel) => _respostas[nivel].length;

  bool concluido(int nivel) =>
      _respostas[nivel].length == niveisDetetive[nivel].perguntas.length;

  bool get tudoConcluido =>
      List.generate(niveisDetetive.length, concluido).every((c) => c);

  int estrelasDo(int nivel) {
    final ids = niveisDetetive[nivel].perguntas;
    var total = 0;
    for (var i = 0; i < _respostas[nivel].length; i++) {
      if (_respostas[nivel][i] == perguntasDetetive[ids[i]].correta) total++;
    }
    return total;
  }

  int get totalEstrelas {
    var total = 0;
    for (var n = 0; n < niveisDetetive.length; n++) {
      total += estrelasDo(n);
    }
    return total;
  }

  int get totalRespondidas =>
      _respostas.fold(0, (soma, lista) => soma + lista.length);

  void responder(int nivel, int alternativa) {
    _respostas[nivel].add(alternativa);
    _horas.add(DateTime.now());
    notifyListeners();
    _salvar(() => DatabaseHelper.instancia.salvarRespostaDetetive(nivel, alternativa));
  }

  void refazer(int nivel) {
    _respostas[nivel].clear();
    notifyListeners();
    _salvar(() => DatabaseHelper.instancia.apagarRespostasDetetive(nivel));
  }

  // Apaga as respostas da memória (quando a aluna sai da conta).
  void limpar() {
    for (final lista in _respostas) {
      lista.clear();
    }
    _horas.clear();
    notifyListeners();
  }

  // Carrega as respostas da aluna logada. Sem conexão, começa do zero.
  Future<void> carregar() async {
    limpar();
    if (!Autenticacao.instancia.disponivel) return;
    try {
      final (salvas, horas) = await DatabaseHelper.instancia.buscarRespostasDetetive();
      _horas.addAll(horas);
      for (final e in salvas.entries) {
        if (e.key >= _respostas.length) continue;
        final limite = niveisDetetive[e.key].perguntas.length;
        _respostas[e.key].addAll(e.value.take(limite));
      }
    } catch (e) {
      debugPrint('Não foi possível carregar o Detetive Virtual: $e');
    }
    notifyListeners();
  }

  void _salvar(Future<void> Function() acao) {
    if (!Autenticacao.instancia.disponivel) return;
    acao().catchError((Object e) {
      debugPrint('Não foi possível salvar o Detetive Virtual: $e');
    });
  }

  // Primeiro nível que ainda tem missões, ou -1 se todos acabaram
  int get proximoNivel =>
      List.generate(niveisDetetive.length, (i) => i)
          .firstWhere((i) => !concluido(i), orElse: () => -1);
}
