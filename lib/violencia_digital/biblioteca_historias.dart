import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_vd.dart';
import 'dados.dart';
import 'leitor_historia.dart';

// Biblioteca com as 33 histórias, busca por tema e filtro por assunto.
class BibliotecaHistorias extends StatefulWidget {
  // true quando aparece dentro da aba Proteção (sem barra de título própria)
  final bool embutida;
  const BibliotecaHistorias({super.key, this.embutida = false});

  @override
  State<BibliotecaHistorias> createState() => _BibliotecaHistoriasState();
}

class _BibliotecaHistoriasState extends State<BibliotecaHistorias> {
  final _busca = TextEditingController();
  String? grupo; // null = todos os assuntos

  // A partir desta largura os assuntos aparecem todos como chips;
  // abaixo dela, num seletor que abre uma lista.
  static const _larguraChips = 720.0;

  static const _icones = {
    'Relações e saúde emocional': Icons.favorite_rounded,
    'Humilhação e discriminação': Icons.record_voice_over_rounded,
    'Ameaças, vigilância e controle': Icons.visibility_rounded,
    'Intimidade e consentimento': Icons.lock_person_rounded,
    'Apoio e proteção': Icons.volunteer_activism_rounded,
    'Identidade, dados e fraudes': Icons.fingerprint_rounded,
    'Participação pública e proteção': Icons.campaign_rounded,
  };

  static IconData _icone(String? g) =>
      g == null ? Icons.apps_rounded : (_icones[g] ?? Icons.label_rounded);

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  // Busca sem acento e sem diferenciar maiúsculas
  static String _normalizar(String texto) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇ';
    const para = 'aaaaaeeeeiiiiooooouuuucAAAAAEEEEIIIIOOOOOUUUUC';
    final buffer = StringBuffer();
    for (final c in texto.split('')) {
      final i = de.indexOf(c);
      buffer.write(i >= 0 ? para[i] : c);
    }
    return buffer.toString().toLowerCase();
  }

  // Histórias que batem com a busca (sem olhar o assunto)
  List<int> get _daBusca {
    final termo = _normalizar(_busca.text.trim());
    return [
      for (var i = 0; i < historias.length; i++)
        if (_normalizar(
          '${historias[i].tipo} ${historias[i].titulo} '
          '${historias[i].grupo} ${historias[i].orientacao}',
        ).contains(termo))
          i,
    ];
  }

  bool get _temFiltro => grupo != null || _busca.text.trim().isNotEmpty;

  void _limpar() {
    _busca.clear();
    setState(() => grupo = null);
  }

  @override
  Widget build(BuildContext context) {
    final daBusca = _daBusca;
    // Quantas histórias de cada assunto sobram com a busca atual
    final contagem = <String?, int>{null: daBusca.length};
    for (final i in daBusca) {
      contagem[historias[i].grupo] = (contagem[historias[i].grupo] ?? 0) + 1;
    }
    final lista = [
      for (final i in daBusca)
        if (grupo == null || historias[i].grupo == grupo) i,
    ];

    final conteudo = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          sliver: SliverList.list(
            children: [
              const Text(
                '33 histórias ilustradas para reconhecer as formas de violência '
                'digital e descobrir caminhos de proteção.',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 6),
              const Text(
                'Histórias fictícias e educativas. Ada, Grace, Radia e Hedy se '
                'alternam nas situações e no apoio.',
                style: TextStyle(
                  fontSize: 13,
                  color: Pallet.roxoLogo,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _busca,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar: chantagem, jogos, perseguição...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _busca.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Apagar busca',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(_busca.clear),
                        ),
                  filled: true,
                  fillColor: Pallet.branco,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, limites) => limites.maxWidth >= _larguraChips
                    ? _chips(contagem)
                    : _seletor(contagem),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${lista.length} de ${historias.length} histórias',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Pallet.roxoAmeixa,
                      ),
                    ),
                  ),
                  if (_temFiltro)
                    TextButton.icon(
                      onPressed: _limpar,
                      icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                      label: const Text('Limpar filtros'),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (lista.isEmpty)
          SliverToBoxAdapter(child: _semResultado())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 16,
                crossAxisSpacing: 14,
                childAspectRatio: 0.46,
              ),
              itemCount: lista.length,
              itemBuilder: (context, i) => CartaoHistoria(indice: lista[i]),
            ),
          ),
      ],
    );

    if (widget.embutida) return LarguraLeitura(maxima: 1000, child: conteudo);
    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca de histórias')),
      body: LarguraLeitura(maxima: 1000, child: conteudo),
    );
  }

  // Tela larga: todos os assuntos visíveis, quebrando linha (sem rolar de lado).
  Widget _chips(Map<String?, int> contagem) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final g in <String?>[null, ...gruposDeHistorias])
          _chip(g, contagem[g] ?? 0),
      ],
    );
  }

  Widget _chip(String? valor, int quantidade) {
    final selecionado = grupo == valor;
    final cor = selecionado ? Pallet.branco : Pallet.roxoAmeixa;
    return ChoiceChip(
      avatar: Icon(_icone(valor), size: 18, color: cor),
      label: Text('${valor ?? 'Todos'} · $quantidade'),
      selected: selecionado,
      onSelected: quantidade == 0 && !selecionado
          ? null
          : (_) => setState(() => grupo = valor),
      selectedColor: Pallet.rosaMagenta,
      backgroundColor: Pallet.branco,
      disabledColor: Pallet.branco.withValues(alpha: 0.5),
      showCheckmark: false,
      side: BorderSide.none,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, color: cor),
    );
  }

  // Celular: um botão com o assunto escolhido, que abre a lista completa.
  Widget _seletor(Map<String?, int> contagem) {
    final ativo = grupo != null;
    return Material(
      color: ativo ? Pallet.rosaMagenta : Pallet.branco,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrirAssuntos(contagem),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                _icone(grupo),
                color: ativo ? Pallet.branco : Pallet.roxoLogo,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assunto',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ativo ? Pallet.lavanda : Pallet.roxoLogo,
                      ),
                    ),
                    Text(
                      grupo ?? 'Todos os assuntos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: ativo ? Pallet.branco : Pallet.roxoAmeixa,
                      ),
                    ),
                  ],
                ),
              ),
              if (ativo)
                IconButton(
                  tooltip: 'Mostrar todos os assuntos',
                  icon: const Icon(Icons.close_rounded, color: Pallet.branco),
                  onPressed: () => setState(() => grupo = null),
                )
              else
                const Icon(Icons.expand_more_rounded, color: Pallet.roxoLogo),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirAssuntos(Map<String?, int> contagem) async {
    final escolhido = await showModalBottomSheet<(String?,)>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Pallet.creme,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Text(
                'Escolha um assunto',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Pallet.roxoAmeixa,
                ),
              ),
            ),
            for (final g in <String?>[null, ...gruposDeHistorias])
              _opcaoAssunto(context, g, contagem[g] ?? 0),
          ],
        ),
      ),
    );
    // Record para diferenciar "escolheu Todos" (null) de "fechou sem escolher".
    if (escolhido != null && mounted) setState(() => grupo = escolhido.$1);
  }

  Widget _opcaoAssunto(BuildContext context, String? valor, int quantidade) {
    final selecionado = grupo == valor;
    final vazio = quantidade == 0 && !selecionado;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selecionado ? Pallet.lavanda : Pallet.branco,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          enabled: !vazio,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(
            _icone(valor),
            color: selecionado ? Pallet.rosaMagenta : Pallet.roxoLogo,
          ),
          title: Text(
            valor ?? 'Todos os assuntos',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: selecionado ? Pallet.rosaMagenta : Pallet.lavanda,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  '$quantidade',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selecionado ? Pallet.branco : Pallet.roxoAmeixa,
                  ),
                ),
              ),
              if (selecionado) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_rounded, color: Pallet.rosaMagenta),
              ],
            ],
          ),
          onTap: () => Navigator.pop(context, (valor,)),
        ),
      ),
    );
  }

  Widget _semResultado() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 40),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 56,
            color: Pallet.roxoLogo,
          ),
          const SizedBox(height: 12),
          const Text(
            'Nenhuma história encontrada',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Pallet.roxoAmeixa,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tente outra palavra ou outro assunto.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _limpar,
            icon: const Icon(Icons.filter_alt_off_rounded),
            label: const Text('Limpar filtros'),
          ),
        ],
      ),
    );
  }
}

// Capa de uma história; também usada na tela inicial da área.
class CartaoHistoria extends StatelessWidget {
  final int indice;
  final double? largura;
  const CartaoHistoria({super.key, required this.indice, this.largura});

  @override
  Widget build(BuildContext context) {
    final h = historias[indice];
    return SizedBox(
      width: largura,
      child: Material(
        color: Pallet.branco,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => LeitorHistoria(indice: indice)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Image.asset(
                  h.capa,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.tipo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Pallet.roxoAmeixa,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      h.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Pallet.rosaMagenta,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
