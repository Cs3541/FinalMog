import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mog_final/models/video_model.dart';
import 'package:mog_final/presenters/video_presenter.dart';
import 'package:mog_final/views/videos_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('adding and removing videos persists the library', () async {
    final presenter = VideoPresenter(VideoLibraryModel());
    await presenter.load();

    final video = await presenter.addVideo(
      title: 'Career overview',
      url: 'https://example.com/career.mp4',
      description: 'Explore career paths.',
    );
    expect(presenter.videos, [video]);

    final reloadedPresenter = VideoPresenter(VideoLibraryModel());
    await reloadedPresenter.load();
    expect(reloadedPresenter.videos.single.title, 'Career overview');
    expect(
      reloadedPresenter.videos.single.description,
      'Explore career paths.',
    );

    await reloadedPresenter.removeVideo(video.id);
    final emptyPresenter = VideoPresenter(VideoLibraryModel());
    await emptyPresenter.load();
    expect(emptyPresenter.videos, isEmpty);
  });

  test('rejects invalid video URLs without changing the library', () async {
    final presenter = VideoPresenter(VideoLibraryModel());
    await presenter.load();

    expect(
      () => presenter.addVideo(
        title: 'Not a video URL',
        url: 'youtube.com/watch',
      ),
      throwsFormatException,
    );
    expect(presenter.videos, isEmpty);
  });

  test('accepts standard YouTube video URL formats', () {
    expect(
      VideoItem.youtubeVideoIdFromUrl(
        'https://www.youtube.com/watch?v=QH2-TGUlwu4',
      ),
      'QH2-TGUlwu4',
    );
    expect(
      VideoItem.youtubeVideoIdFromUrl('https://youtu.be/QH2-TGUlwu4?t=10'),
      'QH2-TGUlwu4',
    );
    expect(
      VideoItem.youtubeVideoIdFromUrl(
        'https://m.youtube.com/shorts/QH2-TGUlwu4',
      ),
      'QH2-TGUlwu4',
    );
    expect(
      VideoItem.isValidVideoUrl('https://youtube.com/watch?v=QH2-TGUlwu4'),
      isTrue,
    );
    expect(
      VideoItem.isValidVideoUrl('https://youtube.com/watch?v=short'),
      isFalse,
    );
    expect(
      VideoItem.youtubeVideoIdFromUrl(
        'https://youtube.com.evil/watch?v=QH2-TGUlwu4',
      ),
      isNull,
    );
  });

  testWidgets('Videos screen adds and removes a video', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: VideosScreen()));
    await tester.pumpAndSettle();
    expect(find.text('No videos yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Add video'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Career overview',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'YouTube link or direct video URL'),
      'https://example.com/career.mp4',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Career overview'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Career overview'));
    await tester.pumpAndSettle();
    expect(find.text('No videos yet'), findsOneWidget);
  });
}
