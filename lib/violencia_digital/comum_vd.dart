import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/pallet.dart';

// Imagens das personagens usadas na área Violência Digital
class PersonagensVD {
  PersonagensVD._();
  static const _pasta = 'assets/violencia_digital/personagens';
  static const gracePensativa = '$_pasta/grace-pensativa.webp';
  static const graceExplica = '$_pasta/grace-explica.webp';
  static const hedyExplica = '$_pasta/hedy-explica.webp';
  static const hedyProvas = '$_pasta/hedy-provas.webp';
  static const adaIdeia = '$_pasta/ada-ideia.webp';
  static const adaAcolhimento = '$_pasta/ada-acolhimento.webp';
  static const radiaDetetive = '$_pasta/radia-detetive.webp';
}

// Abre um site ou faz uma ligação (tel:180). Avisa se não conseguir.
Future<void> abrirLink(BuildContext context, String endereco) async {
  final ok = await launchUrl(
    Uri.parse(endereco),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Pallet.roxoAmeixa,
          content: Text('Não foi possível abrir $endereco'),
        ),
      );
  }
}

// Texto pequeno em caixa alta acima dos títulos ("INFORMAÇÃO É PROTEÇÃO")
class Chamada extends StatelessWidget {
  final String texto;
  final Color cor;
  const Chamada(this.texto, {super.key, this.cor = Pallet.rosaMagenta});

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: TextStyle(
        color: cor,
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

class TituloSecao extends StatelessWidget {
  final String texto;
  final Color cor;
  const TituloSecao(this.texto, {super.key, this.cor = Pallet.roxoAmeixa});

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: cor,
        height: 1.2,
      ),
    );
  }
}

// Limita a largura do conteúdo para a leitura ficar confortável
// em telas largas (navegador, tablet). No celular não muda nada.
class LarguraLeitura extends StatelessWidget {
  final Widget child;
  final double maxima;
  const LarguraLeitura({super.key, required this.child, this.maxima = 760});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxima),
        child: child,
      ),
    );
  }
}
