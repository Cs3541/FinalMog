import 'package:video_player/video_player.dart';

import '../models/video_model.dart';

class VideoPlaybackPresenter {
  VideoPlaybackPresenter(VideoItem video)
    : controller = VideoPlayerController.networkUrl(Uri.parse(video.url));

  final VideoPlayerController controller;

  Future<void> initialize() => controller.initialize();

  Future<void> togglePlayback() async {
    if (!controller.value.isInitialized) {
      throw StateError('The video player is not initialized.');
    }
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  void dispose() => controller.dispose();
}
