import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/feedback_entry.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/services/biometric_service.dart';
import '../../data/services/export_service.dart';

enum OwnerStatus { initial, loading, ready, failure }

class OwnerState extends Equatable {
  const OwnerState({
    this.status = OwnerStatus.initial,
    this.entries = const <FeedbackEntry>[],
    this.error,
    this.exporting = false,
    this.lastExport,
  });

  final OwnerStatus status;
  final List<FeedbackEntry> entries;
  final String? error;
  final bool exporting;
  final ExportResult? lastExport;

  OwnerState copyWith({
    OwnerStatus? status,
    List<FeedbackEntry>? entries,
    String? error,
    bool? exporting,
    ExportResult? lastExport,
    bool clearError = false,
  }) {
    return OwnerState(
      status: status ?? this.status,
      entries: entries ?? this.entries,
      error: clearError ? null : (error ?? this.error),
      exporting: exporting ?? this.exporting,
      lastExport: lastExport ?? this.lastExport,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, entries, error, exporting, lastExport];
}

sealed class OwnerEvent {
  const OwnerEvent();
}

class OwnerStarted extends OwnerEvent {
  const OwnerStarted();
}

class OwnerRefreshRequested extends OwnerEvent {
  const OwnerRefreshRequested();
}

class OwnerExportRequested extends OwnerEvent {
  const OwnerExportRequested();
}

class OwnerErrorDismissed extends OwnerEvent {
  const OwnerErrorDismissed();
}

class OwnerBloc extends Bloc<OwnerEvent, OwnerState> {
  OwnerBloc({
    required this.repository,
    required this.biometrics,
    required this.exportService,
  }) : super(const OwnerState()) {
    on<OwnerStarted>(_onStarted);
    on<OwnerRefreshRequested>(_onRefresh);
    on<OwnerExportRequested>(_onExport);
    on<OwnerErrorDismissed>(_onErrorDismissed);
  }

  final FeedbackRepository repository;
  final BiometricService biometrics;
  final ExportService exportService;

  Future<void> _onStarted(OwnerStarted event, Emitter<OwnerState> emit) => _load(emit);

  Future<void> _onRefresh(OwnerRefreshRequested event, Emitter<OwnerState> emit) => _load(emit);

  Future<void> _load(Emitter<OwnerState> emit) async {
    emit(state.copyWith(status: OwnerStatus.loading, clearError: true));
    try {
      final List<FeedbackEntry> entries = await repository.history();
      emit(state.copyWith(status: OwnerStatus.ready, entries: entries));
    } catch (error) {
      emit(state.copyWith(status: OwnerStatus.failure, error: 'Could not load feedback.'));
    }
  }

  Future<void> _onExport(OwnerExportRequested event, Emitter<OwnerState> emit) async {
    if (state.exporting) return;
    if (state.entries.isEmpty) {
      emit(state.copyWith(error: 'There is nothing to export yet.'));
      return;
    }
    final BiometricResult gate = await biometrics.authenticate();
    if (!gate.success) {
      emit(state.copyWith(error: gate.message ?? 'Authentication failed.'));
      return;
    }
    emit(state.copyWith(exporting: true, clearError: true));
    try {
      final ExportResult result = await exportService.export(state.entries);
      emit(state.copyWith(exporting: false, lastExport: result));
    } catch (error) {
      emit(state.copyWith(exporting: false, error: 'Could not write the CSV to Downloads.'));
    }
  }

  void _onErrorDismissed(OwnerErrorDismissed event, Emitter<OwnerState> emit) {
    emit(state.copyWith(clearError: true));
  }
}
