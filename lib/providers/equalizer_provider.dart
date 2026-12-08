import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/custom_eq.dart';
import '../models/eq_band.dart';
import '../services/audiophile_audio_handler.dart';
import '../services/database_service.dart';
import 'app_providers.dart';

/// State for the custom-only 10-band Parametric Equalizer.
/// No built-in presets exist — users create, edit, select, and delete their own EQs.
class EqualizerState {
  const EqualizerState({
    this.savedEqs = const [],
    this.selectedEqId,
    required this.workingEq,
    this.eqEnabled = false,
    this.hasUnsavedChanges = false,
  });

  final List<CustomEq> savedEqs;
  final String? selectedEqId;
  final CustomEq workingEq;
  final bool eqEnabled;
  final bool hasUnsavedChanges;

  CustomEq? get selectedSavedEq {
    if (selectedEqId == null) return null;
    for (final eq in savedEqs) {
      if (eq.id == selectedEqId) return eq;
    }
    return null;
  }

  EqualizerState copyWith({
    List<CustomEq>? savedEqs,
    String? selectedEqId,
    bool clearSelected = false,
    CustomEq? workingEq,
    bool? eqEnabled,
    bool? hasUnsavedChanges,
  }) {
    return EqualizerState(
      savedEqs: savedEqs ?? this.savedEqs,
      selectedEqId:
          clearSelected ? null : (selectedEqId ?? this.selectedEqId),
      workingEq: workingEq ?? this.workingEq,
      eqEnabled: eqEnabled ?? this.eqEnabled,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
    );
  }
}

class EqualizerNotifier extends StateNotifier<EqualizerState> {
  EqualizerNotifier({
    required DatabaseService db,
    required AudiophileAudioHandler handler,
  })  : _db = db,
        _handler = handler,
        super(EqualizerState(workingEq: CustomEq.emptyDraft())) {
    _load();
  }

  static const _enabledPrefKey = 'music_library_eq_enabled';
  static const _activeIdPrefKey = 'music_library_active_eq_id';

  final DatabaseService _db;
  final AudiophileAudioHandler _handler;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await _db.getAllCustomEqs();
    final enabled = prefs.getBool(_enabledPrefKey) ?? false;
    final lastId = prefs.getString(_activeIdPrefKey);

    CustomEq? matched;
    if (lastId != null) {
      for (final eq in saved) {
        if (eq.id == lastId) {
          matched = eq;
          break;
        }
      }
    }

    state = state.copyWith(
      savedEqs: saved,
      selectedEqId: matched?.id,
      workingEq: matched ?? CustomEq.emptyDraft(),
      eqEnabled: enabled && matched != null,
      hasUnsavedChanges: false,
    );

    await _pushLiveToPlayer();
  }

  Future<void> _pushLiveToPlayer() async {
    await _handler.applyCustomEq(
      state.workingEq,
      enabled: state.eqEnabled,
    );
  }

  Future<void> toggleEnabled(bool enabled) async {
    state = state.copyWith(eqEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledPrefKey, enabled);
    await _pushLiveToPlayer();
  }

  Future<void> selectSavedEq(CustomEq eq) async {
    state = state.copyWith(
      selectedEqId: eq.id,
      workingEq: eq,
      eqEnabled: true,
      hasUnsavedChanges: false,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeIdPrefKey, eq.id);
    await prefs.setBool(_enabledPrefKey, true);
    await _pushLiveToPlayer();
  }

  Future<void> setBandGain(int index, double gainDb) async {
    if (index < 0 || index >= state.workingEq.bands.length) return;
    final updatedBands = List<EqBand>.from(state.workingEq.bands);
    updatedBands[index] = updatedBands[index].copyWith(gainDb: gainDb);
    state = state.copyWith(
      workingEq: state.workingEq.copyWith(
        bands: updatedBands,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      eqEnabled: true,
      hasUnsavedChanges: true,
    );
    await _pushLiveToPlayer();
  }

  Future<void> setManualPreamp(double preampDb) async {
    state = state.copyWith(
      workingEq: state.workingEq.copyWith(
        manualPreampDb: preampDb.clamp(-12.0, 6.0),
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      hasUnsavedChanges: true,
    );
    await _pushLiveToPlayer();
  }

  Future<void> toggleAutoPreamp(bool enabled) async {
    state = state.copyWith(
      workingEq: state.workingEq.copyWith(
        autoPreampEnabled: enabled,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      hasUnsavedChanges: true,
    );
    await _pushLiveToPlayer();
  }

  Future<void> toggleLimiter(bool enabled) async {
    state = state.copyWith(
      workingEq: state.workingEq.copyWith(
        limiterEnabled: enabled,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      hasUnsavedChanges: true,
    );
    await _pushLiveToPlayer();
  }

  Future<void> resetWorkingToFlat() async {
    state = state.copyWith(
      workingEq: state.workingEq.copyWith(
        bands: EqBand.flatBands(),
        manualPreampDb: 0.0,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      hasUnsavedChanges: state.selectedEqId != null,
    );
    await _pushLiveToPlayer();
  }

  /// Creates a brand-new user-named Custom EQ from the current 10-band sliders.
  Future<CustomEq> createCustomEq(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final newEq = state.workingEq.copyWith(
      id: 'eq_$now',
      name: name.trim(),
      createdAtMs: now,
      updatedAtMs: now,
    );
    await _db.saveCustomEq(newEq);
    final all = await _db.getAllCustomEqs();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeIdPrefKey, newEq.id);
    await prefs.setBool(_enabledPrefKey, true);

    state = state.copyWith(
      savedEqs: all,
      selectedEqId: newEq.id,
      workingEq: newEq,
      eqEnabled: true,
      hasUnsavedChanges: false,
    );
    await _pushLiveToPlayer();
    return newEq;
  }

  /// Updates the currently selected Custom EQ in place.
  Future<void> updateSelectedEq() async {
    final activeId = state.selectedEqId;
    if (activeId == null) return;
    final updated = state.workingEq.copyWith(
      id: activeId,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.saveCustomEq(updated);
    final all = await _db.getAllCustomEqs();
    state = state.copyWith(
      savedEqs: all,
      workingEq: updated,
      hasUnsavedChanges: false,
    );
  }

  /// Deletes a user-created Custom EQ.
  Future<void> deleteCustomEq(String id) async {
    await _db.deleteCustomEq(id);
    final all = await _db.getAllCustomEqs();
    final wasSelected = state.selectedEqId == id;

    if (wasSelected) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeIdPrefKey);
      state = state.copyWith(
        savedEqs: all,
        clearSelected: true,
        workingEq: CustomEq.emptyDraft(),
        eqEnabled: false,
        hasUnsavedChanges: false,
      );
      await _pushLiveToPlayer();
    } else {
      state = state.copyWith(savedEqs: all);
    }
  }
}

final equalizerProvider =
    StateNotifierProvider<EqualizerNotifier, EqualizerState>((ref) {
  return EqualizerNotifier(
    db: ref.watch(databaseServiceProvider),
    handler: ref.watch(audioHandlerProvider),
  );
});
