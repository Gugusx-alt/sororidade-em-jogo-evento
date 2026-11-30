import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/licoes.dart';
import '../app/pallet.dart';
import '../database/api_cliente.dart';
import '../widgets/comum.dart';
import 'admin_page.dart';
import 'nova_licao.dart';

// Lições da trilha. As que vêm no app não podem ser excluídas;
// as criadas aqui podem.
class AdminLicoes extends StatefulWidget {
  const AdminLicoes({super.key});

  @override
  State<AdminLicoes> createState() => _AdminLicoesState();
}

class _AdminLicoesState extends State<AdminLicoes> {
  bool _ocupado = false;

  Future<void> _nova() async {
    final criada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NovaLicao()),
    );
    if (criada == true && mounted) {
      avisar(context, 'Lição criada! Ela já aparece no fim da trilha.');
    }
  }

  Future<void> _excluir(Map<String, dynamic> licao) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir "${licao['tituloOriginal']}"?',
      mensagem: 'A lição sai da trilha de todas as alunas'
          '${licao['video'] != null ? ' e o vídeo dela é apagado' : ''}. '
          'Isso não pode ser desfeito.',
    );
    if (!ok) return;
    setState(() => _ocupado = true);
    try {
      await ApiCliente.instancia.delete('/admin/licoes/${licao['id']}');
      await Licoes.instancia.carregar();
      if (mounted) avisar(context, 'Lição excluída.');
    } catch (e) {
      if (mounted) avisar(context, Autenticacao.mensagemDeErro(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ocupado ? null : _nova,
        backgroundColor: Pallet.rosaMagenta,
        foregroundColor: Pallet.branco,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova lição'),
      ),
      body: ListenableBuilder(
        listenable: Licoes.instancia,
        builder: (context, _) {
          final licoes = Licoes.instancia.todas;
          return RefreshIndicator(
            onRefresh: Licoes.instancia.carregar,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (_ocupado) const LinearProgressIndicator(),
                const Text(
                  'As lições aparecem na trilha nesta ordem. As novas entram depois das lições do app.',
                  style: TextStyle(color: Pallet.roxoLogo, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                for (final l in licoes) ...[
                  _item(l),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _item(Map<String, dynamic> l) {
    final extra = l['extra'] == true;
    final tipo = l['tipoApresentacao'] as String?;
    final perguntas = (l['perguntas'] as List).length;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        leading: CircleAvatar(
          backgroundColor: extra ? Pallet.rosaMagenta : Pallet.lavanda,
          foregroundColor: extra ? Pallet.branco : Pallet.roxoAmeixa,
          child: Text('${l['posicao']}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        title: Text(
          tituloCurto(l['titulo'].toString()),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Pilula(texto: nomeDoTipo(tipo), icone: iconeDoTipo(tipo)),
              Pilula(texto: '$perguntas ${perguntas == 1 ? 'PERGUNTA' : 'PERGUNTAS'}'),
              if (!extra) const Pilula(texto: 'DO APP', fundo: Pallet.lavanda),
            ],
          ),
        ),
        trailing: extra
            ? IconButton(
                tooltip: 'Excluir lição',
                icon: const Icon(Icons.delete_outline_rounded, color: Pallet.rosaMagenta),
                onPressed: _ocupado ? null : () => _excluir(l),
              )
            : null,
      ),
    );
  }
}
