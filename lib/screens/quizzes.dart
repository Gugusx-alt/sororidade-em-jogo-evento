
import 'package:flutter/material.dart';

import '../app/pallet.dart';
import '../app/licoes.dart';
import '../jogos/apoia_ou_compete.dart';
import '../jogos/chuva_de_palavras.dart';
import '../jogos/juntas_mais_fortes.dart';
import '../jogos/rede_de_apoio.dart';
import '../widgets/comum.dart';
import '../widgets/video_player.dart';
import 'perguntas.dart';

// Tela do material da lição (texto, vídeo ou jogo).
// Depois do material a aluna segue para as perguntas.
class Quizzes extends StatefulWidget {
  // Qual quiz será carregado
  final int numeroQuiz;

  const Quizzes({
    super.key,
    required this.numeroQuiz,
  });

  @override
  State<Quizzes> createState() => _QuizzesState();
}

class _QuizzesState extends State<Quizzes> {
  Map<String, dynamic>? quiz;

  @override
  void initState() {
    super.initState();

    // Tenta carregar o quiz
    quiz = Licoes.instancia.porNumero(widget.numeroQuiz);
    if (quiz == null) {
      // O quiz não foi encontrado
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        // Volta para a página anterior
        Navigator.pop(context);

        // Mostra um aviso
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Quiz não encontrado'),
            content: Text(
              'O quiz de número ${widget.numeroQuiz} não foi encontrado!',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendi'),
              ),
            ],
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Enquanto não temos um quiz válido
    if (quiz == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final numero = quiz!['numero'] as int;
    final posicao = quiz!['posicao'] as int? ?? numero;
    final titulo = quiz!['titulo'].toString();
    final tipo = quiz!['tipoApresentacao'] as String?;
    final video = quiz!['video'];
    final conteudo = quiz!['conteudo'];

    return Scaffold(
      appBar: AppBar(
        title: Text('Lição $posicao'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Pilula(
                            texto: nomeDoTipo(tipo),
                            icone: iconeDoTipo(tipo),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tituloCurto(titulo),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Pallet.roxoAmeixa,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Mostra o vídeo se houver um
                        if (video != null) ...[
                          VideoWidget(
                            key: ValueKey(video),
                            nomeVideo: video as String,
                          ),
                          const SizedBox(height: 20),
                        ] else if (tipo == 'jogo' && _jogoDaLicao(numero) != null) ...[
                          _cartaoDoJogo(numero),
                          const SizedBox(height: 20),
                        ] else if (tipo == 'video' || tipo == 'jogo') ...[
                          _emProducao(tipo!),
                          const SizedBox(height: 20),
                        ],

                        // Mostra o texto se houver conteúdo
                        if (conteudo != null)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tipo == 'texto' ? 'Leia com atenção' : 'Sobre esta lição',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Pallet.rosaMagenta,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    (conteudo as String).trim(),
                                    style: const TextStyle(
                                      fontSize: 17,
                                      height: 1.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Botão fixo no rodapé
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _irParaPerguntas,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Começar missão'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _irParaPerguntas() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => Perguntas(quiz: quiz!)),
    );
  }

  // Minijogo de cada lição do tipo "jogo": (nome, descrição, tela).
  (String, String, Widget Function())? _jogoDaLicao(int numero) {
    switch (numero) {
      case 4:
        return (
          'Apoia ou compete?',
          'Arraste cada carta: a atitude apoia a colega ou compete com ela? Acertos seguidos valem pontos extras!',
          () => const ApoiaOuCompete(),
        );
      case 7:
        return (
          'Juntas somos mais fortes',
          'Percorra o caminho ajudando as colegas. Cada escolha certa coloca uma colega no seu time!',
          () => const JuntasMaisFortes(),
        );
      case 8:
        return (
          'Chuva de palavras',
          'Toque nas frases que fortalecem e deixe cair as que machucam. A chuva vai ficando mais rápida!',
          () => const ChuvaDePalavras(),
        );
      case 10:
        return (
          'Rede de apoio',
          'Jogo da memória: junte cada situação com o apoio certo e monte a sua rede de apoio.',
          () => const RedeDeApoio(),
        );
    }
    return null;
  }

  Future<void> _jogar(Widget Function() tela) async {
    final irParaPerguntas = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => tela()),
    );
    if (irParaPerguntas == true && mounted) _irParaPerguntas();
  }

  // Cartão que abre o minijogo da lição
  Widget _cartaoDoJogo(int numero) {
    final (nome, descricao, tela) = _jogoDaLicao(numero)!;

    return Material(
      color: Pallet.roxoAmeixa,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _jogar(tela),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: Pallet.rosaMagenta,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.sports_esports_rounded,
                      size: 36,
                      color: Pallet.branco,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      nome,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Pallet.branco,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                descricao,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: Pallet.lavanda,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _jogar(tela),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Jogar agora'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Espaço reservado para vídeos e minigames que ainda não foram produzidos
  Widget _emProducao(String tipo) {
    final ehJogo = tipo == 'jogo';

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        decoration: BoxDecoration(
          color: Pallet.lavanda,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              ehJogo ? Icons.sports_esports_rounded : Icons.videocam_rounded,
              size: 56,
              color: Pallet.roxoLogo,
            ),
            const SizedBox(height: 8),
            Text(
              ehJogo ? 'Minigame em construção' : 'Vídeo em produção',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Pallet.roxoAmeixa,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
