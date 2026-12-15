import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class VideoItem {
  const VideoItem({
    required this.id,
    required this.title,
    required this.url,
    required this.description,
  });

  final String id;
  final String title;
  final String url;
  final String description;

  String? get youtubeVideoId => youtubeVideoIdFromUrl(url);

  static const _youtubeHosts = {
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'music.youtube.com',
    'youtu.be',
    'youtube-nocookie.com',
    'www.youtube-nocookie.com',
  };

  static String? youtubeVideoIdFromUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || !_youtubeHosts.contains(uri.host.toLowerCase())) {
      return null;
    }

    String? videoId;
    if (uri.host.toLowerCase() == 'youtu.be') {
      videoId = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
    } else {
      videoId = uri.queryParameters['v'];
      if (videoId == null && uri.pathSegments.length >= 2) {
        const videoPathTypes = {'embed', 'shorts', 'live', 'v'};
        if (videoPathTypes.contains(uri.pathSegments.first)) {
          videoId = uri.pathSegments[1];
        }
      }
    }
    return videoId != null && RegExp(r'^[\w-]{11}$').hasMatch(videoId)
        ? videoId
        : null;
  }

  static bool isYoutubeUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && _youtubeHosts.contains(uri.host.toLowerCase());
  }

  static bool isValidVideoUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    if (isYoutubeUrl(value)) return youtubeVideoIdFromUrl(value) != null;
    return true;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'url': url,
    'description': description,
  };

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final url = json['url'];
    final description = json['description'];
    if (id is! String ||
        title is! String ||
        url is! String ||
        description is! String) {
      throw const FormatException('Saved video has invalid fields.');
    }

    return VideoItem(
      id: id,
      title: title,
      url: url,
      description: description,
    );
  }
}

class VideoLibraryModel {
  static const _storageKey = 'video_library_items';

  List<VideoItem> _videos = [];

  List<VideoItem> get videos => List.unmodifiable(_videos);

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final storedVideos = preferences.getString(_storageKey);
    final decodedVideos = storedVideos == null ? <dynamic>[] : jsonDecode(storedVideos);
    if (decodedVideos is! List) {
      throw const FormatException('Saved videos are not a list.');
    }

    _videos = decodedVideos.map((video) {
      if (video is! Map) {
        throw const FormatException('Saved video is not an object.');
      }
      return VideoItem.fromJson(Map<String, dynamic>.from(video));
    }).toList();
  }

  Future<VideoItem> addVideo({
    required String title,
    required String url,
    String description = '',
  }) async {
    final cleanTitle = title.trim();
    final cleanUrl = url.trim();
    final cleanDescription = description.trim();
    if (cleanTitle.isEmpty) {
      throw const FormatException('Enter a title for this video.');
    }
    _validateUrl(cleanUrl);

    final existingIds = _videos.map((video) => video.id).toSet();
    var id = DateTime.now().microsecondsSinceEpoch.toString();
    while (existingIds.contains(id)) {
      id = (int.parse(id) + 1).toString();
    }
    final video = VideoItem(
      id: id,
      title: cleanTitle,
      url: cleanUrl,
      description: cleanDescription,
    );
    await _saveVideos([..._videos, video]);
    _videos = [..._videos, video];
    return video;
  }

  Future<void> removeVideo(String id) async {
    final updatedVideos = _videos.where((video) => video.id != id).toList();
    if (updatedVideos.length == _videos.length) {
      throw StateError('The selected video is no longer in the library.');
    }
    await _saveVideos(updatedVideos);
    _videos = updatedVideos;
  }

  void _validateUrl(String value) {
    if (!VideoItem.isValidVideoUrl(value)) {
      throw const FormatException(
        'Enter a YouTube video link or direct video URL.',
      );
    }
  }

  Future<void> _saveVideos(List<VideoItem> videos) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(videos.map((video) => video.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('The video library could not be saved.');
    }
  }
}
