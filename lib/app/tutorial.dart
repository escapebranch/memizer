import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/section_label.dart';

/// One page of the tutorial: a one-word question, its answer as a headline,
/// and a few lines that back it up.
class TutorialSlide extends StatelessWidget {
  const TutorialSlide({
    super.key,
    required this.question,
    required this.answer,
    required this.points,
  });

  final String question;
  final String answer;
  final List<(IconData, String)> points;

  /// Why the app exists.
  static const why = TutorialSlide(
    question: 'Why',
    answer: 'Your gallery is not a meme database.',
    points: [
      (Icons.photo_library_outlined, 'Memes bury your real photos'),
      (Icons.search_off_rounded, 'The right one is never at hand'),
      (Icons.graphic_eq_rounded, 'Sounds and GIFs have nowhere to live'),
    ],
  );

  /// What the app does about it.
  static const what = TutorialSlide(
    question: 'What',
    answer: 'One vault, out of your gallery.',
    points: [
      (Icons.grid_view_rounded, 'Import photos, videos, GIFs and sounds'),
      (Icons.tag_rounded, 'Find them by tag, board or search'),
      (Icons.send_outlined, 'Send, copy or play one in a tap'),
      (Icons.lock_outline_rounded, 'Private. Everything stays on this phone'),
    ],
  );

  static const all = [why, what];

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          SectionLabel(question),
          const SizedBox(height: AppSpacing.md),
          Text(
            answer,
            style: context.text.displaySmall?.copyWith(
              color: colors.starkPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl * 2),
          for (final (icon, text) in points)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  Icon(icon, size: 20, color: colors.textSecondary),
                  Expanded(
                    child: Text(
                      text,
                      style: context.text.bodyLarge?.copyWith(
                        color: colors.starkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Swipeable pages under the mark, with a step indicator and one button
/// that moves on and, on the last page, calls [onDone]. Onboarding and the
/// tutorial are both one of these.
class SteppedPages extends StatefulWidget {
  const SteppedPages({
    super.key,
    required this.pages,
    required this.doneLabel,
    required this.onDone,
    this.header,
  });

  final List<Widget> pages;
  final String doneLabel;
  final VoidCallback onDone;

  /// Shown above the pages, e.g. the mark.
  final Widget? header;

  @override
  State<SteppedPages> createState() => _SteppedPagesState();
}

class _SteppedPagesState extends State<SteppedPages> {
  final _controller = PageController();
  int _page = 0;

  static const _turn = Duration(milliseconds: 220);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;
    final last = _page == widget.pages.length - 1;

    return SafeArea(
      child: Padding(
        padding: AppSpacing.allXl,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (widget.header case final header?) ...[
              const SizedBox(height: AppSpacing.xl),
              Align(alignment: .centerLeft, child: header),
              const SizedBox(height: AppSpacing.xl * 2),
            ],
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (page) => setState(() => _page = page),
                children: widget.pages,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              spacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < widget.pages.length; i++)
                  AnimatedContainer(
                    duration: _turn,
                    width: i == _page ? 24 : 8,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.rFull,
                      color: i == _page
                          ? colors.starkPrimary
                          : colors.borderStrong,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: last
                  ? widget.onDone
                  : () => _controller.nextPage(
                      duration: _turn,
                      curve: Curves.easeOut,
                    ),
              child: Text(last ? widget.doneLabel : 'Next'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tutorial on its own, reachable from Settings at any time.
class TutorialPage extends StatelessWidget {
  const TutorialPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const TutorialPage());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tutorial')),
      body: SteppedPages(
        pages: TutorialSlide.all,
        doneLabel: 'Done',
        onDone: () => Navigator.pop(context),
      ),
    );
  }
}
