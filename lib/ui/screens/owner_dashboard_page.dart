import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../core/di/service_locator.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/feedback_entry.dart';
import '../../data/models/media_attachment.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/export_service.dart';
import '../../logic/owner/owner_bloc.dart';
import '../widgets/field_decoration.dart';
import '../widgets/primary_button.dart';

/// Device-owner only view: every report on this device, and the CSV export
/// that sits behind the biometric prompt.
class OwnerDashboardPage extends StatelessWidget {
  const OwnerDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OwnerBloc>(
      create: (BuildContext context) => OwnerBloc(
        repository: locator<FeedbackRepository>(),
        biometrics: locator<BiometricService>(),
        exportService: locator<ExportService>(),
      )..add(const OwnerStarted()),
      child: const _OwnerDashboardView(),
    );
  }
}

class _OwnerDashboardView extends StatelessWidget {
  const _OwnerDashboardView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OwnerBloc, OwnerState>(
      listenWhen: (OwnerState previous, OwnerState current) =>
          previous.error != current.error || previous.lastExport != current.lastExport,
      listener: (BuildContext context, OwnerState state) {
        final String? error = state.error;
        if (error != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(error),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
        }
        final ExportResult? export = state.lastExport;
        if (export != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Saved ${export.fileName} to Downloads'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.success,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
        }
      },
      builder: (BuildContext context, OwnerState state) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 8,
            title: const Text(
              'Feedback dashboard',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => context.read<OwnerBloc>().add(const OwnerRefreshRequested()),
                icon: const Icon(Icons.refresh, color: AppColors.muted),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(child: _body(context, state)),
                if (state.entries.isNotEmpty) _exportBar(context, state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, OwnerState state) {
    if (state.status == OwnerStatus.loading && state.entries.isEmpty) {
      return const Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primary),
        ),
      );
    }
    if (state.entries.isEmpty) {
      return const _EmptyState();
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => context.read<OwnerBloc>().add(const OwnerRefreshRequested()),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: state.entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (BuildContext context, int index) => _EntryCard(entry: state.entries[index]),
      ),
    );
  }

  Widget _exportBar(BuildContext context, OwnerState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.fingerprint, size: 17, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${state.entries.length} report${state.entries.length == 1 ? '' : 's'} stored on this device. Export asks for your fingerprint or PIN.',
                  style: const TextStyle(fontSize: 12, height: 1.4, color: AppColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Export CSV to Downloads',
            icon: Icons.file_download_outlined,
            loading: state.exporting,
            onPressed: state.exporting
                ? null
                : () => context.read<OwnerBloc>().add(const OwnerExportRequested()),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final FeedbackEntry entry;

  @override
  Widget build(BuildContext context) {
    final String when = DateFormat('d MMM yyyy, h:mm a').format(entry.createdAt);
    final int videoCount = entry.media.where((MediaAttachment m) => m.isVideo).length;
    final int imageCount = entry.media.length - videoCount;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                height: 34,
                width: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.softPrimary,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  _initials(entry.submitterName),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.submitterName,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      entry.submitterEmail,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(
                when,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            entry.description,
            style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _MetaChip(icon: Icons.call_outlined, label: entry.submitterContact),
              if (imageCount > 0) ...<Widget>[
                const SizedBox(width: 8),
                _MetaChip(icon: Icons.image_outlined, label: '$imageCount'),
              ],
              if (videoCount > 0) ...<Widget>[
                const SizedBox(width: 8),
                _MetaChip(icon: Icons.videocam_outlined, label: '$videoCount'),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final List<String> parts = name.trim().split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12.5, color: AppColors.muted),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              height: 84,
              width: 84,
              decoration: BoxDecoration(
                color: AppColors.softPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.inbox_outlined, color: AppColors.primary, size: 34),
            ),
            const SizedBox(height: 20),
            Text(
              'No feedback yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Reports submitted on this device show up here, ready to export as a CSV.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            const NoticeBanner(
              message: 'The export writes feedback_export_<timestamp>.csv into your Downloads folder.',
            ),
          ],
        ),
      ),
    );
  }
}
