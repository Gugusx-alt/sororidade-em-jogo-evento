import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_vd.dart';

// Parte "Provas" da aba Proteção: como guardar registros com segurança.
class ProvasVD extends StatelessWidget {
  const ProvasVD({super.key});

  static const _passos = [
    (
      Icons.screenshot_rounded,
      'Tire prints',
      'Registre mensagens, ameaças, comentários e perfis. Deixe visíveis o nome do perfil, '
          'a data e o horário.',
    ),
    (
      Icons.link_rounded,
      'Salve os links',
      'Copie o endereço da publicação, do perfil ou da página onde aconteceu.',
    ),
    (
      Icons.lock_rounded,
      'Guarde uma cópia segura',
      'Use uma conta ou um local que a pessoa agressora não consiga acessar.',
    ),
    (
      Icons.edit_note_rounded,
      'Anote o que aconteceu',
      'Registre a data, o horário, a plataforma e o contexto, sem alterar o conteúdo.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      children: [
        LarguraLeitura(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Chamada('Guarde com segurança'),
                        SizedBox(height: 6),
                        TituloSecao('Como guardar provas digitais?'),
                        SizedBox(height: 8),
                        Text(
                          'Quando for seguro, guarde os registros do que aconteceu. '
                          'Sua segurança vem primeiro.',
                          style: TextStyle(fontSize: 15, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Image.asset(PersonagensVD.hedyProvas, height: 130),
                ],
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < _passos.length; i++) _passo(i),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Pallet.lavanda,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Pallet.roxoLogo.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.health_and_safety_rounded, color: Pallet.rosaMagenta),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Não se coloque em risco para conseguir provas. Peça apoio a uma '
                        'pessoa de confiança. Se houver conteúdo íntimo de menores de 18 '
                        'anos, não peça, baixe nem encaminhe arquivos; busque apoio para '
                        'registrar links, perfis e mensagens.',
                        style: TextStyle(fontSize: 14, height: 1.45, color: Pallet.roxoAmeixa),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _passo(int i) {
    final (icone, titulo, texto) = _passos[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Pallet.rosaMagenta,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: Pallet.branco),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Passo ${i + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Pallet.rosaMagenta,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Pallet.roxoAmeixa,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(texto, style: const TextStyle(fontSize: 14, height: 1.4)),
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
