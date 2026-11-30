import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../app/autenticacao.dart';
import '../app/licoes.dart';
import '../app/pallet.dart';
import '../app/progresso.dart';
import '../database/api_cliente.dart';
import '../widgets/comum.dart';

// Abre o certificado se a trilha foi concluída; senão, mostra quanto falta.
void abrirCertificado(BuildContext context) {
  final progresso = Progresso.instancia;
  if (progresso.trilhaCompleta) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CertificadoTela()),
    );
    return;
  }
  final faltam = Licoes.instancia.total - progresso.totalConcluidas;
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.workspace_premium_rounded, size: 48, color: Pallet.dourado),
      title: const Text('Certificado bloqueado'),
      content: Text(
        faltam == 1
            ? 'Falta só 1 lição! Conclua todas as lições da trilha para ganhar o seu certificado digital.'
            : 'Faltam $faltam lições. Conclua todas as lições da trilha para ganhar o seu certificado digital.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}

// Dados que aparecem no certificado.
class DadosCertificado {
  final String nome;
  final String? codigo; // null quando não há servidor (testes)
  final DateTime emitidoEm;
  const DadosCertificado({required this.nome, required this.codigo, required this.emitidoEm});
}

const _meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];

String dataPorExtenso(DateTime d) => '${d.day} de ${_meses[d.month - 1]} de ${d.year}';

const _texto =
    'concluiu a trilha Empodera Digital, aprendendo sobre sororidade, empatia, '
    'respeito às diferenças, diálogo e apoio entre mulheres.';

class CertificadoTela extends StatefulWidget {
  const CertificadoTela({super.key});

  @override
  State<CertificadoTela> createState() => _CertificadoTelaState();
}

class _CertificadoTelaState extends State<CertificadoTela> {
  late Future<DadosCertificado> _dados = _buscar();
  bool _gerando = false;

  // O servidor confere se todas as lições foram feitas e devolve o código
  // do certificado (sempre o mesmo para a mesma aluna).
  Future<DadosCertificado> _buscar() async {
    final auth = Autenticacao.instancia;
    if (!auth.disponivel) {
      return DadosCertificado(nome: 'Aluna', codigo: null, emitidoEm: DateTime.now());
    }
    final r = await ApiCliente.instancia.post('/certificado') as Map<String, dynamic>;
    return DadosCertificado(
      nome: r['nome'] as String,
      codigo: r['codigo'] as String,
      emitidoEm: DateTime.parse(r['emitido_em'] as String).toLocal(),
    );
  }

  Future<void> _baixar(DadosCertificado dados) async {
    setState(() => _gerando = true);
    try {
      final bytes = await gerarPdfCertificado(dados);
      final nomeArquivo = 'certificado-empodera-digital.pdf';
      try {
        await Printing.sharePdf(bytes: bytes, filename: nomeArquivo);
      } catch (_) {
        // Onde não dá para compartilhar, abre a janela de impressão
        // (que também permite salvar como PDF).
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: nomeArquivo);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível gerar o PDF. Tente de novo.')),
      );
    } finally {
      if (mounted) setState(() => _gerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meu certificado')),
      body: FutureBuilder<DadosCertificado>(
        future: _dados,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final erro = snapshot.error;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 56, color: Pallet.roxoLogo),
                    const SizedBox(height: 12),
                    Text(
                      erro is ErroApi ? erro.mensagem : 'Algo deu errado. Tente de novo.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => setState(() => _dados = _buscar()),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
              ),
            );
          }
          final dados = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Parabéns!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Pallet.roxoAmeixa,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Você concluiu toda a trilha e ganhou o seu certificado digital.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 20),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _CertificadoVisual(dados: dados),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ElevatedButton.icon(
                    onPressed: _gerando ? null : () => _baixar(dados),
                    icon: _gerando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Icon(Icons.download_rounded),
                    label: const Text('Baixar certificado (PDF)'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Prévia do certificado na tela (o PDF segue o mesmo desenho).
class _CertificadoVisual extends StatelessWidget {
  final DadosCertificado dados;
  const _CertificadoVisual({required this.dados});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 297 / 210, // A4 deitado
      child: LayoutBuilder(
        builder: (context, limites) {
          // Tudo cresce junto com a largura do cartão.
          final u = limites.maxWidth / 100;
          return Container(
            decoration: BoxDecoration(
              color: Pallet.branco,
              borderRadius: BorderRadius.circular(u * 2),
              border: Border.all(color: Pallet.roxoAmeixa, width: u * 1.2),
            ),
            padding: EdgeInsets.all(u * 1),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(u * 1.2),
                border: Border.all(color: Pallet.rosaMagenta, width: u * 0.3),
              ),
              padding: EdgeInsets.symmetric(horizontal: u * 6, vertical: u * 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.workspace_premium_rounded, size: u * 8, color: Pallet.dourado),
                  Text(
                    'CERTIFICADO',
                    style: TextStyle(
                      fontSize: u * 5,
                      letterSpacing: u * 0.6,
                      fontWeight: FontWeight.w700,
                      color: Pallet.roxoAmeixa,
                    ),
                  ),
                  Text('Certificamos que', style: TextStyle(fontSize: u * 2.2)),
                  Text(
                    dados.nome,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: u * 5,
                      fontWeight: FontWeight.w700,
                      color: Pallet.rosaMagenta,
                    ),
                  ),
                  Text(
                    _texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: u * 2.2, height: 1.4),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dataPorExtenso(dados.emitidoEm),
                        style: TextStyle(fontSize: u * 1.8, fontWeight: FontWeight.w600),
                      ),
                      if (dados.codigo != null)
                        Pilula(texto: 'CÓDIGO ${dados.codigo}'),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

PdfColor _cor(Color c) => PdfColor.fromInt(c.toARGB32());

Future<Uint8List> gerarPdfCertificado(DadosCertificado dados) async {
  final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Quicksand-Medium.ttf'));
  final negrito = pw.Font.ttf(await rootBundle.load('assets/fonts/Quicksand-Bold.ttf'));

  final doc = pw.Document(
    title: 'Certificado Empodera Digital',
    author: 'Empodera Digital',
    theme: pw.ThemeData.withFont(base: regular, bold: negrito),
  );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      build: (context) => pw.Container(
        decoration: pw.BoxDecoration(
          color: _cor(Pallet.branco),
          border: pw.Border.all(color: _cor(Pallet.roxoAmeixa), width: 10),
          borderRadius: pw.BorderRadius.circular(16),
        ),
        padding: const pw.EdgeInsets.all(8),
        child: pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _cor(Pallet.rosaMagenta), width: 2),
            borderRadius: pw.BorderRadius.circular(10),
          ),
          padding: const pw.EdgeInsets.symmetric(horizontal: 56, vertical: 36),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'EMPODERA DIGITAL',
                style: pw.TextStyle(
                  fontSize: 14,
                  letterSpacing: 3,
                  fontWeight: pw.FontWeight.bold,
                  color: _cor(Pallet.roxoLogo),
                ),
              ),
              pw.Text(
                'CERTIFICADO',
                style: pw.TextStyle(
                  fontSize: 44,
                  letterSpacing: 6,
                  fontWeight: pw.FontWeight.bold,
                  color: _cor(Pallet.roxoAmeixa),
                ),
              ),
              pw.Text('Certificamos que', style: const pw.TextStyle(fontSize: 18)),
              pw.Text(
                dados.nome,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 38,
                  fontWeight: pw.FontWeight.bold,
                  color: _cor(Pallet.rosaMagenta),
                ),
              ),
              pw.Text(
                _texto,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 17, lineSpacing: 5),
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Emitido em ${dataPorExtenso(dados.emitidoEm)}',
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                  ),
                  if (dados.codigo != null)
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Código de verificação: ${dados.codigo}',
                          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '${ApiCliente.urlBase}/certificados/${dados.codigo}',
                          style: pw.TextStyle(fontSize: 9, color: _cor(Pallet.roxoLogo)),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return doc.save();
}
