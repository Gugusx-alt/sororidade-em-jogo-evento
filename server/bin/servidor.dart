import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_static/shelf_static.dart';
import 'package:sororidade_servidor/api.dart';
import 'package:sororidade_servidor/banco.dart';

// Sobe a API da versão do evento. As rotas ficam em /api.
//
// Variáveis de ambiente:
//   DATABASE_URL  endereço do PostgreSQL
//                 (padrão: postgresql://sororidade@localhost:5433/sororidade?sslmode=disable)
//   PORT          porta (padrão: 8787)
//   ADMIN_EMAILS  e-mails (separados por vírgula) que viram administradores.
//                 A conta pode ser criada antes ou depois, pelo cadastro.
//   WEB_DIR       pasta do `flutter build web`. Se definida, o mesmo servidor
//                 entrega o site, e o app conversa com a API na mesma origem.
Future<void> main() async {
  final env = Platform.environment;
  final url = env['DATABASE_URL'] ??
      'postgresql://sororidade@localhost:5433/sororidade?sslmode=disable';
  final porta = int.tryParse(env['PORT'] ?? '') ?? 8787;
  final pastaWeb = env['WEB_DIR'];

  final admins = (env['ADMIN_EMAILS'] ?? '')
      .split(',')
      .map((e) => e.trim().toLowerCase())
      .where((e) => e.isNotEmpty)
      .toSet();

  final banco = await abrirBanco(_limparUrl(url), admins: admins);
  final raiz = Router()..mount('/api/', Api(banco, admins: admins).handler);

  if (pastaWeb != null && pastaWeb.isNotEmpty) {
    if (!Directory(pastaWeb).existsSync()) {
      stderr.writeln('WEB_DIR não existe: $pastaWeb');
      exit(1);
    }
    final site = createStaticHandler(pastaWeb, defaultDocument: 'index.html');
    raiz.all('/<arquivo|.*>', (Request req) async {
      final resp = await site(req);
      return _revalidar(req.url.path) ? resp.change(headers: _semCache) : resp;
    });
  }

  final handler =
      const Pipeline().addMiddleware(logRequests()).addHandler(raiz.call);

  final servidor = await io.serve(handler, InternetAddress.anyIPv4, porta);
  print('Sororidade em Jogo em http://localhost:${servidor.port}'
      '${pastaWeb != null ? ' (site + API em /api)' : ' (só API, em /api)'}');
}

// Fora das pastas de imagens/vídeos e do canvaskit, os arquivos do Flutter
// web têm sempre o mesmo nome (main.dart.js, index.html...). Pedimos para o
// navegador conferir a cada visita (responde 304 se não mudou), senão ele
// continua abrindo a versão antiga depois de um novo deploy.
const _semCache = {'cache-control': 'no-cache'};
bool _revalidar(String caminho) =>
    !caminho.startsWith('assets/') && !caminho.startsWith('canvaskit/');

// Provedores como Neon e Supabase colocam na URL parâmetros que o pacote
// postgres não conhece (e recusa). Tiramos esses antes de conectar.
String _limparUrl(String url) {
  final uri = Uri.parse(url);
  const ignorados = {'channel_binding', 'pgbouncer', 'connect_timeout'};
  final params = Map.of(uri.queryParameters)
    ..removeWhere((k, _) => ignorados.contains(k));
  final base = url.split('?').first;
  return params.isEmpty ? base : '$base?${Uri(queryParameters: params).query}';
}
