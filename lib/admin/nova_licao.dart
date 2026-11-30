import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/autenticacao.dart';
import '../app/licoes.dart';
import '../app/pallet.dart';
import '../database/api_cliente.dart';
import '../widgets/video_player.dart';
import 'admin_page.dart';

// Formulário de uma lição nova: título, tipo (texto ou vídeo), o material
// que aparece antes das perguntas e as perguntas de múltipla escolha.
class NovaLicao extends StatefulWidget {
  const NovaLicao({super.key});

  @override
  State<NovaLicao> createState() => _NovaLicaoState();
}

// Mesmo limite do servidor (Api.maxVideo).
const _maxVideoMb = 80;

const _tiposDeVideo = {'mp4': 'video/mp4', 'm4v': 'video/mp4', 'webm': 'video/webm'};

class _NovaLicaoState extends State<NovaLicao> {
  final _titulo = TextEditingController();
  final _conteudo = TextEditingController();
  String _tipo = 'texto';

  // Vídeo já enviado ao servidor
  int? _videoId;
  String? _videoNome;
  bool _enviandoVideo = false;

  final List<_PerguntaEditor> _perguntas = [_PerguntaEditor()];
  bool _salvando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _conteudo.dispose();
    for (final p in _perguntas) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherVideo() async {
    final arquivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _tiposDeVideo.keys.toList(),
    );
    if (arquivo == null || !mounted) return;

    final extensao = (arquivo.extension ?? '').toLowerCase();
    final tipo = _tiposDeVideo[extensao];
    if (tipo == null) {
      avisar(context, 'Use um vídeo MP4 ou WebM.');
      return;
    }
    final tamanho = await arquivo.length();
    if (tamanho != null && tamanho > _maxVideoMb * 1024 * 1024) {
      if (mounted) avisar(context, 'O vídeo passa de $_maxVideoMb MB. Escolha um menor.');
      return;
    }

    setState(() => _enviandoVideo = true);
    try {
      final bytes = await arquivo.readAsBytes();
      final r = await ApiCliente.instancia.enviarArquivo(
        '/admin/videos?nome=${Uri.encodeQueryComponent(arquivo.name)}',
        bytes,
        tipo,
      ) as Map<String, dynamic>;
      setState(() {
        _videoId = r['id'] as int;
        _videoNome = arquivo.name;
      });
    } catch (e) {
      if (mounted) avisar(context, Autenticacao.mensagemDeErro(e));
    } finally {
      if (mounted) setState(() => _enviandoVideo = false);
    }
  }

  // Confere o formulário. Devolve o erro ou null se está tudo certo.
  String? _problema() {
    if (_titulo.text.trim().isEmpty) return 'Dê um título para a lição.';
    if (_tipo == 'texto' && _conteudo.text.trim().isEmpty) {
      return 'Escreva o texto que aparece antes das perguntas.';
    }
    if (_tipo == 'video' && _videoId == null) return 'Envie o vídeo da lição.';
    for (var i = 0; i < _perguntas.length; i++) {
      final erro = _perguntas[i].problema();
      if (erro != null) return 'Pergunta ${i + 1}: $erro';
    }
    return null;
  }

  Future<void> _salvar() async {
    final erro = _problema();
    if (erro != null) {
      avisar(context, erro);
      return;
    }
    setState(() => _salvando = true);
    try {
      await ApiCliente.instancia.post('/admin/licoes', {
        'titulo': _titulo.text.trim(),
        'tipo': _tipo,
        'conteudo': _conteudo.text.trim(),
        'video_id': _tipo == 'video' ? _videoId : null,
        'perguntas': [for (final p in _perguntas) p.paraJson()],
      });
      await Licoes.instancia.carregar();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      avisar(context, Autenticacao.mensagemDeErro(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nova lição')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _secao('1. Sobre a lição'),
                      _cartao([
                        TextField(
                          controller: _titulo,
                          decoration: const InputDecoration(
                            labelText: 'Título',
                            hintText: 'Ex.: Cuidando das amigas na internet',
                          ),
                          textCapitalization: TextCapitalization.sentences,
                        ),
                        const SizedBox(height: 20),
                        const Text('Tipo da lição', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'texto',
                              icon: Icon(Icons.article_rounded),
                              label: Text('Texto'),
                            ),
                            ButtonSegment(
                              value: 'video',
                              icon: Icon(Icons.videocam_rounded),
                              label: Text('Vídeo'),
                            ),
                          ],
                          selected: {_tipo},
                          onSelectionChanged: (s) => setState(() => _tipo = s.first),
                        ),
                      ]),
                      const SizedBox(height: 24),
                      _secao(_tipo == 'texto' ? '2. Texto da lição' : '2. Vídeo da lição'),
                      _cartao([
                        if (_tipo == 'video') ...[
                          _envioDeVideo(),
                          const SizedBox(height: 20),
                        ],
                        TextField(
                          controller: _conteudo,
                          minLines: _tipo == 'texto' ? 6 : 3,
                          maxLines: null,
                          decoration: InputDecoration(
                            labelText: _tipo == 'texto'
                                ? 'Texto que a aluna lê antes das perguntas'
                                : 'Resumo do vídeo (opcional)',
                            alignLabelWithHint: true,
                            border: const OutlineInputBorder(),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                        ),
                      ]),
                      const SizedBox(height: 24),
                      _secao('3. Perguntas'),
                      const Text(
                        'Preencha de 2 a 4 alternativas e toque no círculo da alternativa certa.',
                        style: TextStyle(color: Pallet.roxoLogo, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < _perguntas.length; i++) ...[
                        _editorDePergunta(i),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: _perguntas.length >= 20
                            ? null
                            : () => setState(() => _perguntas.add(_PerguntaEditor())),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Adicionar pergunta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _salvando || _enviandoVideo ? null : _salvar,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(_salvando ? 'Salvando...' : 'Salvar lição'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _secao(String texto) => Padding(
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

  Widget _cartao(List<Widget> filhos) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: filhos),
        ),
      );

  Widget _envioDeVideo() {
    if (_enviandoVideo) {
      return const Column(
        children: [
          LinearProgressIndicator(),
          SizedBox(height: 10),
          Text('Enviando o vídeo... isso pode levar alguns minutos.'),
        ],
      );
    }
    if (_videoId == null) {
      return OutlinedButton.icon(
        onPressed: _escolherVideo,
        icon: const Icon(Icons.upload_rounded),
        label: const Text('Escolher vídeo (MP4 ou WebM, até $_maxVideoMb MB)'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VideoWidget(
          key: ValueKey(_videoId),
          nomeVideo: Licoes.urlDoVideo(_videoId!),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Pallet.verdeAgua),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _videoNome ?? 'Vídeo enviado',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(onPressed: _escolherVideo, child: const Text('Trocar')),
          ],
        ),
      ],
    );
  }

  Widget _editorDePergunta(int i) {
    final p = _perguntas[i];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pergunta ${i + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Pallet.rosaMagenta,
                    ),
                  ),
                ),
                if (_perguntas.length > 1)
                  IconButton(
                    tooltip: 'Remover pergunta',
                    icon: const Icon(Icons.delete_outline_rounded, color: Pallet.roxoLogo),
                    onPressed: () => setState(() => _perguntas.removeAt(i).dispose()),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextField(
                controller: p.enunciado,
                maxLines: null,
                decoration: const InputDecoration(labelText: 'Enunciado'),
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            const SizedBox(height: 8),
            for (var a = 0; a < p.alternativas.length; a++)
              Row(
                children: [
                  IconButton(
                    tooltip: 'Marcar como certa',
                    onPressed: () => setState(() => p.correta = a),
                    icon: Icon(
                      p.correta == a
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: p.correta == a ? Pallet.verdeAgua : Pallet.roxoLogo,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextField(
                        controller: p.alternativas[a],
                        decoration: InputDecoration(
                          labelText: 'Alternativa ${String.fromCharCode(65 + a)}'
                              '${a >= 2 ? ' (opcional)' : ''}',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// Campos de uma pergunta: enunciado, 4 alternativas e qual é a certa.
class _PerguntaEditor {
  final enunciado = TextEditingController();
  final alternativas = List.generate(4, (_) => TextEditingController());
  int? correta;

  // Alternativas preenchidas, na ordem.
  List<int> get _preenchidas => [
        for (var i = 0; i < alternativas.length; i++)
          if (alternativas[i].text.trim().isNotEmpty) i,
      ];

  String? problema() {
    if (enunciado.text.trim().isEmpty) return 'escreva o enunciado.';
    if (_preenchidas.length < 2) return 'preencha pelo menos 2 alternativas.';
    if (correta == null) return 'marque a alternativa certa.';
    if (!_preenchidas.contains(correta)) return 'a alternativa marcada como certa está vazia.';
    return null;
  }

  // Mesmo formato de lib/data/quizzes.dart (alternativas vazias saem).
  Map<String, dynamic> paraJson() {
    final usadas = _preenchidas;
    return {
      'enunciado': enunciado.text.trim(),
      'alternativas': [for (final i in usadas) alternativas[i].text.trim()],
      'respostaCorreta': usadas.indexOf(correta!),
    };
  }

  void dispose() {
    enunciado.dispose();
    for (final a in alternativas) {
      a.dispose();
    }
  }
}
