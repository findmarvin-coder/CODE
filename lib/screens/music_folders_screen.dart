import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../services/android_media_store_service.dart';
import '../theme/app_theme.dart';

/// Poweramp-style Android Music Folders selector.
/// Discovers real audio folders across internal storage & SD cards via Android MediaStore,
/// plus supports adding any folder via Android's native SAF directory picker.
class MusicFoldersScreen extends ConsumerStatefulWidget {
  const MusicFoldersScreen({super.key});

  @override
  ConsumerState<MusicFoldersScreen> createState() => _MusicFoldersScreenState();
}

class _MusicFoldersScreenState extends ConsumerState<MusicFoldersScreen> {
  List<AudioFolderInfo> _discovered = const [];
  final Set<String> _selectedPaths = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFolders();
  }

  Future<void> _loadFolders() async {
    setState(() => _loading = true);
    final saved = ref.read(libraryProvider).customFolders;
    final found =
        await ref.read(libraryProvider.notifier).discoverDeviceFolders();

    // Merge discovered MediaStore folders with any manually saved SAF paths
    final byPath = <String, AudioFolderInfo>{
      for (final f in found) f.path: f,
    };
    for (final path in saved) {
      byPath.putIfAbsent(
        path,
        () => AudioFolderInfo(
          path: path,
          name: path.split('/').where((s) => s.isNotEmpty).lastOrNull ?? path,
          trackCount: 0,
        ),
      );
    }

    final merged = byPath.values.toList()
      ..sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));

    if (mounted) {
      setState(() {
        _discovered = merged;
        _selectedPaths
          ..clear()
          ..addAll(saved);
        _loading = false;
      });
    }
  }

  Future<void> _addCustomFolder() async {
    final picked =
        await ref.read(libraryProvider.notifier).pickAdditionalFolder();
    if (picked == null || picked.isEmpty) return;

    final normalized = picked.replaceAll(RegExp(r'/+$'), '');
    setState(() {
      _selectedPaths.add(normalized);
      if (!_discovered.any((f) => f.path == normalized)) {
        final parts = normalized.split('/').where((s) => s.isNotEmpty).toList();
        _discovered = [
          ..._discovered,
          AudioFolderInfo(
            path: normalized,
            name: parts.isNotEmpty ? parts.last : normalized,
            trackCount: 0,
          ),
        ]..sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
      }
    });
  }

  Future<void> _saveAndScan() async {
    await ref
        .read(libraryProvider.notifier)
        .saveSelectedFoldersAndScan(_selectedPaths.toList());
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.studio;
    final lib = ref.watch(libraryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Music Folders'),
        actions: [
          IconButton(
            tooltip: 'Add Folder (Android Picker)',
            onPressed: _addCustomFolder,
            icon: const Icon(Icons.create_new_folder_outlined, size: 21),
          ),
          IconButton(
            tooltip: 'Refresh Folders',
            onPressed: _loading ? null : _loadFolders,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedPaths.isEmpty
                        ? 'All Android audio folders will be scanned'
                        : '${_selectedPaths.length} folder(s) selected',
                    style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                  ),
                ),
                if (_selectedPaths.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _selectedPaths.clear()),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'All Folders',
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          if (lib.permissionDenied)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border, width: 1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Audio permission (READ_MEDIA_AUDIO) is required to list folders.',
                      style: TextStyle(fontSize: 12.5, color: c.clipRed),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(permissionServiceProvider)
                        .openSystemSettings(),
                    child: const Text('Settings'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : _discovered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'No audio folders detected yet.',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap the folder icon above to grant access to a folder on internal storage or SD card.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _discovered.length,
                        itemBuilder: (context, index) {
                          final folder = _discovered[index];
                          final checked = _selectedPaths.contains(folder.path);
                          return CheckboxListTile(
                            value: checked,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: c.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              folder.path,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.textSecondary,
                              ),
                            ),
                            secondary: folder.trackCount > 0
                                ? Text(
                                    '${folder.trackCount}',
                                    style: AppTheme.mono(
                                      color: c.textMuted,
                                      size: 12,
                                    ),
                                  )
                                : null,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) {
                                  _selectedPaths.add(folder.path);
                                } else {
                                  _selectedPaths.remove(folder.path);
                                }
                              });
                            },
                          );
                        },
                      ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border, width: 1)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _addCustomFolder,
                      child: const Text('Add Folder'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: lib.isScanning ? null : _saveAndScan,
                      child: Text(
                        lib.isScanning ? 'Scanning...' : 'Save & Scan',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _SafeLast on Iterable<String> {
  String? get lastOrNull => isEmpty ? null : last;
}
