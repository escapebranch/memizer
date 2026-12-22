import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/empty_state.dart';
import 'full_screen_view.dart';

/// Plays a video file on a loop, starting as soon as it is ready.
/// Tap to pause or resume, drag the bar to scrub, and use the corner button
/// to go full screen.
class VideoView extends StatefulWidget {
  const VideoView({super.key, required this.file});

  final File file;

  @override
  State<VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<VideoView> {
  late final _controller = VideoPlayerController.file(widget.file);
  late final Future<void> _ready = _start();

  Future<void> _start() async {
    await _controller.initialize();
    await _controller.setLooping(true);
    await _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Full screen shows the same controller, so playback carries straight on
  /// in both directions instead of restarting.
  void _openFullScreen() {
    Navigator.push(
      context,
      FullScreenView.route(
        child: _Player(
          controller: _controller,
          fullScreen: true,
          onToggleFullScreen: () => Navigator.pop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _ready,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyState(
            icon: DuoIcons.videoOff,
            title: 'Cannot play this video',
            message: 'This phone does not support its format.',
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return _Player(
          controller: _controller,
          fullScreen: false,
          onToggleFullScreen: _openFullScreen,
        );
      },
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    required this.controller,
    required this.fullScreen,
    required this.onToggleFullScreen,
  });

  final VideoPlayerController controller;

  /// Full screen is drawn on black, so the progress bar inverts.
  final bool fullScreen;
  final VoidCallback onToggleFullScreen;

  void _togglePlayback() {
    controller.value.isPlaying ? controller.pause() : controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Column(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _togglePlayback,
            behavior: .opaque,
            child: Stack(
              alignment: .center,
              fit: .expand,
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: controller,
                  builder: (context, value, _) => value.isPlaying
                      ? const SizedBox.shrink()
                      : Center(
                          child: Container(
                            padding: AppSpacing.allMd,
                            decoration: const BoxDecoration(
                              color: AppColorTokens.mediaBackdrop,
                              shape: BoxShape.circle,
                            ),
                            child: const DuoIcon(
                              DuoIcons.play,
                              color: AppColorTokens.onMediaBackdrop,
                            ),
                          ),
                        ),
                ),
                Align(
                  alignment: .bottomRight,
                  child: FullScreenButton(
                    onPressed: onToggleFullScreen,
                    expanded: fullScreen,
                  ),
                ),
              ],
            ),
          ),
        ),
        VideoProgressIndicator(
          controller,
          allowScrubbing: true,
          padding: EdgeInsets.zero,
          colors: fullScreen
              ? VideoProgressColors(
                  playedColor: AppColorTokens.onMediaBackdrop,
                  bufferedColor: AppColorTokens.onMediaBackdrop.withValues(
                    alpha: 0.4,
                  ),
                  backgroundColor: AppColorTokens.onMediaBackdrop.withValues(
                    alpha: 0.2,
                  ),
                )
              : VideoProgressColors(
                  playedColor: colors.starkPrimary,
                  bufferedColor: colors.borderStrong,
                  backgroundColor: colors.borderHairline,
                ),
        ),
      ],
    );
  }
}
