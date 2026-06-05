import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/repositories.dart';
import '../../models/one_pager.dart';
import '../../widgets/markdown_lite.dart';

/// Gera e exibe o "Pre-Appointment One-Pager" (resumo para a consulta).
class OnePagerScreen extends ConsumerStatefulWidget {
  const OnePagerScreen({super.key});

  @override
  ConsumerState<OnePagerScreen> createState() => _OnePagerScreenState();
}

class _OnePagerScreenState extends ConsumerState<OnePagerScreen> {
  bool _loading = false;
  OnePager? _current;

  Future<void> _generate() async {
    setState(() => _loading = true);
    try {
      final result = await ref.read(onePagerRepoProvider).generate();
      setState(() => _current = result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erro ao gerar: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportPdf(String md) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Header(level: 0, text: 'Resumo para a consulta'),
          pw.Paragraph(text: md),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (f) => doc.save());
  }

  @override
  Widget build(BuildContext context) {
    final md = _current?.contentMd;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _loading ? null : _generate,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(_loading ? 'Gerando…' : 'Gerar resumo'),
                ),
              ),
              if (md != null) ...[
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  onPressed: () => _exportPdf(md),
                  icon: const Icon(Icons.picture_as_pdf),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: md == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Gere um resumo de 1 página com semana atual, tendências do '
                      'corpo, sintomas e perguntas para levar na consulta.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : MarkdownLite(md),
        ),
      ],
    );
  }
}
