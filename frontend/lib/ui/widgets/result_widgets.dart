import 'package:flutter/material.dart';

import '../../config.dart';
import '../../data/scan_result.dart';
import '../theme.dart';

String formatPercent(double? value) => value == null ? '—' : '${(value * 100).toStringAsFixed(0)}%';

/// Compact coloured tag showing the outcome of a scan.
class OutcomeTag extends StatelessWidget {
  const OutcomeTag(this.scan, {super.key});
  final ScanResult scan;

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    final String text;
    if (!scan.isCurrentModel) {
      fg = AppColors.inkMuted;
      bg = AppColors.canvas;
      text = 'Legacy';
    } else if (scan.fattySuspected) {
      fg = AppColors.positive;
      bg = AppColors.positiveSoft;
      text = 'Suspected';
    } else {
      fg = AppColors.negative;
      bg = AppColors.negativeSoft;
      text = 'Not detected';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Horizontal scale from 0 to 100% with a marker for the model output
/// and a tick for the decision threshold.
class ProbabilityScale extends StatelessWidget {
  const ProbabilityScale({super.key, required this.probability});
  final double probability;

  @override
  Widget build(BuildContext context) {
    final p = probability.clamp(0.0, 1.0);
    final suspected = p >= AppConfig.threshold;
    final markerColor = suspected ? AppColors.positive : AppColors.negative;
    final caption = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.inkFaint);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 22,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(3)),
                ),
                Container(
                  width: w * p,
                  height: 6,
                  decoration: BoxDecoration(color: markerColor, borderRadius: BorderRadius.circular(3)),
                ),
                Positioned(
                  left: w * AppConfig.threshold - 1,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: AppColors.ink),
                ),
              ],
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text('0%', style: caption),
            const Spacer(),
            Text('Threshold ${formatPercent(AppConfig.threshold)}', style: caption),
            const Spacer(),
            Text('100%', style: caption),
          ],
        ),
      ],
    );
  }
}

/// Network image with a neutral placeholder; never throws on a missing URL.
class ScanImage extends StatelessWidget {
  const ScanImage({super.key, required this.url, this.height, this.width, this.radius = Space.radius});

  final String? url;
  final double? height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      color: const Color(0xFF1B1D20),
      alignment: Alignment.center,
      child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF6B7079), size: 20),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? placeholder
          : Image.network(
              url!,
              height: height,
              width: width,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
            ),
    );
  }
}
