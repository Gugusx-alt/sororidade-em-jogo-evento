import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

// Senhas guardadas com PBKDF2-HMAC-SHA256 e sal aleatório.
// Formato salvo no banco: pbkdf2_sha256$<iterações>$<sal base64>$<hash base64>
const _iteracoes = 60000;
const _tamanhoHash = 32;

final _aleatorio = Random.secure();

Uint8List bytesAleatorios(int tamanho) =>
    Uint8List.fromList(List.generate(tamanho, (_) => _aleatorio.nextInt(256)));

String gerarHashDeSenha(String senha) {
  final sal = bytesAleatorios(16);
  final hash = _pbkdf2(utf8.encode(senha), sal, _iteracoes, _tamanhoHash);
  return 'pbkdf2_sha256\$$_iteracoes\$${base64.encode(sal)}\$${base64.encode(hash)}';
}

bool conferirSenha(String senha, String salvo) {
  final partes = salvo.split('\$');
  if (partes.length != 4 || partes[0] != 'pbkdf2_sha256') return false;
  final iteracoes = int.tryParse(partes[1]);
  if (iteracoes == null) return false;
  final sal = base64.decode(partes[2]);
  final esperado = base64.decode(partes[3]);
  final calculado = _pbkdf2(
    utf8.encode(senha),
    sal,
    iteracoes,
    esperado.length,
  );
  // Comparação em tempo constante
  var diferenca = 0;
  for (var i = 0; i < esperado.length; i++) {
    diferenca |= esperado[i] ^ calculado[i];
  }
  return diferenca == 0;
}

// Token de sessão que vai para o app. No banco fica só o hash dele.
String gerarToken() =>
    base64Url.encode(bytesAleatorios(32)).replaceAll('=', '');

String hashDoToken(String token) =>
    sha256.convert(utf8.encode(token)).toString();

Uint8List _pbkdf2(List<int> senha, List<int> sal, int iteracoes, int tamanho) {
  final hmac = Hmac(sha256, senha);
  final resultado = BytesBuilder();
  var bloco = 1;
  while (resultado.length < tamanho) {
    final entrada = [
      ...sal,
      bloco >> 24 & 0xff,
      bloco >> 16 & 0xff,
      bloco >> 8 & 0xff,
      bloco & 0xff,
    ];
    var u = hmac.convert(entrada).bytes;
    final t = List<int>.from(u);
    for (var i = 1; i < iteracoes; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    resultado.add(t);
    bloco++;
  }
  return Uint8List.fromList(resultado.toBytes().sublist(0, tamanho));
}
