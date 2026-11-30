import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/pallet.dart';
import '../database/api_cliente.dart';
import 'admin_page.dart';

// Lista de contas: criar, excluir, trocar senha e dar/tirar acesso de admin.
class AdminUsuarias extends StatefulWidget {
  const AdminUsuarias({super.key});

  @override
  State<AdminUsuarias> createState() => _AdminUsuariasState();
}

class _AdminUsuariasState extends State<AdminUsuarias> {
  final _api = ApiCliente.instancia;
  late Future<List<Map<String, dynamic>>> _lista = _buscar();
  String _busca = '';

  Future<List<Map<String, dynamic>>> _buscar() async {
    final lista = await _api.get('/admin/usuarias') as List;
    return lista.cast<Map<String, dynamic>>();
  }

  Future<void> _recarregar() async {
    final nova = _buscar();
    setState(() => _lista = nova);
    await nova;
  }

  // Roda uma ação na API, mostra o resultado e atualiza a lista.
  Future<void> _executar(Future<void> Function() acao, String sucesso) async {
    try {
      await acao();
      if (!mounted) return;
      avisar(context, sucesso);
      await _recarregar();
    } catch (e) {
      if (!mounted) return;
      avisar(context, Autenticacao.mensagemDeErro(e));
    }
  }

  Future<void> _nova() async {
    final criada = await showDialog<bool>(
      context: context,
      builder: (_) => const _NovaUsuariaDialogo(),
    );
    if (criada == true && mounted) {
      avisar(context, 'Conta criada!');
      await _recarregar();
    }
  }

  Future<void> _excluir(Map<String, dynamic> u) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir ${u['nome']}?',
      mensagem: 'A conta e todo o progresso dela (lições, missões, certificado) '
          'serão apagados. Isso não pode ser desfeito.',
    );
    if (!ok) return;
    await _executar(() => _api.delete('/admin/usuarias/${u['id']}'), 'Conta excluída.');
  }

  Future<void> _alternarAdmin(Map<String, dynamic> u) async {
    final virar = u['admin'] != true;
    await _executar(
      () => _api.patch('/admin/usuarias/${u['id']}', {'admin': virar}),
      virar ? '${u['nome']} agora é administradora.' : '${u['nome']} não é mais administradora.',
    );
  }

  Future<void> _trocarSenha(Map<String, dynamic> u) async {
    final senha = await showDialog<String>(
      context: context,
      builder: (_) => _TrocarSenhaDialogo(nome: u['nome'] as String),
    );
    if (senha == null) return;
    await _executar(
      () => _api.patch('/admin/usuarias/${u['id']}', {'senha': senha}),
      'Senha trocada. Avise a nova senha para ${u['nome']}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final meuId = Autenticacao.instancia.usuario?.id;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nova,
        backgroundColor: Pallet.rosaMagenta,
        foregroundColor: Pallet.branco,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Nova conta'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _lista,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _Erro(
              mensagem: Autenticacao.mensagemDeErro(snapshot.error!),
              tentarDeNovo: _recarregar,
            );
          }
          final termo = _busca.trim().toLowerCase();
          final todas = snapshot.data!;
          final lista = termo.isEmpty
              ? todas
              : todas
                  .where((u) =>
                      (u['nome'] as String).toLowerCase().contains(termo) ||
                      (u['email'] as String).toLowerCase().contains(termo))
                  .toList();

          return RefreshIndicator(
            onRefresh: _recarregar,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar por nome ou e-mail',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Pallet.branco,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _busca = v),
                ),
                const SizedBox(height: 12),
                Text(
                  '${todas.length} ${todas.length == 1 ? 'conta' : 'contas'}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Pallet.roxoLogo),
                ),
                const SizedBox(height: 8),
                for (final u in lista) ...[
                  _item(u, ehEu: u['id'] == meuId),
                  const SizedBox(height: 8),
                ],
                if (lista.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Nenhuma conta encontrada.', textAlign: TextAlign.center),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _item(Map<String, dynamic> u, {required bool ehEu}) {
    final nome = u['nome'] as String;
    final admin = u['admin'] == true;
    final licoes = u['licoes'] as int? ?? 0;
    final certificado = u['certificado'] == true;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        leading: CircleAvatar(
          backgroundColor: admin ? Pallet.roxoAmeixa : Pallet.lavanda,
          foregroundColor: admin ? Pallet.branco : Pallet.roxoAmeixa,
          child: Text(nome.isEmpty ? '?' : nome[0].toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                ehEu ? '$nome (você)' : nome,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (admin) ...[
              const SizedBox(width: 6),
              const Icon(Icons.admin_panel_settings_rounded, size: 18, color: Pallet.roxoAmeixa),
            ],
          ],
        ),
        subtitle: Text(
          '${u['email']}\n$licoes ${licoes == 1 ? 'lição feita' : 'lições feitas'}'
          '${certificado ? ' · certificado emitido' : ''}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          tooltip: 'Opções',
          onSelected: (opcao) {
            switch (opcao) {
              case 'admin':
                _alternarAdmin(u);
              case 'senha':
                _trocarSenha(u);
              case 'excluir':
                _excluir(u);
            }
          },
          itemBuilder: (_) => [
            if (!ehEu)
              PopupMenuItem(
                value: 'admin',
                child: Text(admin ? 'Remover acesso de admin' : 'Tornar administradora'),
              ),
            const PopupMenuItem(value: 'senha', child: Text('Definir nova senha')),
            if (!ehEu)
              const PopupMenuItem(
                value: 'excluir',
                child: Text('Excluir conta', style: TextStyle(color: Pallet.rosaMagenta)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Erro extends StatelessWidget {
  final String mensagem;
  final VoidCallback tentarDeNovo;
  const _Erro({required this.mensagem, required this.tentarDeNovo});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: tentarDeNovo, child: const Text('Tentar de novo')),
          ],
        ),
      ),
    );
  }
}

class _NovaUsuariaDialogo extends StatefulWidget {
  const _NovaUsuariaDialogo();

  @override
  State<_NovaUsuariaDialogo> createState() => _NovaUsuariaDialogoState();
}

class _NovaUsuariaDialogoState extends State<_NovaUsuariaDialogo> {
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _admin = false;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await ApiCliente.instancia.post('/admin/usuarias', {
        'nome': _nome.text.trim(),
        'email': _email.text.trim(),
        'senha': _senha.text,
        'admin': _admin,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _salvando = false;
        _erro = Autenticacao.mensagemDeErro(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nova conta'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nome,
                decoration: const InputDecoration(labelText: 'Nome'),
                textCapitalization: TextCapitalization.words,
              ),
              TextField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'E-mail'),
                keyboardType: TextInputType.emailAddress,
              ),
              TextField(
                controller: _senha,
                decoration: const InputDecoration(
                  labelText: 'Senha',
                  helperText: 'Pelo menos 6 caracteres',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Administradora'),
                subtitle: const Text('Pode gerenciar contas e lições'),
                value: _admin,
                onChanged: (v) => setState(() => _admin = v),
              ),
              if (_erro != null)
                Text(_erro!, style: const TextStyle(color: Pallet.rosaMagenta, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _salvando ? null : _salvar,
          child: Text(_salvando ? 'Criando...' : 'Criar conta'),
        ),
      ],
    );
  }
}

class _TrocarSenhaDialogo extends StatefulWidget {
  final String nome;
  const _TrocarSenhaDialogo({required this.nome});

  @override
  State<_TrocarSenhaDialogo> createState() => _TrocarSenhaDialogoState();
}

class _TrocarSenhaDialogoState extends State<_TrocarSenhaDialogo> {
  final _senha = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  void _ok() {
    if (_senha.text.length < 6) {
      setState(() => _erro = 'A senha precisa ter pelo menos 6 caracteres.');
      return;
    }
    Navigator.pop(context, _senha.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Nova senha para ${widget.nome}'),
      content: TextField(
        controller: _senha,
        autofocus: true,
        decoration: InputDecoration(labelText: 'Nova senha', errorText: _erro),
        onSubmitted: (_) => _ok(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: _ok, child: const Text('Salvar')),
      ],
    );
  }
}
