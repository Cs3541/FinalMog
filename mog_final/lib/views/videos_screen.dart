import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/video_model.dart';
import '../presenters/video_presenter.dart';
import 'video_player_screen.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  final VideoPresenter _presenter = VideoPresenter(VideoLibraryModel());
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    setState(() {
      _loadError = null;
    });
    try {
      await _presenter.load();
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _setLoadError('Videos could not be loaded: ${error.message ?? error.code}');
    } on FormatException catch (error) {
      _setLoadError('Saved videos could not be read: ${error.message}');
    } on StateError catch (error) {
      _setLoadError('Videos could not be loaded: ${error.message}');
    }
  }

  void _setLoadError(String message) {
    if (!mounted) return;
    setState(() {
      _loadError = message;
    });
  }

  Future<void> _showAddVideoDialog() async {
    final draft = await showDialog<_VideoDraft>(
      context: context,
      builder: (context) => const _AddVideoDialog(),
    );
    if (draft == null || !mounted) return;

    try {
      await _presenter.addVideo(
        title: draft.title,
        url: draft.url,
        description: draft.description,
      );
      if (mounted) setState(() {});
    } on FormatException catch (error) {
      _showMessage(error.message);
    } on PlatformException catch (error) {
      _showMessage('Video could not be saved: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage('Video could not be saved: ${error.message}');
    }
  }

  Future<void> _removeVideo(VideoItem video) async {
    try {
      await _presenter.removeVideo(video.id);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Video could not be removed: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage('Video could not be removed: ${error.message}');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Videos'),
        actions: [
          IconButton(
            tooltip: 'Add video',
            onPressed: _presenter.isLoading ? null : _showAddVideoDialog,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: _presenter.isLoading || _loadError != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _showAddVideoDialog,
              icon: const Icon(Icons.add),
              label: const Text('Add video'),
            ),
    );
  }

  Widget _buildBody() {
    if (_presenter.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadVideos, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_presenter.videos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.video_library_outlined, size: 56),
              const SizedBox(height: 12),
              Text('No videos yet', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Add a direct video URL to build your learning library.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _showAddVideoDialog,
                icon: const Icon(Icons.add),
                label: const Text('Add video'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _presenter.videos.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final video = _presenter.videos[index];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.play_arrow_rounded),
            ),
            title: Text(video.title),
            subtitle: Text(
              video.description.isEmpty ? video.url : video.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Remove ${video.title}',
              onPressed: () => _removeVideo(video),
              icon: const Icon(Icons.delete_outline),
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => VideoPlayerScreen(video: video),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VideoDraft {
  const _VideoDraft({
    required this.title,
    required this.url,
    required this.description,
  });

  final String title;
  final String url;
  final String description;
}

class _AddVideoDialog extends StatefulWidget {
  const _AddVideoDialog();

  @override
  State<_AddVideoDialog> createState() => _AddVideoDialogState();
}

class _AddVideoDialogState extends State<_AddVideoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _VideoDraft(
        title: _titleController.text,
        url: _urlController.text,
        description: _descriptionController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add a video'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter a title.' : null,
              ),
              TextFormField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'YouTube link or direct video URL',
                  hintText: 'https://youtube.com/watch?v=... or video.mp4',
                ),
                validator: (value) => VideoItem.isValidVideoUrl(
                  value?.trim() ?? '',
                )
                    ? null
                    : 'Enter a valid YouTube link or direct video URL.',
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
