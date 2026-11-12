import 'package:flutter/material.dart';

import '../app/pallet.dart';
import 'comum_vd.dart';

// Parte "Ajuda" da aba Proteção: telefones e sites de apoio.
class AjudaVD extends StatelessWidget {
  const AjudaVD({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      children: [
        LarguraLeitura(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                decoration: BoxDecoration(
                  color: Pallet.roxoAmeixa,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Chamada('Você não está sozinha', cor: Pallet.verdeAguaClaro),
                            SizedBox(height: 6),
                            TituloSecao('Precisa de ajuda? Procure apoio.', cor: Pallet.branco),
                            SizedBox(height: 8),
                            Text(
                              'Se estiver em perigo, procure um local seguro e peça ajuda '
                              'a alguém de confiança.',
                              style: TextStyle(color: Pallet.lavanda, fontSize: 14, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Image.asset(PersonagensVD.adaAcolhimento, height: 120),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _contato(context, '190', 'Polícia Militar',
                  'Em situação de emergência ou perigo imediato.', 'tel:190',
                  emergencia: true),
              _contato(context, '180', 'Central de Atendimento à Mulher',
                  'Orientação e acolhimento, gratuitamente, 24 horas.', 'tel:180'),
              _contato(context, '181', 'Disque-Denúncia do Paraná',
                  'Canal para denúncias no estado do Paraná.', 'tel:181'),
              _contato(context, '', 'SaferNet Brasil',
                  'Informação e apoio sobre violações de direitos na internet.',
                  'https://new.safernet.org.br/'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _contato(BuildContext context, String numero, String nome, String texto,
      String link, {bool emergencia = false}) {
    final ligacao = link.startsWith('tel:');
    final corTexto = emergencia ? Pallet.branco : Pallet.textoEscuro;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: emergencia ? Pallet.rosaMagenta : Pallet.branco,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => abrirLink(context, link),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: emergencia ? Pallet.branco : Pallet.lavanda,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: numero.isEmpty
                      ? const Icon(Icons.public_rounded, size: 30, color: Pallet.rosaMagenta)
                      : Text(
                          numero,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Pallet.rosaMagenta,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: emergencia ? Pallet.branco : Pallet.roxoAmeixa,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(texto, style: TextStyle(fontSize: 13, height: 1.35, color: corTexto)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  ligacao ? Icons.call_rounded : Icons.open_in_new_rounded,
                  color: emergencia ? Pallet.branco : Pallet.verdeAgua,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
