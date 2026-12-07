import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config.dart';
import '../../data/scan_result.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/result_widgets.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.scan, this.localImage});

  final ScanResult scan;

  /// The file just analysed, shown instead of downloading it again.
  final File? localImage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final suspected = scan.fattySuspected;
    final p = scan.probabilityFatty;
    final headline = !scan.isCurrentModel
        ? scan.label
        : suspected
            ? 'Fatty liver suspected'
            : 'No fatty liver detected';
    final headlineColor = !scan.isCurrentModel
        ? AppColors.ink
        : suspected
            ? AppColors.positive
            : AppColors.negative;

    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.xl),
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: localImage != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(Space.radius),
                      child: Container(
                        color: Colors.black,
                        child: Image.file(localImage!, fit: BoxFit.contain),
                      ),
                    )
                  : ScanImage(url: scan.imageUrl),
            ),
            const SizedBox(height: Space.lg),
            Text(headline, style: textTheme.headlineSmall?.copyWith(color: headlineColor)),
            const SizedBox(height: Space.xs),
            Text(
              scan.isCurrentModel
                  ? 'Model output ${formatPercent(p)} probability of steatosis.'
                  : 'This scan was analysed by an earlier model and has no probability score.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
            ),
            if (p != null) ...[
              const SizedBox(height: Space.md),
              ProbabilityScale(probability: p),
            ],
            if (scan.warning != null) ...[
              const SizedBox(height: Space.lg),
              Notice(title: 'Check the image', text: scan.warning!, tone: NoticeTone.caution),
            ],
            if (scan.advice != null) ...[
              const SizedBox(height: Space.lg),
              const SectionLabel('Next step'),
              Text(scan.advice!, style: textTheme.bodyMedium),
            ],
            const SizedBox(height: Space.lg),
            const SectionLabel('Details'),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
              child: Column(
                children: [
                  KeyValueRow('Probability', formatPercent(p)),
                  const Divider(height: 1),
                  KeyValueRow('Confidence in result', formatPercent(scan.confidence)),
                  const Divider(height: 1),
                  KeyValueRow(
                    'Analysed',
                    scan.timestamp == null
                        ? '—'
                        : DateFormat('d MMM yyyy, HH:mm').format(scan.timestamp!.toLocal()),
                  ),
                  const Divider(height: 1),
                  KeyValueRow('Model', scan.modelVersion ?? 'Earlier version'),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            const Notice(text: AppConfig.disclaimer),
          ],
        ),
      ),
    );
  }
}
