import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/custom_eq.dart';
import '../models/eq_band.dart';
import '../providers/equalizer_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/studio_eq_fader.dart';

/// Clean Poweramp-style 10-band Custom Equalizer:
/// - No built-in presets; users create, select, update, and delete their own EQs.
/// - Clean Preamp + 10 vertical sliders with hairline separation and clip protection.
class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final state = ref.watch(equalizerProvider);
    final notifier = ref.read(equalizerProvider.notifier);
    final eq = state.workingEq;

    final content = SafeArea(
      bottom: !embedded,
      child: Column(
        children: [
          // Top Poweramp-style header
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                if (!embedded)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                Text(
                  'Equalizer',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => notifier.toggleEnabled(!state.eqEnabled),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color:
                          state.eqEnabled ? c.accent : c.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      state.eqEnabled ? 'ON' : 'OFF',
                      style: AppTheme.mono(
                        color: state.eqEnabled
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? Colors.black
                                : Colors.white)
                            : c.textSecondary,
                        size: 11,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => notifier.resetWorkingToFlat(),
                  child: Text(
                    'Reset',
                    style: TextStyle(color: c.textSecondary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // Custom EQ selector bar: Dropdown + Create (+) + Delete (Trash)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: c.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        isExpanded: true,
                        value: state.selectedEqId,
                        dropdownColor: c.surface,
                        hint: Text(
                          state.savedEqs.isEmpty
                              ? 'No saved EQs'
                              : 'Select custom EQ...',
                          style: TextStyle(
                              fontSize: 13, color: c.textSecondary),
                        ),
                        items: state.savedEqs
                            .map(
                              (saved) => DropdownMenuItem<String?>(
                                value: saved.id,
                                child: Text(
                                  saved.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: c.textPrimary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          final found = state.savedEqs
                              .where((e) => e.id == id)
                              .toList();
                          if (found.isNotEmpty) {
                            notifier.selectSavedEq(found.first);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (state.selectedEqId != null && state.hasUnsavedChanges)
                  IconButton(
                    tooltip: 'Save changes',
                    onPressed: () async {
                      await notifier.updateSelectedEq();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Saved "${eq.name}"')),
                        );
                      }
                    },
                    icon: Icon(Icons.check_rounded, color: c.textPrimary),
                  ),
                IconButton(
                  tooltip: 'Create EQ',
                  onPressed: () => _showCreateDialog(context, ref),
                  icon: Icon(Icons.add_rounded, color: c.textPrimary),
                ),
                IconButton(
                  tooltip: 'Delete EQ',
                  onPressed: state.selectedSavedEq == null
                      ? null
                      : () => _confirmDelete(
                          context, ref, state.selectedSavedEq!),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: state.selectedSavedEq == null
                        ? c.textMuted
                        : c.clipRed,
                  ),
                ),
              ],
            ),
          ),

          // Main Poweramp Fader Area: Preamp + 10 ISO Bands
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 20, 10, 14),
              child: Row(
                children: [
                  // Preamp column separated by subtle hairline
                  Container(
                    padding: const EdgeInsets.only(right: 8),
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      border:
                          Border(right: BorderSide(color: c.border, width: 1)),
                    ),
                    child: SizedBox(
                      width: 34,
                      child: StudioEqFader(
                        band: EqBand(
                          frequencyHz: 0,
                          gainDb: eq.manualPreampDb,
                        ),
                        enabled: state.eqEnabled,
                        onChanged: (val) => notifier.setManualPreamp(val),
                      ),
                    ),
                  ),
                  // 10 ISO Frequency Bands
                  ...List.generate(eq.bands.length, (i) {
                    return Expanded(
                      child: StudioEqFader(
                        band: eq.bands[i],
                        enabled: state.eqEnabled,
                        onChanged: (g) => notifier.setBandGain(i, g),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Minimal Preamp & Limiter Footer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border, width: 1)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Auto preamp clip protection (${eq.effectivePreampDb.toStringAsFixed(1)} dB)',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                    ),
                    Switch(
                      value: eq.autoPreampEnabled,
                      onChanged: (v) => notifier.toggleAutoPreamp(v),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Peak limiter (-0.1 dBFS)',
                        style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                      ),
                    ),
                    Switch(
                      value: eq.limiterEnabled,
                      onChanged: (v) => notifier.toggleLimiter(v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (embedded) return content;
    return Scaffold(body: content);
  }

  Future<void> _showCreateDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create EQ'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'EQ name'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await ref.read(equalizerProvider.notifier).createCustomEq(name.trim());
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    CustomEq eq,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete EQ'),
        content: Text('Delete "${eq.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(equalizerProvider.notifier).deleteCustomEq(eq.id);
    }
  }
}
