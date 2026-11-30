import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/api_cliente.dart';

// Conta da aluna nesta versão do evento.
class Usuaria {
  final int id;
  final String nome;
  final String email;
  // Pode abrir a área administrativa (usuárias e lições).
  final bool admin;
  const Usuaria({
    required this.id,
    required this.nome,
    required this.email,
    this.admin = false,
  });

  factory Usuaria.deJson(Map<String, dynamic> json) => Usuaria(
        id: json['id'] as int,
        nome: json['nome'] as String? ?? '',
        email: json['email'] as String? ?? '',
        admin: json['admin'] == true,
      );

  Map<String, dynamic> paraJson() =>
      {'id': id, 'nome': nome, 'email': email, 'admin': admin};
}

// Login da aluna por e-mail e senha, pela API própria (PostgreSQL).
// Esta versão não usa o Firebase, para não misturar contas com o app original.
class Autenticacao extends ChangeNotifier {
  Autenticacao._();

  static final Autenticacao instancia = Autenticacao._();

  static const _chaveToken = 'sessao_token';
  static const _chaveUsuaria = 'sessao_usuaria';

  final _api = ApiCliente.instancia;

  bool _disponivel = false;
  Usuaria? _usuario;

  // false nos testes (iniciar() não é chamado): o app abre direto, sem login
  // e sem salvar o progresso.
  bool get disponivel => _disponivel;

  Usuaria? get usuario => _usuario;

  // Recupera a sessão salva no aparelho. Chamado uma vez, no main().
  Future<void> iniciar() async {
    _disponivel = true;
    _api.aoExpirarSessao = _encerrarLocal;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_chaveToken);
    final salva = prefs.getString(_chaveUsuaria);
    if (token == null || salva == null) return;

    _api.token = token;
    _usuario = Usuaria.deJson(jsonDecode(salva) as Map<String, dynamic>);

    // Confere se a sessão ainda vale; sem internet, segue com a salva.
    try {
      final dados = await _api.get('/eu');
      await _guardar(token, Usuaria.deJson(dados as Map<String, dynamic>));
    } on ErroApi catch (e) {
      if (!e.semConexao) await _encerrarLocal();
    }
  }

  Future<void> entrar(String email, String senha) async {
    final dados = await _api.post('/auth/entrar', {'email': email.trim(), 'senha': senha});
    await _aposLogin(dados as Map<String, dynamic>);
  }

  Future<void> cadastrar(String nome, String email, String senha) async {
    final dados = await _api.post(
      '/auth/cadastro',
      {'nome': nome.trim(), 'email': email.trim(), 'senha': senha},
    );
    await _aposLogin(dados as Map<String, dynamic>);
  }

  Future<void> _aposLogin(Map<String, dynamic> dados) async {
    await _guardar(
      dados['token'] as String,
      Usuaria.deJson(dados['usuaria'] as Map<String, dynamic>),
    );
  }

  // Troca o nome que aparece no perfil.
  Future<void> mudarNome(String nome) async {
    final dados = await _api.patch('/eu', {'nome': nome.trim()});
    await _guardar(_api.token!, Usuaria.deJson(dados as Map<String, dynamic>));
  }

  Future<void> mudarSenha(String atual, String nova) async {
    await _api.post('/eu/senha', {'atual': atual, 'nova': nova});
  }

  Future<void> sair() async {
    try {
      await _api.post('/auth/sair');
    } catch (e) {
      debugPrint('Não foi possível encerrar a sessão no servidor: $e');
    }
    await _encerrarLocal();
  }

  Future<void> _guardar(String token, Usuaria usuaria) async {
    _api.token = token;
    _usuario = usuaria;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveToken, token);
    await prefs.setString(_chaveUsuaria, jsonEncode(usuaria.paraJson()));
    notifyListeners();
  }

  Future<void> _encerrarLocal() async {
    _api.token = null;
    _usuario = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chaveToken);
    await prefs.remove(_chaveUsuaria);
    notifyListeners();
  }

  // Mensagem que a aluna entende para qualquer erro de login ou conta.
  static String mensagemDeErro(Object erro) {
    if (erro is ErroApi) return erro.mensagem;
    return 'Algo deu errado. Tente de novo.';
  }
}
