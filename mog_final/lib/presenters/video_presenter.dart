import '../models/video_model.dart';

class VideoPresenter {
  VideoPresenter(this._model);

  final VideoLibraryModel _model;

  bool isLoading = true;

  List<VideoItem> get videos => _model.videos;

  Future<void> load() async {
    isLoading = true;
    try {
      await _model.load();
    } finally {
      isLoading = false;
    }
  }

  Future<VideoItem> addVideo({
    required String title,
    required String url,
    String description = '',
  }) => _model.addVideo(title: title, url: url, description: description);

  Future<void> removeVideo(String id) => _model.removeVideo(id);
}
