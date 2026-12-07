import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/scan_repository.dart';
import '../../state/scan_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  File? _image;

  Future<void> _pick() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;
    setState(() => _image = File(path));
  }

  Future<void> _analyse() async {
    final image = _image;
    if (image == null) return;
    final controller = context.read<ScanController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final result = await controller.analyse(image);
      if (!mounted) return;
      setState(() => _image = null);
      navigator.push(MaterialPageRoute(
        builder: (_) => ResultScreen(scan: result, localImage: image),
      ));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final analysing = context.select<ScanController, bool>((c) => c.analysing);

    return Scaffold(
      appBar: AppBar(title: const Text('New scan')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Select a B-mode ultrasound image of the liver. The image is sent to the '
                'analysis server and checked for signs of hepatic steatosis.',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: Space.md),
              Expanded(
                child: _image == null
                    ? _EmptyPicker(onTap: analysing ? null : _pick)
                    : _Preview(image: _image!, onChange: analysing ? null : _pick),
              ),
              const SizedBox(height: Space.md),
              const _Requirements(),
              const SizedBox(height: Space.md),
              FilledButton(
                onPressed: (_image == null || analysing) ? null : _analyse,
                child: analysing
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.inkFaint),
                          ),
                          SizedBox(width: 12),
                          Text('Analysing…'),
                        ],
                      )
                    : const Text('Analyse image'),
              ),
              if (analysing) ...[
                const SizedBox(height: Space.sm),
                Text(
                  'The first request after a pause can take up to a minute while the server starts.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.inkFaint),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPicker extends StatelessWidget {
  const _EmptyPicker({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.radius),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_photo_alternate_outlined, size: 28, color: AppColors.accent),
              const SizedBox(height: Space.sm),
              Text('Choose image', style: textTheme.titleSmall),
              const SizedBox(height: 2),
              Text('JPEG or PNG from your device',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.inkFaint)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.image, required this.onChange});
  final File image;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Space.radius),
            child: Container(
              color: Colors.black,
              child: Image.file(image, fit: BoxFit.contain),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onChange,
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Use a different image'),
          ),
        ),
      ],
    );
  }
}

class _Requirements extends StatelessWidget {
  const _Requirements();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkMuted);
    Widget item(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(Icons.check, size: 14, color: AppColors.inkFaint),
              ),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(text, style: style)),
            ],
          ),
        );

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('For a reliable result'),
          item('Full, unedited export from the scanner, not a photo of the screen.'),
          item('Liver parenchyma in view; avoid images with large vessels or annotations.'),
          item('Remove patient names and IDs before uploading.'),
        ],
      ),
    );
  }
}
