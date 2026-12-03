import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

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
//   GET    /licoes                                      -> [lição criada pelo admin]
//   POST   /certificado                                 -> {codigo, emitido_em, nome}
//
// Rotas públicas (sem login):
//   GET    /videos/{id}                                 -> o vídeo (aceita Range)
//   GET    /certificados/{codigo}                       -> {nome, emitido_em}
//
// Rotas da área administrativa (só para quem tem admin = true):
//   GET    /admin/usuarias                              -> [{id, nome, email, admin, ...}]
//   POST   /admin/usuarias       {nome, email, senha, admin}
//   PATCH  /admin/usuarias/{id}  {admin?, senha?}
//   DELETE /admin/usuarias/{id}
//   POST   /admin/videos?nome=   (corpo = bytes do vídeo) -> {id}
//   POST   /admin/licoes         {titulo, tipo, conteudo, video_id, perguntas}
//   DELETE /admin/licoes/{id}
//
// Rotas fora de /auth precisam do cabeçalho "Authorization: Bearer <token>".
class Api {
  final Pool banco;

  // E-mails que sempre entram como administradores (ADMIN_EMAILS).
  final Set<String> admins;

  Api(this.banco, {this.admins = const {}});

  // Lições que já vêm no app (lib/data/quizzes.dart). As criadas pelo admin
  // usam lesson_id = 1000 + id e são somadas a estas para o certificado.
  static const licoesFixas = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
  static const deslocamentoLicao = 1000;

  // Tamanho máximo de um vídeo enviado pelo admin.
  static const maxVideo = 80 * 1024 * 1024;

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
      ..post('/missoes/resgatar', _logada(_resgatar))
      ..get('/licoes', _logada(_listarLicoes))
      ..post('/certificado', _logada(_emitirCertificado))
      ..get('/certificados/<codigo>', _verificarCertificado)
      ..get('/videos/<id>', _servirVideo)
      ..get('/admin/usuarias', _admin(_listarUsuarias))
      ..post('/admin/usuarias', _admin(_criarUsuaria))
      ..patch('/admin/usuarias/<id>', _adminComId(_alterarUsuaria))
      ..delete('/admin/usuarias/<id>', _adminComId(_excluirUsuaria))
      ..post('/admin/videos', _admin(_receberVideo))
      ..post('/admin/licoes', _admin(_criarLicao))
      ..delete('/admin/licoes/<id>', _adminComId(_excluirLicao));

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

    final usuaria = await _inserirUsuaria(nome, email, senha, admins.contains(email));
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
        'SELECT id, nome, email, admin, senha_hash FROM usuarias WHERE email = @email',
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
      Sql.named('SELECT id, nome, email, admin FROM usuarias WHERE id = @id'),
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

  // ---------- lições criadas pelo admin ----------

  Future<Response> _listarLicoes(Request req, int id) async {
    final linhas = await banco.execute(
      'SELECT id, titulo, tipo, conteudo, video_id, perguntas FROM licoes ORDER BY id',
    );
    return _json([
      for (final l in linhas)
        {
          ...l.toColumnMap(),
          'numero': deslocamentoLicao + (l.toColumnMap()['id'] as int),
        },
    ]);
  }

  Future<Response> _criarLicao(Request req, int adminId) async {
    final corpo = await _corpo(req);
    final titulo = (corpo['titulo'] as String? ?? '').trim();
    final tipo = corpo['tipo'];
    final conteudo = (corpo['conteudo'] as String? ?? '').trim();
    final videoId = corpo['video_id'];
    final perguntas = corpo['perguntas'];

    if (titulo.isEmpty) return _erro(400, 'Dê um título para a lição.');
    if (tipo != 'texto' && tipo != 'video') {
      return _erro(400, 'Escolha se a lição é de texto ou de vídeo.');
    }
    if (tipo == 'texto' && conteudo.isEmpty) {
      return _erro(400, 'Escreva o texto da lição.');
    }
    if (tipo == 'video') {
      if (videoId is! int) return _erro(400, 'Envie o vídeo da lição.');
      final existe = await banco.execute(
        Sql.named('SELECT 1 FROM videos WHERE id = @id'),
        parameters: {'id': videoId},
      );
      if (existe.isEmpty) return _erro(400, 'O vídeo não foi encontrado. Envie de novo.');
    }
    final problema = _conferirPerguntas(perguntas);
    if (problema != null) return _erro(400, problema);

    final linhas = await banco.execute(
      Sql.named(
        'INSERT INTO licoes (titulo, tipo, conteudo, video_id, perguntas) '
        'VALUES (@t, @tipo, @c, @v, @p) RETURNING id',
      ),
      parameters: {
        't': titulo,
        'tipo': tipo,
        'c': conteudo,
        'v': tipo == 'video' ? videoId : null,
        'p': TypedValue(Type.jsonb, perguntas),
      },
    );
    return _json({'id': linhas.first.toColumnMap()['id']});
  }

  // Devolve a mensagem de erro, ou null se as perguntas estão certas.
  static String? _conferirPerguntas(Object? perguntas) {
    if (perguntas is! List || perguntas.isEmpty) {
      return 'A lição precisa ter pelo menos uma pergunta.';
    }
    if (perguntas.length > 20) return 'Use no máximo 20 perguntas.';
    for (var i = 0; i < perguntas.length; i++) {
      final p = perguntas[i];
      final n = i + 1;
      if (p is! Map) return 'A pergunta $n está inválida.';
      final enunciado = p['enunciado'];
      final alternativas = p['alternativas'];
      final correta = p['respostaCorreta'];
      if (enunciado is! String || enunciado.trim().isEmpty) {
        return 'Escreva o enunciado da pergunta $n.';
      }
      if (alternativas is! List ||
          alternativas.length < 2 ||
          alternativas.length > 4 ||
          alternativas.any((a) => a is! String || a.trim().isEmpty)) {
        return 'A pergunta $n precisa de 2 a 4 alternativas preenchidas.';
      }
      if (correta is! int || correta < 0 || correta >= alternativas.length) {
        return 'Marque a alternativa certa da pergunta $n.';
      }
    }
    return null;
  }

  Future<Response> _excluirLicao(Request req, int adminId, int id) async {
    final linhas = await banco.execute(
      Sql.named('DELETE FROM licoes WHERE id = @id RETURNING video_id'),
      parameters: {'id': id},
    );
    if (linhas.isEmpty) return _erro(404, 'Lição não encontrada.');
    final videoId = linhas.first.toColumnMap()['video_id'];
    if (videoId != null) {
      await banco.execute(
        Sql.named('DELETE FROM videos WHERE id = @id'),
        parameters: {'id': videoId},
      );
    }
    return _json({'ok': true});
  }

  // ---------- vídeos ----------

  Future<Response> _receberVideo(Request req, int adminId) async {
    final tipo = (req.headers['content-type'] ?? '').split(';').first.trim();
    if (!tipo.startsWith('video/')) {
      return _erro(400, 'Escolha um arquivo de vídeo (MP4 ou WebM).');
    }
    final nome = req.url.queryParameters['nome']?.trim();

    final bytes = BytesBuilder(copy: false);
    await for (final pedaco in req.read()) {
      bytes.add(pedaco);
      if (bytes.length > maxVideo) {
        return _erro(413, 'O vídeo passa de ${maxVideo ~/ (1024 * 1024)} MB. Envie um menor.');
      }
    }
    if (bytes.isEmpty) return _erro(400, 'O arquivo está vazio.');

    final linhas = await banco.execute(
      Sql.named(
        'INSERT INTO videos (nome, tipo, dados) VALUES (@n, @t, @d) RETURNING id',
      ),
      parameters: {
        'n': (nome == null || nome.isEmpty) ? 'video' : nome,
        't': tipo,
        'd': TypedValue(Type.byteArray, bytes.takeBytes()),
      },
    );
    return _json({'id': linhas.first.toColumnMap()['id']});
  }

  // Entrega o vídeo aos pedaços (cabeçalho Range), como o navegador espera
  // para poder avançar e voltar.
  Future<Response> _servirVideo(Request req, String idTexto) async {
    final id = int.tryParse(idTexto);
    if (id == null) return Response.notFound(null);
    final info = await banco.execute(
      Sql.named('SELECT tipo, octet_length(dados) AS tamanho FROM videos WHERE id = @id'),
      parameters: {'id': id},
    );
    if (info.isEmpty) return Response.notFound(null);
    final tipo = info.first.toColumnMap()['tipo'] as String;
    final tamanho = info.first.toColumnMap()['tamanho'] as int;

    const maxPedaco = 4 * 1024 * 1024;
    var inicio = 0;
    var fim = tamanho - 1;
    var parcial = false;

    final range = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(req.headers['range'] ?? '');
    if (range != null) {
      parcial = true;
      final a = range.group(1)!;
      final b = range.group(2)!;
      if (a.isEmpty && b.isNotEmpty) {
        inicio = max(0, tamanho - int.parse(b)); // últimos N bytes
      } else {
        inicio = int.tryParse(a) ?? 0;
        if (b.isNotEmpty) fim = min(int.parse(b), tamanho - 1);
      }
      if (inicio >= tamanho || inicio > fim) {
        return Response(416, headers: {'content-range': 'bytes */$tamanho'});
      }
      fim = min(fim, inicio + maxPedaco - 1);
    }

    final dados = await banco.execute(
      Sql.named('SELECT substring(dados from @ini for @n) AS parte FROM videos WHERE id = @id'),
      parameters: {'id': id, 'ini': inicio + 1, 'n': fim - inicio + 1},
    );
    final parte = dados.first.toColumnMap()['parte'] as List<int>;

    return Response(
      parcial ? 206 : 200,
      body: parte,
      headers: {
        'content-type': tipo,
        'accept-ranges': 'bytes',
        'content-length': '${parte.length}',
        'cache-control': 'public, max-age=86400',
        if (parcial) 'content-range': 'bytes $inicio-$fim/$tamanho',
      },
    );
  }

  // ---------- certificado ----------

  Future<Response> _emitirCertificado(Request req, int id) async {
    final existente = await _certificadoDa(id);
    if (existente != null) return _json(existente);

    final extras = await banco.execute('SELECT id FROM licoes');
    final todas = {
      ...licoesFixas,
      for (final l in extras) deslocamentoLicao + (l.toColumnMap()['id'] as int),
    };
    final feitas = await banco.execute(
      Sql.named('SELECT DISTINCT lesson_id FROM tentativas WHERE usuaria_id = @id'),
      parameters: {'id': id},
    );
    final concluidas = {for (final l in feitas) l.toColumnMap()['lesson_id'] as int};
    final faltam = todas.difference(concluidas).length;
    if (faltam > 0) {
      return _erro(
        403,
        faltam == 1
            ? 'Falta 1 lição para ganhar o certificado.'
            : 'Faltam $faltam lições para ganhar o certificado.',
      );
    }

    // Tenta de novo no caso (raríssimo) de o código sorteado já existir.
    for (var tentativa = 0; tentativa < 5; tentativa++) {
      final linhas = await banco.execute(
        Sql.named(
          'INSERT INTO certificados (usuaria_id, codigo) VALUES (@id, @c) '
          'ON CONFLICT DO NOTHING RETURNING 1',
        ),
        parameters: {'id': id, 'c': _novoCodigo()},
      );
      if (linhas.isNotEmpty) break;
      final ja = await _certificadoDa(id);
      if (ja != null) return _json(ja);
    }
    return _json(await _certificadoDa(id));
  }

  Future<Map<String, dynamic>?> _certificadoDa(int id) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT c.codigo, c.emitido_em, u.nome FROM certificados c '
        'JOIN usuarias u ON u.id = c.usuaria_id WHERE c.usuaria_id = @id',
      ),
      parameters: {'id': id},
    );
    if (linhas.isEmpty) return null;
    final m = linhas.first.toColumnMap();
    return {
      'codigo': m['codigo'],
      'nome': m['nome'],
      'emitido_em': (m['emitido_em'] as DateTime).toUtc().toIso8601String(),
    };
  }

  // Qualquer pessoa pode conferir se um certificado é verdadeiro pelo código.
  Future<Response> _verificarCertificado(Request req, String codigo) async {
    final linhas = await banco.execute(
      Sql.named(
        'SELECT u.nome, c.emitido_em FROM certificados c '
        'JOIN usuarias u ON u.id = c.usuaria_id WHERE c.codigo = @c',
      ),
      parameters: {'c': codigo.trim().toUpperCase()},
    );
    if (linhas.isEmpty) return _erro(404, 'Certificado não encontrado.');
    final m = linhas.first.toColumnMap();
    return _json({
      'valido': true,
      'nome': m['nome'],
      'emitido_em': (m['emitido_em'] as DateTime).toUtc().toIso8601String(),
    });
  }

  // Código tipo "K7QM-3XPA", sem letras que se confundem (O/0, I/1).
  static String _novoCodigo() {
    const letras = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    String bloco() => List.generate(4, (_) => letras[r.nextInt(letras.length)]).join();
    return '${bloco()}-${bloco()}';
  }

  // ---------- usuárias (área administrativa) ----------

  Future<Response> _listarUsuarias(Request req, int adminId) async {
    final linhas = await banco.execute(
      'SELECT u.id, u.nome, u.email, u.admin, u.criado_em, '
      '(SELECT COUNT(DISTINCT lesson_id) FROM tentativas t WHERE t.usuaria_id = u.id) AS licoes, '
      'EXISTS (SELECT 1 FROM certificados c WHERE c.usuaria_id = u.id) AS certificado '
      'FROM usuarias u ORDER BY u.nome, u.id',
    );
    return _json([
      for (final l in linhas)
        {
          ...l.toColumnMap(),
          'criado_em': (l.toColumnMap()['criado_em'] as DateTime).toUtc().toIso8601String(),
        },
    ]);
  }

  Future<Response> _criarUsuaria(Request req, int adminId) async {
    final corpo = await _corpo(req);
    final nome = (corpo['nome'] as String? ?? '').trim();
    final email = _email(corpo['email']);
    final senha = corpo['senha'] as String? ?? '';
    final admin = corpo['admin'] == true;

    if (nome.isEmpty) return _erro(400, 'Digite o nome.');
    if (!email.contains('@')) return _erro(400, 'Esse e-mail não parece válido.');
    if (senha.length < 6) {
      return _erro(400, 'A senha precisa ter pelo menos 6 caracteres.');
    }
    final existe = await banco.execute(
      Sql.named('SELECT 1 FROM usuarias WHERE email = @email'),
      parameters: {'email': email},
    );
    if (existe.isNotEmpty) return _erro(409, 'Já existe uma conta com esse e-mail.');

    return _json(await _inserirUsuaria(nome, email, senha, admin));
  }

  Future<Response> _alterarUsuaria(Request req, int adminId, int id) async {
    final corpo = await _corpo(req);
    final admin = corpo['admin'];
    final senha = corpo['senha'];

    if (admin is bool) {
      if (id == adminId && !admin) {
        return _erro(400, 'Você não pode tirar o seu próprio acesso de administrador.');
      }
      await banco.execute(
        Sql.named('UPDATE usuarias SET admin = @a WHERE id = @id'),
        parameters: {'a': admin, 'id': id},
      );
    }
    if (senha != null) {
      if (senha is! String || senha.length < 6) {
        return _erro(400, 'A senha precisa ter pelo menos 6 caracteres.');
      }
      await banco.execute(
        Sql.named('UPDATE usuarias SET senha_hash = @h WHERE id = @id'),
        parameters: {'h': gerarHashDeSenha(senha), 'id': id},
      );
      // Quem estava logado com a senha antiga precisa entrar de novo.
      await banco.execute(
        Sql.named('DELETE FROM sessoes WHERE usuaria_id = @id'),
        parameters: {'id': id},
      );
    }
    final linhas = await banco.execute(
      Sql.named('SELECT id, nome, email, admin FROM usuarias WHERE id = @id'),
      parameters: {'id': id},
    );
    if (linhas.isEmpty) return _erro(404, 'Usuária não encontrada.');
    return _json(linhas.first.toColumnMap());
  }

  Future<Response> _excluirUsuaria(Request req, int adminId, int id) async {
    if (id == adminId) return _erro(400, 'Você não pode excluir a sua própria conta.');
    // As outras tabelas apagam junto (ON DELETE CASCADE).
    final linhas = await banco.execute(
      Sql.named('DELETE FROM usuarias WHERE id = @id RETURNING 1'),
      parameters: {'id': id},
    );
    if (linhas.isEmpty) return _erro(404, 'Usuária não encontrada.');
    return _json({'ok': true});
  }

  Future<Map<String, dynamic>> _inserirUsuaria(
    String nome,
    String email,
    String senha,
    bool admin,
  ) async {
    final linhas = await banco.execute(
      Sql.named(
        'INSERT INTO usuarias (nome, email, senha_hash, admin) '
        'VALUES (@nome, @email, @hash, @admin) RETURNING id, nome, email, admin',
      ),
      parameters: {
        'nome': nome,
        'email': email,
        'hash': gerarHashDeSenha(senha),
        'admin': admin,
      },
    );
    return linhas.first.toColumnMap();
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

  // Só deixa passar administradores.
  Handler _admin(Future<Response> Function(Request, int) rota) {
    return (Request req) async {
      final id = await _usuariaDoToken(req);
      if (id == null) return _erro(401, 'Sessão expirada. Entre de novo.');
      if (!await _ehAdmin(id)) return _erro(403, 'Só administradores podem fazer isso.');
      return rota(req, id);
    };
  }

  Function _adminComId(Future<Response> Function(Request, int, int) rota) {
    return (Request req, String alvo) async {
      final id = await _usuariaDoToken(req);
      if (id == null) return _erro(401, 'Sessão expirada. Entre de novo.');
      if (!await _ehAdmin(id)) return _erro(403, 'Só administradores podem fazer isso.');
      final n = int.tryParse(alvo);
      if (n == null) return _erro(400, 'Identificador inválido.');
      return rota(req, id, n);
    };
  }

  Future<bool> _ehAdmin(int id) async {
    final linhas = await banco.execute(
      Sql.named('SELECT admin FROM usuarias WHERE id = @id'),
      parameters: {'id': id},
    );
    return linhas.isNotEmpty && linhas.first.toColumnMap()['admin'] == true;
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
      'access-control-allow-headers': 'authorization, content-type, range',
      'access-control-expose-headers': 'content-range, accept-ranges, content-length',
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
