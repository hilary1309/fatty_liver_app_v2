import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/scan_repository.dart';
import '../../data/scan_result.dart';
import '../../state/scan_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/result_widgets.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<ScanController>();
      if (controller.historyStatus == LoadStatus.idle) controller.loadHistory();
    });
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Delete this scan?'),
        content: const Text('The image and its result will be removed from the server.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _delete(ScanResult scan) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ScanController>().delete(scan);
      messenger.showSnackBar(const SnackBar(content: Text('Scan deleted')));
    } on AppException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ScanController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: controller.historyStatus == LoadStatus.loading ? null : controller.loadHistory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: _body(controller)),
    );
  }

  Widget _body(ScanController controller) {
    final items = controller.history;

    if (controller.historyStatus == LoadStatus.loading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (controller.historyStatus == LoadStatus.failed && items.isEmpty) {
      return StateMessage(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load history',
        body: controller.historyError ?? 'Please try again.',
        actionLabel: 'Try again',
        onAction: controller.loadHistory,
      );
    }
    if (items.isEmpty) {
      return StateMessage(
        icon: Icons.inbox_outlined,
        title: 'No scans yet',
        body: 'Images you analyse will be listed here.',
        actionLabel: 'Refresh',
        onAction: controller.loadHistory,
      );
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: controller.loadHistory,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.xl),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
        itemBuilder: (context, i) {
          final scan = items[i];
          return Dismissible(
            key: ValueKey(scan.id),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => _confirmDelete(context),
            onDismissed: (_) => _delete(scan),
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: Space.lg),
              decoration: BoxDecoration(
                color: const Color(0x14B3261E),
                borderRadius: BorderRadius.circular(Space.radius),
              ),
              child: const Icon(Icons.delete_outline, color: AppColors.danger),
            ),
            child: _HistoryTile(
              scan: scan,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ResultScreen(scan: scan)),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.scan, required this.onTap});
  final ScanResult scan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final date = scan.timestamp == null
        ? 'Date unknown'
        : DateFormat('d MMM yyyy · HH:mm').format(scan.timestamp!.toLocal());

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Space.radius),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ScanImage(url: scan.imageUrl, width: 56, height: 56, radius: 6),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        OutcomeTag(scan),
                        const Spacer(),
                        if (scan.warning != null)
                          const Padding(
                            padding: EdgeInsets.only(right: 4),
                            child: Icon(Icons.error_outline, size: 16, color: AppColors.caution),
                          ),
                        Text(
                          formatPercent(scan.probabilityFatty),
                          style: textTheme.titleSmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(date, style: textTheme.bodySmall?.copyWith(color: AppColors.inkMuted)),
                  ],
                ),
              ),
              const SizedBox(width: Space.xs),
              const Icon(Icons.chevron_right, color: AppColors.inkFaint, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
