import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../library/presentation/widgets/backup_section.dart';
import 'appearance_picker.dart';
import 'remove_originals_tile.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const SettingsPage());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: AppSpacing.page,
        children: const [
          SectionLabel('Appearance'),
          SizedBox(height: AppSpacing.md),
          AppearancePicker(),
          SizedBox(height: AppSpacing.xl),
          Divider(),
          SizedBox(height: AppSpacing.xl),
          SectionLabel('Import'),
          SizedBox(height: AppSpacing.sm),
          RemoveOriginalsTile(),
          SizedBox(height: AppSpacing.xl),
          Divider(),
          SizedBox(height: AppSpacing.xl),
          BackupSection(),
        ],
      ),
    );
  }
}
