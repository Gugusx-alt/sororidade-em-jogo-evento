import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'senha.dart';

// Rotas da API. Todas falam JSON.
//
//   POST   /auth/cadastro        {nome, email, senha}   -> {token, usuaria}
//   POST   /auth/entrar          {email, senha}         -> {token, usuaria}
//   POST   /auth/sair
//   GET    /eu                                          -> usuaria
//   PATCH  /eu                   {nome}                 -> usuaria
//   POST   /eu/senha             {atual, nova}
//   GET    /perfil                                      -> {dados}
//   PUT    /perfil               {dados}
//   GET    /tentativas                                  -> [{lesson_id, erros, data}]
//   POST   /tentativas           {lesson_id, erros, data}
//   GET    /detetive                                    -> {respostas: [[...], ...]}
//   POST   /detetive/{nivel}     {alternativa}
//   DELETE /detetive/{nivel}
//   GET    /historias/lidas                             -> [{historia, lida_em}]
//   POST   /historias/{n}/lida
//   GET    /missoes                                     -> [{missao_id, periodo, gemas, xp}]
//   POST   /missoes/resgatar     {missao_id, periodo, gemas, xp}
//
// Rotas fora de /auth precisam do cabeçalho "Authorization: Bearer <token>".
class Api {
  final Pool banco;
  Api(this.banco);

  Handler get handler {
    final r = Router()
      ..get('/saude', (Request _) => _json({'ok': true}))
      ..post('/auth/cadastro', _cadastro)
      ..post('/auth/entrar', _entrar)
      ..post('/auth/sair', _logada(_sair))
      ..get('/eu', _logada(_eu))
      ..patch('/eu', _logada(_mudarNome))
      ..post('/eu/senha', _logada(_mudarSenha))
      ..get('/perfil', _logada(_buscarPerfil))
      ..put('/perfil', _logada(_salvarPerfil))
      ..get('/tentativas', _logada(_buscarTentativas))
      ..post('/tentativas', _logada(_salvarTentativa))
      ..get('/detetive', _logada(_buscarDetetive))
      ..post('/detetive/<nivel>', _logadaNivel(_responderDetetive))
      ..delete('/detetive/<nivel>', _logadaNivel(_refazerDetetive))
      ..get('/historias/lidas', _logada(_buscarLidas))
      ..post('/historias/<nivel>/lida', _logadaNivel(_marcarLida))
      ..get('/missoes', _logada(_buscarResgates))
      ..post('/missoes/resgatar', _logada(_resgatar));

    return const Pipeline()
        .addMiddleware(_cors())
        .addMiddleware(_erros())
        .addHandler(r.call);
  }

  // ---------- autenticação ----------

  Future<Response> _cadastro(Request req) async {
    final corpo = await _corpo(req);
    final nome = (corpo['nome'] as String? ?? '').trim();
    final email = _email(corpo['email']);
    final senha = corpo['senha'] as String? ?? '';

    if (nome.isEmpty) return _erro(400, 'Digite seu nome.');
    if (!email.contains('@'))
      return _erro(400, 'Esse e-mail não parece válido.');
    if (senha.length < 6)
      return _erro(400, 'A senha precisa ter pelo menos 6 caracteres.');

    final existe = await banco.execute(
      Sql.named('SELECT 1 FROM usuarias WHERE email = @email'),
      parameters: {'email': email},
    );
    if (existe.isNotEmpty) {
      return _erro(409, 'Já existe uma conta com esse e-mail. Tente entrar.');
    }

    final linhas = await banco.execute(
      Sql.named(
        'INSERT INTO usuarias (nome, email, senha_hash) VALUES (@nome, @email, @hash) '
        'RETURNING id, nome, email',
      ),
      parameters: {
        'nome': nome,
        'email': email,
        'hash': gerarHashDeSenha(senha),
      },
    );
    final usuaria = linhas.first.toColumnMap();
    return _json({
      'token': await _novaSessao(usuaria['id'] as int),
      'usuaria': usuaria,
    });
  }

  Future<Response> _entrar(Request req) async {
    final corpo = await _corpo(req);
    final email = _email(corpo['email']);
    final senha = corpo['senha'] as String? ?? '';

    final linhas = await banco.execute(
      Sql.named(
        'SELECT id, nome, email, senha_hash FROM usuarias WHERE email = @email',
      ),
      parameters: {'email': email},
    );
    if (linhas.isEmpty ||
        !conferirSenha(
          senha,
          linhas.first.toColumnMap()['senha_hash'] as String,
        )) {
      return _erro(401, 'E-mail ou senha incorretos.');
    }
    final usuaria = linhas.first.toColumnMap()..remove('senha_hash');
    return _json({
      'token': await _novaSessao(usuaria['id'] as int),
      'usuaria': usuaria,
    });
  }

  Future<String> _novaSessao(int usuariaId) async {
    final token = gerarToken();
    await banco.execute(
      Sql.named('INSERT INTO sessoes (token_hash, usuaria_id) VALUES (@t, @u)'),
      parameters: {'t': hashDoToken(token), 'u': usuariaId},
    );
    return token;
  }

  Future<Response> _sair(Request req, int id) async {
    await banco.execute(
      Sql.named('DELETE FROM sessoes WHERE token_hash = @t'),
      parameters: {'t': hashDoToken(_token(req)!)},
    );
    return _json({'ok': true});
  }

  Future<Response> _eu(Request req, int id) async => _json(await _usuaria(id));

  Future<Response> _mudarNome(Request req, int id) async {
    final nome = ((await _corpo(req))['nome'] as String? ?? '').trim();
    if (nome.length < 2) return _erro(400, 'Escreva pelo menos 2 letras.');
    await banco.execute(
      Sql.named('UPDATE usuarias SET nome = @nome WHERE id = @id'),
      parameters: {'nome': nome, 'id': id},
    );
    return _json(await _usuaria(id));
  }

  Future<Response> _mudarSenha(Request req, int id) async {
    final corpo = await _corpo(req);
    final atual = corpo['atual'] as String? ?? '';
    final nova = corpo['nova'] as String? ?? '';
    if (nova.length < 6)
      return _erro(400, 'A senha precisa ter pelo menos 6 caracteres.');

    final linhas = await banco.execute(
      Sql.named('SELECT senha_hash FROM usuarias WHERE id = @id'),
      parameters: {'id': id},
    );
    if (!conferirSenha(
      atual,
      linhas.first.toColumnMap()['senha_hash'] as String,
    )) {
      return _erro(401, 'A senha atual está incorreta.');
    }
    await banco.execute(
      Sql.named('UPDATE usuarias SET senha_hash = @h WHERE id = @id'),
      parameters: {'h': gerarHashDeSenha(nova), 'id': id},
    );
    // Encerra as outras sessões, mantendo a atual.
    await banco.execute(
      Sql.named(
        'DELETE FROM sessoes WHERE usuaria_id = @id AND token_hash <> @t',
      ),
      parameters: {'id': id, 't': hashDoToken(_token(req)!)},
    );
    return _json({'ok': true});
  }

  Future<Map<String, dynamic>> _usuaria(int id) async {
    final linhas = await banco.execute(
      Sql.named('SELECT id, nome, email FROM usuarias WHERE id = @id'),
      parameters: {'id': id},
    );
    return linhas.first.toColumnMap();
  }

  // ---------- perfil e trilha ----------

  Future<Response> _buscarPerfil(Request req, int id) async {
    final linhas = await banco.execute(
      Sql.named('SELECT dados FROM perfis WHERE usuaria_id = @id'),
      parameters: {'id': id},
    );
    return _json({
      'dados': linhas.isEmpty ? null : linhas.first.toColumnMap()['dados'],
    });
  }

  Future<Response> _salvarPerfil(Request req, int id) async {
    final dados = (await _corpo(req))['dados'];
    if (dados is! Map) return _erro(400, 'Perfil inválido.');
    await banco.execute(
      Sql.named(
        'INSERT INTO perfis (usuaria_id, dados) VALUES (@id, @dados) '
        'ON CONFLICT (usuaria_id) DO UPDATE SET dados = EXCLUDED.dados, atualizado_em = now()',
      ),
      parameters: {'id': id, 'dados': TypedValue(Type.jsonb, dados)},
    );
    return _json({'ok': true});
  }

  Future<Response> _buscarTentativas(Request req, int id) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT lesson_id, erros, data FROM tentativas WHERE usuaria_id = @id ORDER BY data, id',
      ),
      parameters: {'id': id},
    );
    return _json([for (final l in linhas) l.toColumnMap()]);
  }

  Future<Response> _salvarTentativa(Request req, int id) async {
    final corpo = await _corpo(req);
    final licao = corpo['lesson_id'];
    final erros = corpo['erros'];
    final data = corpo['data'] as String? ?? DateTime.now().toIso8601String();
    if (licao is! int || erros is! int || DateTime.tryParse(data) == null) {
      return _erro(400, 'Tentativa inválida.');
    }
    await banco.execute(
      Sql.named(
        'INSERT INTO tentativas (usuaria_id, lesson_id, erros, data) VALUES (@id, @l, @e, @d)',
      ),
      parameters: {'id': id, 'l': licao, 'e': erros, 'd': data},
    );
    return _json({'ok': true});
  }

  // ---------- Detetive Virtual ----------

  Future<Response> _buscarDetetive(Request req, int id) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT nivel, alternativa, respondido_em FROM respostas_detetive '
        'WHERE usuaria_id = @id ORDER BY nivel, ordem',
      ),
      parameters: {'id': id},
    );
    final porNivel = <int, List<int>>{};
    final horas = <String>[];
    for (final l in linhas) {
      final m = l.toColumnMap();
      porNivel
          .putIfAbsent(m['nivel'] as int, () => [])
          .add(m['alternativa'] as int);
      horas.add((m['respondido_em'] as DateTime).toUtc().toIso8601String());
    }
    return _json({
      'respostas': {for (final e in porNivel.entries) '${e.key}': e.value},
      'respondidas_em': horas,
    });
  }

  Future<Response> _responderDetetive(Request req, int id, int nivel) async {
    final alternativa = (await _corpo(req))['alternativa'];
    if (alternativa is! int) return _erro(400, 'Resposta inválida.');
    await banco.execute(
      Sql.named(
        'INSERT INTO respostas_detetive (usuaria_id, nivel, ordem, alternativa) '
        'SELECT @id, @n, COALESCE(MAX(ordem) + 1, 0), @a FROM respostas_detetive '
        'WHERE usuaria_id = @id AND nivel = @n',
      ),
      parameters: {'id': id, 'n': nivel, 'a': alternativa},
    );
    return _json({'ok': true});
  }

  Future<Response> _refazerDetetive(Request req, int id, int nivel) async {
    await banco.execute(
      Sql.named(
        'DELETE FROM respostas_detetive WHERE usuaria_id = @id AND nivel = @n',
      ),
      parameters: {'id': id, 'n': nivel},
    );
    return _json({'ok': true});
  }

  // ---------- histórias lidas ----------

  Future<Response> _buscarLidas(Request req, int id) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT historia, lida_em FROM historias_lidas WHERE usuaria_id = @id ORDER BY id',
      ),
      parameters: {'id': id},
    );
    return _json([
      for (final l in linhas)
        {
          'historia': l.toColumnMap()['historia'],
          'lida_em': (l.toColumnMap()['lida_em'] as DateTime)
              .toUtc()
              .toIso8601String(),
        },
    ]);
  }

  Future<Response> _marcarLida(Request req, int id, int historia) async {
    await banco.execute(
      Sql.named(
        'INSERT INTO historias_lidas (usuaria_id, historia) VALUES (@id, @h)',
      ),
      parameters: {'id': id, 'h': historia},
    );
    return _json({'ok': true});
  }

  // ---------- missões ----------

  Future<Response> _buscarResgates(Request req, int id) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT missao_id, periodo, gemas, xp FROM missoes_resgatadas '
        'WHERE usuaria_id = @id ORDER BY resgatado_em',
      ),
      parameters: {'id': id},
    );
    return _json([for (final l in linhas) l.toColumnMap()]);
  }

  Future<Response> _resgatar(Request req, int id) async {
    final corpo = await _corpo(req);
    final missao = corpo['missao_id'];
    final periodo = corpo['periodo'];
    final gemas = corpo['gemas'];
    final xp = corpo['xp'];
    if (missao is! String ||
        missao.isEmpty ||
        periodo is! String ||
        periodo.isEmpty ||
        gemas is! int ||
        xp is! int ||
        gemas < 0 ||
        gemas > 500 ||
        xp < 0 ||
        xp > 1000) {
      return _erro(400, 'Missão inválida.');
    }
    final linhas = await banco.execute(
      Sql.named(
        'INSERT INTO missoes_resgatadas (usuaria_id, missao_id, periodo, gemas, xp) '
        'VALUES (@id, @m, @p, @g, @x) ON CONFLICT DO NOTHING RETURNING 1',
      ),
      parameters: {'id': id, 'm': missao, 'p': periodo, 'g': gemas, 'x': xp},
    );
    if (linhas.isEmpty) return _erro(409, 'Essa recompensa já foi resgatada.');
    return _json({'ok': true});
  }

  // ---------- utilidades ----------

  // Só deixa passar quem mandou um token de sessão válido.
  Handler _logada(Future<Response> Function(Request, int) rota) {
    return (Request req) async {
      final id = await _usuariaDoToken(req);
      if (id == null) return _erro(401, 'Sessão expirada. Entre de novo.');
      return rota(req, id);
    };
  }

  Function _logadaNivel(Future<Response> Function(Request, int, int) rota) {
    return (Request req, String nivel) async {
      final id = await _usuariaDoToken(req);
      if (id == null) return _erro(401, 'Sessão expirada. Entre de novo.');
      final n = int.tryParse(nivel);
      if (n == null || n < 0) return _erro(400, 'Nível inválido.');
      return rota(req, id, n);
    };
  }

  Future<int?> _usuariaDoToken(Request req) async {
    final token = _token(req);
    if (token == null) return null;
    final linhas = await banco.execute(
      Sql.named('SELECT usuaria_id FROM sessoes WHERE token_hash = @t'),
      parameters: {'t': hashDoToken(token)},
    );
    return linhas.isEmpty
        ? null
        : linhas.first.toColumnMap()['usuaria_id'] as int;
  }

  String? _token(Request req) {
    final cabecalho = req.headers['authorization'];
    if (cabecalho == null || !cabecalho.startsWith('Bearer ')) return null;
    return cabecalho.substring(7).trim();
  }

  static String _email(Object? valor) =>
      (valor as String? ?? '').trim().toLowerCase();

  static Future<Map<String, dynamic>> _corpo(Request req) async {
    try {
      final dados = jsonDecode(await req.readAsString());
      return dados is Map<String, dynamic> ? dados : {};
    } on FormatException {
      return {};
    }
  }

  static Response _json(Object? dados, {int status = 200}) => Response(
    status,
    body: jsonEncode(dados),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  static Response _erro(int status, String mensagem) =>
      _json({'erro': mensagem}, status: status);

  // O app web roda em outra porta, então o navegador precisa de CORS.
  static Middleware _cors() {
    const cabecalhos = {
      'access-control-allow-origin': '*',
      'access-control-allow-methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
      'access-control-allow-headers': 'authorization, content-type',
    };
    return (inner) => (req) async {
      if (req.method == 'OPTIONS')
        return Response.ok(null, headers: cabecalhos);
      final resp = await inner(req);
      return resp.change(headers: cabecalhos);
    };
  }

  static Middleware _erros() {
    return (inner) => (req) async {
      try {
        return await inner(req);
      } catch (e, pilha) {
        print('Erro em ${req.method} ${req.requestedUri.path}: $e\n$pilha');
        return _erro(500, 'Erro no servidor. Tente de novo.');
      }
    };
  }
}
