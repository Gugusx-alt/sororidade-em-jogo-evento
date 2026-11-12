import 'package:flutter/foundation.dart';

import '../app/autenticacao.dart';
import '../database/database_helper.dart';

// Histórias da biblioteca que a aluna já abriu (salvas no banco).
// Usado pelas missões "Leia uma história" e "Leitora dedicada".
class HistoriasLidas extends ChangeNotifier {
  HistoriasLidas._();
  static final HistoriasLidas instancia = HistoriasLidas._();

  final List<(int, DateTime)> _leituras = [];

  static bool _ehHoje(DateTime d) {
    final h = DateTime.now();
    return d.year == h.year && d.month == h.month && d.day == h.day;
  }

  // Histórias diferentes lidas desde sempre.
  int get diferentes => _leituras.map((l) => l.$1).toSet().length;

  // Histórias diferentes lidas hoje.
  int get hoje =>
      _leituras.where((l) => _ehHoje(l.$2)).map((l) => l.$1).toSet().length;

  bool lidaHoje(int historia) =>
      _leituras.any((l) => l.$1 == historia && _ehHoje(l.$2));

  // Chamado quando o leitor mostra uma história. Grava no máximo uma vez por dia.
  void registrar(int historia) {
    if (lidaHoje(historia)) return;
    _leituras.add((historia, DateTime.now()));
    notifyListeners();
    if (!Autenticacao.instancia.disponivel) return;
    DatabaseHelper.instancia.marcarHistoriaLida(historia).catchError((
      Object e,
    ) {
      debugPrint('Não foi possível salvar a leitura da história: $e');
    });
  }

  void limpar() {
    _leituras.clear();
    notifyListeners();
  }

  Future<void> carregar() async {
    limpar();
    if (!Autenticacao.instancia.disponivel) return;
    try {
      _leituras.addAll(await DatabaseHelper.instancia.buscarHistoriasLidas());
    } catch (e) {
      debugPrint('Não foi possível carregar as histórias lidas: $e');
    }
    notifyListeners();
  }
}
