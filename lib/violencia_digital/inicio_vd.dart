import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_vd.dart';
import 'progresso_detetive.dart';
import 'violencia_digital_page.dart';

// Parte "Início" da aba Proteção: apresentação, o que é violência digital
// e atalhos para as outras partes.
class InicioVD extends StatelessWidget {
  final void Function(ParteProtecao) irPara;
  const InicioVD({super.key, required this.irPara});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        const _Abertura(),
        LarguraLeitura(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Chamada('Informação e conscientização'),
                const SizedBox(height: 6),
                const TituloSecao('Vamos entender a violência digital?'),
                const SizedBox(height: 16),
                for (final (titulo, texto, imagem) in _cartoes)
                  _CartaoEntender(titulo: titulo, texto: texto, imagem: imagem),
                const _Destaque(
                  'Controle, ameaças e humilhações não são demonstrações de amor.',
                ),
                const SizedBox(height: 32),
                const Chamada('Explore a área'),
                const SizedBox(height: 6),
                const TituloSecao('Por onde começar?'),
                const SizedBox(height: 16),
                _Atalhos(irPara: irPara),
                const SizedBox(height: 28),
                const _Materiais(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const _cartoes = [
    (
      'O que é violência digital?',
      'Você sabia que a violência também pode acontecer por meio da internet e das redes sociais?',
      PersonagensVD.graceExplica,
    ),
    (
      'Como ela acontece?',
      'Quando alguém usa a internet, redes sociais, celulares ou outros meios digitais para '
          'ameaçar, controlar, humilhar, perseguir ou expor uma mulher.',
      PersonagensVD.hedyExplica,
    ),
    (
      'Os impactos são reais',
      'Pode acontecer com qualquer pessoa. Nem toda violência deixa marcas visíveis, mas '
          'seus impactos emocionais são reais.',
      PersonagensVD.adaIdeia,
    ),
  ];
}

class _Abertura extends StatelessWidget {
  const _Abertura();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Pallet.roxoAmeixa,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: LarguraLeitura(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Chamada('Informação é proteção', cor: Pallet.verdeAguaClaro),
                      SizedBox(height: 8),
                      Text(
                        'Violência digital: você sabe identificar os sinais?',
                        style: TextStyle(
                          color: Pallet.branco,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'A internet deve ser um espaço de conexão, respeito e segurança. '
                        'Aprenda a reconhecer situações de violência digital e a buscar apoio.',
                        style: TextStyle(color: Pallet.lavanda, fontSize: 14, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Image.asset(PersonagensVD.gracePensativa, height: 150),
            ],
          ),
        ),
      ),
    );
  }
}

// Cartão com a personagem ao lado do texto (em vez do carrossel alto).
class _CartaoEntender extends StatelessWidget {
  final String titulo;
  final String texto;
  final String imagem;
  const _CartaoEntender({required this.titulo, required this.texto, required this.imagem});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Pallet.branco,
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 96,
                color: Pallet.lavanda,
                padding: const EdgeInsets.only(top: 8),
                alignment: Alignment.bottomCenter,
                child: Image.asset(imagem, height: 110, fit: BoxFit.contain),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Pallet.rosaMagenta,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(texto, style: const TextStyle(fontSize: 14, height: 1.4)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destaque extends StatelessWidget {
  final String texto;
  const _Destaque(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Pallet.verdeAguaClaro,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.favorite_rounded, color: Pallet.roxoAmeixa),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Pallet.roxoAmeixa,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Grade com um atalho para cada parte da aba.
class _Atalhos extends StatelessWidget {
  final void Function(ParteProtecao) irPara;
  const _Atalhos({required this.irPara});

  @override
  Widget build(BuildContext context) {
    final detetive = ProgressoDetetive.instancia;

    return ListenableBuilder(
      listenable: detetive,
      builder: (context, _) {
        final itens = [
          (
            ParteProtecao.detetive,
            'Detetive Virtual',
            detetive.totalRespondidas == 0
                ? '6 níveis e 33 missões para treinar o olhar'
                : '${detetive.totalEstrelas} de 33 estrelas conquistadas',
            PersonagensVD.radiaDetetive,
            Pallet.rosaMagenta,
          ),
          (
            ParteProtecao.historias,
            'Biblioteca de histórias',
            '33 quadrinhos com Ada, Grace, Radia e Hedy',
            PersonagensVD.adaIdeia,
            Pallet.roxoAmeixa,
          ),
          (
            ParteProtecao.provas,
            'Guardar provas',
            'Como registrar o que aconteceu com segurança',
            PersonagensVD.hedyProvas,
            Pallet.verdeAgua,
          ),
          (
            ParteProtecao.ajuda,
            'Precisa de ajuda?',
            'Telefones e sites de apoio: 190, 180, 181 e SaferNet',
            PersonagensVD.adaAcolhimento,
            Pallet.roxoLogo,
          ),
        ];

        return LayoutBuilder(
          builder: (context, limites) {
            final colunas = limites.maxWidth >= 560 ? 2 : 1;
            const espaco = 12.0;
            final largura = (limites.maxWidth - espaco * (colunas - 1)) / colunas;
            return Wrap(
              spacing: espaco,
              runSpacing: espaco,
              children: [
                for (final (parte, titulo, texto, imagem, cor) in itens)
                  SizedBox(
                    width: largura,
                    child: _Atalho(
                      titulo: titulo,
                      texto: texto,
                      imagem: imagem,
                      cor: cor,
                      aoTocar: () => irPara(parte),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Atalho extends StatelessWidget {
  final String titulo;
  final String texto;
  final String imagem;
  final Color cor;
  final VoidCallback aoTocar;
  const _Atalho({
    required this.titulo,
    required this.texto,
    required this.imagem,
    required this.cor,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: cor,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          color: Pallet.branco,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        texto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Pallet.branco, fontSize: 13, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ),
              Image.asset(imagem, height: 104, fit: BoxFit.contain),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _Materiais extends StatelessWidget {
  const _Materiais();

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        iconColor: Pallet.rosaMagenta,
        collapsedIconColor: Pallet.roxoAmeixa,
        leading: const Icon(Icons.library_books_rounded, color: Pallet.roxoLogo),
        title: const Text(
          'Materiais usados e cuidados com a leitura',
          style: TextStyle(fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Os temas foram organizados a partir do Guia de orientação sobre violência '
            'digital contra mulheres (2026), da Nota Técnica do CAOVD/MPMG sobre '
            'misoginia digital, do IAVP do Grupo Pandora (2025) e da Pesquisa Nacional '
            'de Violência contra a Mulher do DataSenado (2025). Os documentos não são '
            'relatos individuais dessas personagens.\n\n'
            'O IAVP é uma ferramenta técnica auxiliar da rede de proteção e não foi '
            'convertido em teste, diagnóstico ou termômetro de risco.\n\n'
            'Em conteúdos íntimos envolvendo menores de 18 anos, não baixe, peça nem '
            'redistribua arquivos. Busque apoio para registrar links, perfis, ameaças '
            'e protocolos. Sua segurança vem antes da coleta de registros.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          TextButton(
            onPressed: () => abrirLink(
              context,
              'https://www.gov.br/mulheres/pt-br/central-de-conteudos/campanhas/2026/o-digital-e-nosso-lugar',
            ),
            child: const Text('Campanha oficial e guia sobre violência digital'),
          ),
        ],
      ),
    );
  }
}
