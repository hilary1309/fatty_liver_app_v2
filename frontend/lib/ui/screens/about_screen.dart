import 'package:flutter/material.dart';

import '../../config.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final body = textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted);

    Widget paragraph(String text) => Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: Text(text, style: body),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.xl),
          children: [
            Text(AppConfig.appName, style: textTheme.titleLarge),
            const SizedBox(height: Space.xs),
            Text('Research prototype · version ${AppConfig.appVersion}',
                style: textTheme.bodySmall?.copyWith(color: AppColors.inkFaint)),
            const SizedBox(height: Space.lg),
            const Notice(title: 'Not a diagnostic device', text: AppConfig.disclaimer, tone: NoticeTone.caution),
            const SizedBox(height: Space.lg),
            const SectionLabel('How it works'),
            paragraph(
              'The image is sent to a server, cropped to the ultrasound sector and resized to '
              '224 × 224 pixels. A MobileNetV2 network then estimates the probability of hepatic '
              'steatosis (more than 5% fat on biopsy).',
            ),
            paragraph(
              'Scores at or above ${(AppConfig.threshold * 100).round()}% are reported as '
              '"fatty liver suspected". The score is a model output, not a fat percentage.',
            ),
            const SizedBox(height: Space.md),
            const SectionLabel('Training data'),
            paragraph(
              'Public dataset of 550 images from 55 patients with biopsy-confirmed fat content, '
              'acquired with a single ultrasound system. Performance was measured with '
              'patient-level cross-validation.',
            ),
            const SizedBox(height: Space.md),
            const SectionLabel('Known limitations'),
            paragraph('• Images from other scanners, presets or probes may give unreliable results.'),
            paragraph('• Mild steatosis (roughly 5–20% fat) is the most common source of missed cases.'),
            paragraph('• Screenshots, cropped images or images with annotations reduce accuracy.'),
            const SizedBox(height: Space.md),
            const SectionLabel('Your data'),
            paragraph(
              'Uploaded images and results are stored on the analysis server so they appear in '
              'History. Delete a scan by swiping it to the left. Do not upload images that contain '
              'patient-identifying information.',
            ),
          ],
        ),
      ),
    );
  }
}
