import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/list_row.dart';
import '../../../core/widgets/row_group.dart';
import '../application/auto_import.dart';
import '../application/library_providers.dart';
import '../application/watched_folder_access.dart';
import '../data/backup_folder_access.dart';
import '../domain/watched_folder.dart';
import 'library_flows.dart';

/// Which folders new memes are taken from, and what happens to the files.
class AutoImportPage extends ConsumerWidget {
  const AutoImportPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const AutoImportPage());

  Future<void> _addAlbum(BuildContext context, WidgetRef ref) async {
    final access = ref.read(watchedFolderAccessProvider);
    if (!await access.requestAlbumAccess()) {
      if (context.mounted) {
        showMessage(context, 'Allow access to all photos to watch albums');
      }
      return;
    }
    final albums = await access.albums();
    if (!context.mounted) return;
    final album = await showModalBottomSheet<Album>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _AlbumSheet(albums: albums),
    );
    if (album == null || !context.mounted) return;
    await _watch(
      context,
      ref,
      WatchedFolder(id: album.id, label: album.label, isAlbum: true),
    );
  }

  Future<void> _addFolder(BuildContext context, WidgetRef ref) async {
    try {
      final folder = await ref.read(folderPickerProvider).pick();
      if (folder == null || !context.mounted) return;
      await _watch(
        context,
        ref,
        WatchedFolder(id: folder.id, label: folder.label, isAlbum: false),
      );
    } on BackupFolderLostException {
      if (context.mounted) {
        showMessage(context, 'That folder cannot be used. Choose another.');
      }
    }
  }

  Future<void> _watch(
    BuildContext context,
    WidgetRef ref,
    WatchedFolder folder,
  ) async {
    try {
      await ref.read(autoImportProvider.notifier).watch(folder);
      if (context.mounted) {
        showMessage(context, 'New memes in "${folder.label}" will be imported');
      }
    } on FolderLostException {
      if (context.mounted) showMessage(context, 'That folder cannot be opened');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(autoImportProvider);
    final notifier = ref.read(autoImportProvider.notifier);
    const gap = SizedBox(height: AppSpacing.xl);

    return Scaffold(
      appBar: AppBar(title: const Text('Auto-import')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            'New files in these folders join your vault whenever you open '
            'Memizer.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colorTokens.textMuted,
            ),
          ),
          gap,
          if (settings.folders.isNotEmpty) ...[
            RowGroup(
              label: 'Watching',
              children: [
                for (final folder in settings.folders)
                  ListRow(
                    icon: folder.isAlbum ? DuoIcons.photos : DuoIcons.board,
                    title: folder.label,
                    trailing: IconButton(
                      onPressed: () => notifier.unwatch(folder),
                      tooltip: 'Stop watching',
                      icon: const DuoIcon(DuoIcons.close, size: 18),
                    ),
                  ),
              ],
            ),
            gap,
          ],
          RowGroup(
            label: 'Add',
            children: [
              ListRow(
                icon: DuoIcons.photos,
                title: 'Gallery album',
                subtitle: 'Photos, GIFs and videos. Downloads too.',
                onTap: () => _addAlbum(context, ref),
              ),
              ListRow(
                icon: DuoIcons.board,
                title: 'Folder',
                subtitle: 'Any media, sounds included.',
                onTap: () => _addFolder(context, ref),
              ),
            ],
          ),
          if (settings.folders.isNotEmpty) ...[
            gap,
            RowGroup(
              label: 'After import',
              children: [
                ListRow(
                  icon: DuoIcons.moveOut,
                  title: 'Remove originals',
                  subtitle: settings.removeOriginals
                      ? 'Deleted from their folder.'
                      : 'Kept in their folder.',
                  trailing: Switch(
                    value: settings.removeOriginals,
                    onChanged: notifier.setRemoveOriginals,
                  ),
                  onTap: () =>
                      notifier.setRemoveOriginals(!settings.removeOriginals),
                ),
                ListRow(
                  icon: DuoIcons.sync,
                  title: 'Check now',
                  onTap: () => runAutoImport(context, ref, asked: true),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AlbumSheet extends StatelessWidget {
  const _AlbumSheet({required this.albums});

  final List<Album> albums;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: albums.isEmpty
            ? const Padding(
                padding: AppSpacing.allXl,
                child: Text('No albums found'),
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: albums.length,
                separatorBuilder: (context, _) => const Divider(),
                itemBuilder: (context, index) => ListTile(
                  leading: const DuoIcon(DuoIcons.photos),
                  title: Text(albums[index].label),
                  trailing: Text('${albums[index].count}'),
                  onTap: () => Navigator.pop(context, albums[index]),
                ),
              ),
      ),
    );
  }
}
