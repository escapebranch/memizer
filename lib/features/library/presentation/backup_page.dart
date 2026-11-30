import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'widgets/backup_section.dart';

/// Where the Vault's "not backed up" reminder leads.
class BackupPage extends StatelessWidget {
  const BackupPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const BackupPage());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(
        padding: AppSpacing.page,
        children: const [BackupSection()],
      ),
    );
  }
}
