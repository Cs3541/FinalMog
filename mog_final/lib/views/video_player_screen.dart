import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../models/video_model.dart';
import '../presenters/video_playback_presenter.dart';
import '../presenters/youtube_playback_presenter.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.video});

  final VideoItem video;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlaybackPresenter? _presenter;
  YoutubePlaybackPresenter? _youtubePresenter;
  Future<void>? _initialization;

  @override
  void initState() {
    super.initState();
    if (widget.video.youtubeVideoId case final videoId?) {
      _youtubePresenter = YoutubePlaybackPresenter(
        videoId: videoId,
      );
    } else {
      _presenter = VideoPlaybackPresenter(widget.video);
      _initialization = _presenter!.initialize();
    }
  }

  @override
  void dispose() {
    _presenter?.dispose();
    _youtubePresenter?.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    try {
      await _presenter!.togglePlayback();
    } on PlatformException catch (error) {
      _showError(error.message ?? error.code);
    } on StateError catch (error) {
      _showError(error.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Playback failed: $message')));
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _FullscreenVideoScreen(
          title: widget.video.title,
          controller: _presenter!.controller,
          onTogglePlayback: _togglePlayback,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final youtubePresenter = _youtubePresenter;
    if (youtubePresenter != null) {
      return YoutubePlayerScaffold(
        controller: youtubePresenter.controller,
        builder: (context, player) => Scaffold(
          appBar: AppBar(title: Text(widget.video.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              player,
              if (widget.video.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  widget.video.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.video.title)),
      body: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'This video could not be played.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final controller = _presenter!.controller;
          final aspectRatio = controller.value.aspectRatio > 0
              ? controller.value.aspectRatio
              : 16 / 9;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: VideoPlayer(controller),
                ),
              ),
              VideoProgressIndicator(controller, allowScrubbing: true),
              _PlaybackControls(
                controller: controller,
                onTogglePlayback: _togglePlayback,
                onFullscreen: _openFullscreen,
              ),
              if (widget.video.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  widget.video.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({
    required this.controller,
    required this.onTogglePlayback,
    this.onFullscreen,
    this.isFullscreen = false,
  });

  final VideoPlayerController controller;
  final VoidCallback onTogglePlayback;
  final VoidCallback? onFullscreen;
  final bool isFullscreen;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) => Row(
        children: [
          IconButton(
            tooltip: value.isPlaying ? 'Pause' : 'Play',
            onPressed: onTogglePlayback,
            color: isFullscreen ? Colors.white : null,
            icon: Icon(
              value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
          Text(
            '${_formatDuration(value.position)} / '
            '${_formatDuration(value.duration)}',
            style: isFullscreen ? const TextStyle(color: Colors.white) : null,
          ),
          const Spacer(),
          if (onFullscreen != null)
            IconButton(
              tooltip: 'Fullscreen',
              onPressed: onFullscreen,
              icon: const Icon(Icons.fullscreen_rounded),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

class _FullscreenVideoScreen extends StatefulWidget {
  const _FullscreenVideoScreen({
    required this.title,
    required this.controller,
    required this.onTogglePlayback,
  });

  final String title;
  final VideoPlayerController controller;
  final VoidCallback onTogglePlayback;

  @override
  State<_FullscreenVideoScreen> createState() => _FullscreenVideoScreenState();
}

class _FullscreenVideoScreenState extends State<_FullscreenVideoScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
    );
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
  }

  @override
  void dispose() {
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aspectRatio = widget.controller.value.aspectRatio > 0
        ? widget.controller.value.aspectRatio
        : 16 / 9;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: VideoPlayer(widget.controller),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                tooltip: 'Exit fullscreen',
                color: Colors.white,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.fullscreen_exit_rounded),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 8,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: Colors.white),
                  ),
                  VideoProgressIndicator(
                    widget.controller,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: Color(0xFF246BFD),
                      bufferedColor: Colors.white54,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  _PlaybackControls(
                    controller: widget.controller,
                    onTogglePlayback: widget.onTogglePlayback,
                    isFullscreen: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
