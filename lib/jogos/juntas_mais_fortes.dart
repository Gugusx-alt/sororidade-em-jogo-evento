import 'package:flutter/material.dart';

import '../app/pallet.dart';
import '../app/perfil_aluna.dart';
import '../data/avatares.dart';
import '../widgets/avatar.dart';
import 'comum_jogos.dart';

// Minijogo da Lição 7 — "Juntas somos mais fortes"
// A aluna (com o avatar dela) percorre um caminho de fases. Em cada fase uma
// colega precisa de ajuda; escolhendo a atitude certa, a colega entra para o
// time. No fim, o time completo ganha uma medalha.

class _Opcao {
  final String texto;
  final bool certa;
  final String retorno;
  const _Opcao(this.texto, this.certa, this.retorno);
}

class _Fase {
  final String avatar; // id do avatar da colega
  final String lugar;
  final IconData icone;
  final String fala; // "{nome}" vira o nome da colega
  final List<_Opcao> opcoes;
  const _Fase(this.avatar, this.lugar, this.icone, this.fala, this.opcoes);
}

const List<_Fase> _fases = [
  _Fase('maya', 'Recreio', Icons.wb_sunny_rounded,
      'Oi... eu sou a {nome}, cheguei hoje na escola e não conheço ninguém.', [
    _Opcao('Chamar a {nome} para lanchar com você', true,
        'Dar o primeiro passo faz a colega nova se sentir bem-vinda.'),
    _Opcao('Esperar ela vir falar com você', false,
        'Ela pode estar com vergonha. Quem já está em casa pode dar o primeiro passo.'),
    _Opcao('Comentar com as amigas que ela é esquisita', false,
        'Isso exclui e machuca. Conhecer a colega é melhor do que julgar.'),
  ]),
  _Fase('bia', 'Sala de aula', Icons.co_present_rounded,
      'Esqueci tudo na apresentação e a turma riu de mim...', [
    _Opcao('Rir junto com a turma', false,
        'Rir do erro deixa a colega ainda mais triste. Todo mundo erra.'),
    _Opcao('Dizer que ela foi corajosa e que todo mundo erra', true,
        'Empatia é se colocar no lugar dela e mostrar que ela não está sozinha.'),
    _Opcao('Fingir que não viu nada', false,
        'Ignorar pode fazer a colega se sentir sozinha. Um apoio faz diferença.'),
  ]),
  _Fase('jade', 'Biblioteca', Icons.calculate_rounded,
      'A prova de matemática é amanhã e eu não entendi nada!', [
    _Opcao('Não ajudar para ter a maior nota da sala', false,
        'Competir assim deixa todo mundo para trás. Ajudar não faz você perder.'),
    _Opcao('Dizer que é fácil e que ela não se esforça', false,
        'O que é fácil para você pode ser difícil para ela. Isso desanima.'),
    _Opcao('Combinar de estudarem juntas no intervalo', true,
        'Cooperar faz as duas aprenderem mais. Juntas é melhor!'),
  ]),
  _Fase('iara', 'Laboratório', Icons.computer_rounded,
      'Eu e a minha amiga queremos usar o mesmo computador e estamos brigando!', [
    _Opcao('Escolher um lado sem ouvir as duas', false,
        'Antes de decidir, é importante ouvir os dois lados.'),
    _Opcao('Sugerir que conversem e dividam o tempo', true,
        'O diálogo resolve melhor do que a briga. Cada uma explica o que precisa.'),
    _Opcao('Incentivar a briga para ver quem ganha', false,
        'Incentivar a briga só piora o conflito.'),
  ]),
  _Fase('nina', 'Grupo da turma', Icons.forum_rounded,
      'Mandaram uma foto minha no grupo da turma para todo mundo zoar...', [
    _Opcao('Mandar uma figurinha rindo', false,
        'Rir também espalha a zoação. Pense antes de mandar!'),
    _Opcao('Repassar a foto só para uma amiga', false,
        'Repassar, mesmo para uma pessoa, continua espalhando a imagem dela.'),
    _Opcao('Não repassar, apoiar a {nome} e avisar uma adulta de confiança', true,
        'Não espalhar e buscar ajuda é proteger a colega. Isso é sororidade!'),
  ]),
  _Fase('clara', 'Quadra', Icons.sports_soccer_rounded,
      'Quero jogar futebol, mas disseram que menina não joga.', [
    _Opcao('Chamar mais meninas para jogarem juntas', true,
        'Juntas, vocês mostram que todo mundo tem lugar na quadra!'),
    _Opcao('Concordar que futebol não é para meninas', false,
        'Meninas podem jogar o que quiserem. Apoiar é defender o espaço dela.'),
    _Opcao('Dizer para ela desistir para evitar problema', false,
        'Desistir não resolve. Com apoio, ela pode jogar.'),
  ]),
];

// Avatares de reserva caso a colega tenha o mesmo avatar da aluna.
const List<String> _reservas = ['kaya', 'zara', 'ana', 'lia', 'luna', 'sol'];

class JuntasMaisFortes extends StatefulWidget {
  const JuntasMaisFortes({super.key});

  @override
  State<JuntasMaisFortes> createState() => _JuntasMaisFortesState();
}

class _JuntasMaisFortesState extends State<JuntasMaisFortes> {
  int fase = 0;
  int pontos = 0;
  int erros = 0;
  int errosNaFase = 0;
  final Set<int> tentadas = {}; // opções erradas já tocadas nesta fase
  bool acertou = false;
  String? retorno;
  bool terminou = false;
  late List<int> ordem; // ordem das opções da fase atual
  final som = SomDoJogo();

  late final List<AvatarBase> colegas = _escolherColegas();

  List<AvatarBase> _escolherColegas() {
    final minha = PerfilAluna.instancia.avatar;
    final reservas = _reservas.where((r) => r != minha).toList();
    return [
      for (final f in _fases)
        avatarPorId(f.avatar == minha ? reservas.first : f.avatar),
    ];
  }

  @override
  void initState() {
    super.initState();
    _embaralhar();
  }

  @override
  void dispose() {
    som.dispose();
    super.dispose();
  }

  void _embaralhar() {
    ordem = List.generate(_fases[fase].opcoes.length, (i) => i)..shuffle();
  }

  String _comNome(String texto) => texto.replaceAll('{nome}', colegas[fase].nome);

  void _escolher(int i) {
    if (acertou || tentadas.contains(i)) return;
    final opcao = _fases[fase].opcoes[i];
    som.tocar(opcao.certa);
    setState(() {
      retorno = _comNome(opcao.retorno);
      if (opcao.certa) {
        acertou = true;
        pontos += switch (errosNaFase) { 0 => 100, 1 => 50, _ => 20 };
      } else {
        tentadas.add(i);
        erros++;
        errosNaFase++;
      }
    });
  }

  void _proxima() {
    setState(() {
      if (fase + 1 >= _fases.length) {
        terminou = true;
        return;
      }
      fase++;
      errosNaFase = 0;
      tentadas.clear();
      acertou = false;
      retorno = null;
      _embaralhar();
    });
  }

  void _recomecar() {
    setState(() {
      fase = 0;
      pontos = 0;
      erros = 0;
      errosNaFase = 0;
      tentadas.clear();
      acertou = false;
      retorno = null;
      terminou = false;
      _embaralhar();
    });
  }

  // Colegas que já entraram para o time
  int get noTime => fase + (acertou || terminou ? 1 : 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Juntas somos mais fortes')),
      body: SafeArea(child: terminou ? _resultado() : _jogo()),
    );
  }

  // ---------- Final ----------

  Widget _resultado() {
    final estrelas = estrelasPorErros(erros);
    final (nomeMedalha, corMedalha) = switch (estrelas) {
      3 => ('Ouro', Pallet.dourado),
      2 => ('Prata', Pallet.lavanda),
      _ => ('Bronze', Pallet.cabeloRuivo),
    };

    return ResultadoJogo(
      destaque: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: corMedalha,
              shape: BoxShape.circle,
              border: Border.all(color: Pallet.branco, width: 6),
              boxShadow: [
                BoxShadow(color: Pallet.roxoAmeixa.withValues(alpha: 0.25), blurRadius: 16),
              ],
            ),
            child: const Icon(Icons.military_tech_rounded, size: 72, color: Pallet.roxoAmeixa),
          ),
          const SizedBox(height: 8),
          Text(
            'Medalha de $nomeMedalha',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Pallet.rosaMagenta),
          ),
          const SizedBox(height: 16),
          _timeGrande(),
        ],
      ),
      titulo: 'Juntas somos mais fortes!',
      mensagem: 'Você ajudou ${colegas.length} colegas e formou um time de verdade, '
          'com respeito, empatia e cooperação.',
      pontos: pontos,
      estrelas: estrelas,
      detalhes: [
        (Icons.groups_rounded, '${colegas.length} colegas no seu time'),
        (
          Icons.check_circle_rounded,
          erros == 0 ? 'Nenhum erro, perfeito!' : '$erros ${erros == 1 ? 'escolha errada' : 'escolhas erradas'}',
        ),
      ],
      jogarDeNovo: _recomecar,
    );
  }

  Widget _timeGrande() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        const AvatarDaAluna(tamanho: 58, borda: Pallet.rosaMagenta),
        for (final c in colegas) AvatarDesenho(base: c, tamanho: 50, borda: Pallet.verdeAgua),
      ],
    );
  }

  // ---------- Jogo ----------

  Widget _jogo() {
    final f = _fases[fase];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            _caminho(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0.15, 0), end: Offset.zero).animate(a),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(fase),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _cena(f),
                      const SizedBox(height: 16),
                      for (final i in ordem) _botaoOpcao(i, f.opcoes[i]),
                      if (retorno != null) _painelRetorno(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Faixa de cima: fases como bolinhas no caminho, o time e os pontos.
  Widget _caminho() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Pallet.roxoAmeixa,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'FASE ${fase + 1} DE ${_fases.length}',
                style: const TextStyle(color: Pallet.lavanda, fontWeight: FontWeight.w700, letterSpacing: 1),
              ),
              const Spacer(),
              const Icon(Icons.bolt_rounded, color: Pallet.amareloSol, size: 20),
              Text(
                '$pontos',
                style: const TextStyle(color: Pallet.branco, fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, c) {
            const n = 7; // início + 6 fases
            const tamanhoAvatar = 40.0;
            final passo = (c.maxWidth - tamanhoAvatar) / (n - 1);
            final posicao = noTime.clamp(0, n - 1);
            return SizedBox(
              height: 70,
              child: Stack(
                children: [
                  // Linha do caminho
                  Positioned(
                    left: tamanhoAvatar / 2,
                    right: tamanhoAvatar / 2,
                    top: 52,
                    child: Container(height: 4, color: Pallet.roxoLogo),
                  ),
                  Positioned(
                    left: tamanhoAvatar / 2,
                    top: 52,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      width: passo * posicao,
                      height: 4,
                      color: Pallet.verdeAgua,
                    ),
                  ),
                  // Bolinhas de cada fase (com a colega que entrou no time)
                  for (var i = 1; i < n; i++)
                    Positioned(
                      left: passo * i + tamanhoAvatar / 2 - 13,
                      top: 41,
                      child: _bolinha(i - 1),
                    ),
                  // Avatar da aluna andando pelo caminho
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeInOutBack,
                    left: passo * posicao,
                    top: 0,
                    child: const AvatarDaAluna(tamanho: tamanhoAvatar, borda: Pallet.rosaMagenta),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _bolinha(int i) {
    final entrou = i < noTime;
    if (entrou) {
      return TweenAnimationBuilder<double>(
        key: ValueKey('colega$i'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, v, child) => Transform.scale(scale: v, child: child),
        child: AvatarDesenho(base: colegas[i], tamanho: 26, borda: Pallet.verdeAgua),
      );
    }
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: i == fase ? Pallet.rosaMagenta : Pallet.roxoLogo,
        shape: BoxShape.circle,
        border: Border.all(color: Pallet.lavanda, width: 2),
      ),
      child: Icon(_fases[i].icone, size: 14, color: Pallet.branco),
    );
  }

  // A colega da fase com o balão de fala.
  Widget _cena(_Fase f) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(f.icone, color: Pallet.rosaMagenta, size: 20),
                const SizedBox(width: 6),
                Text(
                  f.lugar.toUpperCase(),
                  style: const TextStyle(color: Pallet.rosaMagenta, fontWeight: FontWeight.w700, letterSpacing: 1),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: acertou ? 1 : 0, end: acertou ? 1.12 : 1),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) => Transform.scale(scale: v, child: child),
                  child: AvatarDesenho(
                    base: colegas[fase],
                    tamanho: 76,
                    borda: acertou ? Pallet.verdeAgua : Pallet.lavanda,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Pallet.lavanda,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(18),
                        bottomLeft: Radius.circular(18),
                        bottomRight: Radius.circular(18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          colegas[fase].nome,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          acertou ? 'Obrigada! Posso entrar no seu time?' : _comNome(f.fala),
                          style: const TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              acertou ? 'Muito bem!' : 'O que você faz?',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Pallet.roxoAmeixa),
            ),
          ],
        ),
      ),
    );
  }

  Widget _botaoOpcao(int i, _Opcao o) {
    final errada = tentadas.contains(i);
    final certaEscolhida = acertou && o.certa;
    final apagada = acertou && !o.certa;

    final Color fundo = certaEscolhida
        ? Pallet.verdeAgua
        : errada
            ? Pallet.vermelhoCoral.withValues(alpha: 0.15)
            : Pallet.branco;
    final Color borda = certaEscolhida
        ? Pallet.verdeAgua
        : errada
            ? Pallet.vermelhoCoral
            : Pallet.lavanda;
    final Color texto = certaEscolhida ? Pallet.branco : Pallet.textoEscuro;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: apagada ? 0.45 : 1,
        child: Material(
          color: fundo,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: acertou || errada ? null : () => _escolher(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borda, width: 2.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _comNome(o.texto),
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: texto),
                    ),
                  ),
                  if (certaEscolhida) const Icon(Icons.check_circle_rounded, color: Pallet.branco),
                  if (errada) const Icon(Icons.cancel_rounded, color: Pallet.vermelhoCoral),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _painelRetorno() {
    final cor = acertou ? Pallet.verdeAgua : Pallet.vermelhoCoral;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(acertou ? Icons.celebration_rounded : Icons.lightbulb_rounded, color: cor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  acertou ? '${colegas[fase].nome} entrou para o seu time!' : 'Tente outra vez',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: cor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(retorno!, style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w600)),
          if (acertou) ...[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _proxima,
              icon: Icon(fase + 1 >= _fases.length ? Icons.emoji_events_rounded : Icons.arrow_forward_rounded),
              label: Text(fase + 1 >= _fases.length ? 'Ver medalha' : 'Próxima fase'),
            ),
          ],
        ],
      ),
    );
  }
}
