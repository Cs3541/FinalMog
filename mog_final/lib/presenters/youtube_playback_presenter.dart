import 'dart:async';

import 'package:youtube_player_iframe/youtube_player_iframe.dart';

class YoutubePlaybackPresenter {
  YoutubePlaybackPresenter({required String videoId})
    : controller = YoutubePlayerController.fromVideoId(
        videoId: videoId,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: true,
        ),
      );

  final YoutubePlayerController controller;

  void dispose() {
    unawaited(controller.close());
  }
}
