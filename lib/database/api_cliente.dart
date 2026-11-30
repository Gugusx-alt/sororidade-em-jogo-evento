import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// Conversa com a API da versão do evento (pasta server/), que guarda tudo no
// PostgreSQL. O endereço pode ser trocado na hora de rodar:
//   flutter run --dart-define=API_URL=http://192.168.0.10:8787/api
// Na versão hospedada o site é compilado com API_URL=/api, ou seja, a API fica
// no mesmo endereço do site.
class ApiCliente {
  ApiCliente._();
  static final ApiCliente instancia = ApiCliente._();

  static const _urlDefinida = String.fromEnvironment('API_URL');

  // No emulador Android, "localhost" é o próprio emulador; 10.0.2.2 é o computador.
  static String get urlBase {
    if (_urlDefinida.startsWith('/')) return '${Uri.base.origin}$_urlDefinida';
    if (_urlDefinida.isNotEmpty) return _urlDefinida;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8787/api';
    }
    return 'http://localhost:8787/api';
  }

  static const _tempoLimite = Duration(seconds: 12);

  final _cliente = http.Client();

  // Token da sessão da aluna logada (definido pela Autenticacao).
  String? token;

  // Chamado quando o servidor diz que a sessão não vale mais.
  VoidCallback? aoExpirarSessao;

  Future<dynamic> get(String caminho) => _enviar('GET', caminho);
  Future<dynamic> post(String caminho, [Object? corpo]) => _enviar('POST', caminho, corpo);
  Future<dynamic> put(String caminho, Object? corpo) => _enviar('PUT', caminho, corpo);
  Future<dynamic> patch(String caminho, Object? corpo) => _enviar('PATCH', caminho, corpo);
  Future<dynamic> delete(String caminho) => _enviar('DELETE', caminho);

  // Envia um arquivo (vídeo) como corpo do pedido. Pode demorar bastante.
  Future<dynamic> enviarArquivo(String caminho, Uint8List bytes, String tipo) =>
      _enviar('POST', caminho, null, (bytes, tipo));

  Future<dynamic> _enviar(
    String metodo,
    String caminho, [
    Object? corpo,
    (Uint8List, String)? arquivo,
  ]) async {
    final pedido = http.Request(metodo, Uri.parse('$urlBase$caminho'));
    pedido.headers['content-type'] = arquivo?.$2 ?? 'application/json';
    if (token != null) pedido.headers['authorization'] = 'Bearer $token';
    if (corpo != null) pedido.body = jsonEncode(corpo);
    if (arquivo != null) pedido.bodyBytes = arquivo.$1;

    final http.Response resposta;
    try {
      resposta = await http.Response.fromStream(
        await _cliente
            .send(pedido)
            .timeout(arquivo == null ? _tempoLimite : const Duration(minutes: 10)),
      );
    } on TimeoutException {
      throw const ErroApi.semConexao();
    } on http.ClientException {
      throw const ErroApi.semConexao();
    }

    final dados = resposta.body.isEmpty ? null : jsonDecode(utf8.decode(resposta.bodyBytes));
    if (resposta.statusCode >= 200 && resposta.statusCode < 300) return dados;

    if (resposta.statusCode == 401 && token != null && !caminho.startsWith('/auth/')) {
      aoExpirarSessao?.call();
    }
    final mensagem = dados is Map ? dados['erro'] as String? : null;
    throw ErroApi(mensagem ?? 'Algo deu errado. Tente de novo.', status: resposta.statusCode);
  }
}

class ErroApi implements Exception {
  final String mensagem;
  final int? status;
  const ErroApi(this.mensagem, {this.status});
  const ErroApi.semConexao()
      : mensagem = 'Sem conexão com o servidor. Confira a internet e tente de novo.',
        status = null;

  bool get semConexao => status == null;

  @override
  String toString() => 'ErroApi($status): $mensagem';
}
