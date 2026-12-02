import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/framed_card.dart';
import '../../../core/widgets/list_row.dart';
import '../../../core/widgets/logo_mark.dart';
import '../../../core/widgets/row_group.dart';
import '../../../core/widgets/section_label.dart';
import '../application/update_check.dart';
import '../data/link_opener.dart';

final linkOpenerProvider = Provider<LinkOpener>((ref) => LinkOpener());

/// The app and who makes it, each in a card, then the things a user may
/// want from them: updates, the tutorial, a way to get in touch.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const AboutPage());

  static Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Uri address,
  ) async {
    final opened = await ref.read(linkOpenerProvider).open(address);
    if (!opened && context.mounted) {
      showMessage(context, 'Could not open $address');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: AppSpacing.xl);

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: AppSpacing.page,
        children: const [_AppCard(), gap, _DeveloperCard(), gap, _Support()],
      ),
    );
  }
}

class _AppCard extends ConsumerWidget {
  const _AppCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final version = ref.watch(installedVersionProvider);

    return FramedCard(
      children: [
        const SizedBox(height: AppSpacing.md),
        const LogoMark(height: 48),
        const SizedBox(height: AppSpacing.xl),
        Text(AppInfo.name, style: context.text.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppInfo.tagline,
          textAlign: .center,
          style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Tag('v$version'),
        if (AppInfo.website.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          OutlinedButton.icon(
            onPressed: () =>
                AboutPage._open(context, ref, Uri.parse(AppInfo.website)),
            icon: const Icon(Icons.public_rounded, size: 18),
            label: const Text('Website'),
          ),
        ],
      ],
    );
  }
}

class _DeveloperCard extends ConsumerWidget {
  const _DeveloperCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final links = [
      if (AppInfo.github.isNotEmpty)
        (Icons.code_rounded, 'GitHub', Uri.parse(AppInfo.github)),
      if (AppInfo.linkedIn.isNotEmpty)
        (Icons.work_outline_rounded, 'LinkedIn', Uri.parse(AppInfo.linkedIn)),
      if (AppInfo.email.isNotEmpty)
        (
          Icons.mail_outline_rounded,
          'Email',
          Uri.parse('mailto:${AppInfo.email}'),
        ),
    ];

    return FramedCard(
      children: [
        _Monogram(AppInfo.developer, AppInfo.profilePicture),
        const SizedBox(height: AppSpacing.lg),
        const SectionLabel('Developed and designed by'),
        const SizedBox(height: AppSpacing.sm),
        Text(AppInfo.developer, style: context.text.headlineSmall),
        const SizedBox(height: AppSpacing.lg),
        Text(
          '“${AppInfo.whyIBuiltIt}”',
          textAlign: .center,
          style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        if (links.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Row(
            mainAxisAlignment: .center,
            spacing: AppSpacing.sm,
            children: [
              for (final (icon, label, address) in links)
                _IconLink(
                  icon: icon,
                  label: label,
                  onTap: () => AboutPage._open(context, ref, address),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Support extends ConsumerWidget {
  const _Support();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RowGroup(
      label: 'Support',
      children: [
        if (AppInfo.email.isNotEmpty)
          ListRow(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Send feedback',
            onTap: () => AboutPage._open(
              context,
              ref,
              Uri.parse('mailto:${AppInfo.email}?subject=Memizer'),
            ),
          ),
        const ListRow(
          icon: Icons.lock_outline_rounded,
          title: 'Source code',
          value: 'Soon',
        ),
      ],
    );
  }
}

/// A short fact in a hairline box, e.g. the version.
class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(border: Border.all(color: colors.borderStrong)),
      child: Text(
        text.toUpperCase(),
        style: context.text.labelMedium?.copyWith(color: colors.starkPrimary),
      ),
    );
  }
}

/// The developer's initial, in a solid square: no photo to keep up to date.
class _Monogram extends StatelessWidget {
  _Monogram(this.name, this.profileURI);

  final String name;
  String? profileURI;

  static const _size = 72.0;

  @override
  Widget build(BuildContext context) {
    final uri = profileURI;
    final hasImage = uri != null && uri.isNotEmpty;

    return Container(
      width: _size,
      height: _size,
      alignment: .center,
      color: context.colorTokens.starkPrimary,
      child: hasImage?
      Image.network(
        uri,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initials(context)
      )
      : _initials(context)
    );
  }

  Widget _initials(BuildContext context) {
    return Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: context.text.headlineLarge?.copyWith(
        color: context.scheme.onPrimary,
      ),
    );
  }

}

class _IconLink extends StatelessWidget {
  const _IconLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            border: Border.all(color: colors.borderHairline),
          ),
          child: Icon(icon, size: 20, color: colors.textSecondary),
        ),
      ),
    );
  }
}
