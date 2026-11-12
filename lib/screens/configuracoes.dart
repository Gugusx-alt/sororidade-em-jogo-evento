import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/pallet.dart';
import '../app/perfil_aluna.dart';

class Configuracoes extends StatelessWidget {
  const Configuracoes({super.key});

  Future<void> _trocarSenha(BuildContext context) async {
    final mudou = await showDialog<bool>(
      context: context,
      builder: (_) => const _TrocarSenha(),
    );
    if (mudou != true || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        backgroundColor: Pallet.verdeAgua,
        content: Text('Senha alterada!'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final perfil = PerfilAluna.instancia;
    final auth = Autenticacao.instancia;

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListenableBuilder(
        listenable: perfil,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _titulo('Jogo'),
            Card(
              child: SwitchListTile(
                secondary: Icon(
                  perfil.som ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: Pallet.rosaMagenta,
                ),
                title: const Text(
                  'Efeitos sonoros',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Sons de acerto e erro nas perguntas'),
                value: perfil.som,
                activeThumbColor: Pallet.rosaMagenta,
                onChanged: perfil.mudarSom,
              ),
            ),
            if (auth.disponivel && auth.usuario != null) ...[
              const SizedBox(height: 24),
              _titulo('Conta'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.email_rounded, color: Pallet.rosaMagenta),
                      title: const Text('E-mail', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(auth.usuario!.email),
                    ),
                    ...[
                      const Divider(height: 1, color: Pallet.lavanda),
                      ListTile(
                        leading: const Icon(Icons.lock_reset_rounded, color: Pallet.rosaMagenta),
                        title: const Text(
                          'Trocar senha',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Digite a senha atual e a nova'),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Pallet.roxoLogo),
                        onTap: () => _trocarSenha(context),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _titulo(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Pallet.roxoAmeixa,
        ),
      ),
    );
  }
}

class _TrocarSenha extends StatefulWidget {
  const _TrocarSenha();

  @override
  State<_TrocarSenha> createState() => _TrocarSenhaState();
}

class _TrocarSenhaState extends State<_TrocarSenha> {
  final _form = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await Autenticacao.instancia.mudarSenha(_atual.text, _nova.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = Autenticacao.mensagemDeErro(e);
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Trocar senha'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _atual,
              obscureText: true,
              enabled: !_salvando,
              decoration: const InputDecoration(labelText: 'Senha atual'),
              validator: (v) => (v == null || v.isEmpty) ? 'Digite a senha atual' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nova,
              obscureText: true,
              enabled: !_salvando,
              decoration: const InputDecoration(labelText: 'Nova senha'),
              validator: (v) => (v == null || v.length < 6)
                  ? 'A senha precisa ter pelo menos 6 caracteres'
                  : null,
            ),
            if (_erro != null) ...[
              const SizedBox(height: 12),
              Text(
                _erro!,
                style: const TextStyle(color: Pallet.rosaMagenta, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: _salvando ? null : _salvar,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
