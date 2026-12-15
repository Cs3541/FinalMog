import 'package:flutter_test/flutter_test.dart';
import 'package:mog_final/models/interview_model.dart';
import 'package:shared_preferences/shared_preferences.dart';


void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });


  test('interviews persist and remain separated by user', () async {
    final firstUser = InterviewModel(userId: 'first');
    await firstUser.load();
    await firstUser.add(
      company: 'Acme',
      role: 'Engineer',
      dateTime: DateTime(2026, 12, 20, 14, 30),
      location: 'Video call',
      notes: 'Bring portfolio',
    );


    final reloaded = InterviewModel(userId: 'first');
    await reloaded.load();
    expect(reloaded.interviews, hasLength(1));
    expect(reloaded.interviews.single.company, 'Acme');
    expect(reloaded.interviews.single.dateTime, DateTime(2026, 12, 20, 14, 30));
    expect(reloaded.interviews.single.notes, 'Bring portfolio');


    final secondUser = InterviewModel(userId: 'second');
    await secondUser.load();
    expect(secondUser.interviews, isEmpty);
  });


  test('interviews can be edited and removed persistently', () async {
    final model = InterviewModel(userId: 'edit-test');
    await model.load();
    final interview = await model.add(
      company: 'Acme',
      role: 'Engineer',
      dateTime: DateTime(2026, 12, 20, 14),
      location: '',
      notes: '',
    );
    await model.update(
      Interview(
        id: interview.id,
        company: 'Acme Corp',
        role: 'Senior Engineer',
        dateTime: DateTime(2026, 12, 21, 10),
      ),
    );


    final reloaded = InterviewModel(userId: 'edit-test');
    await reloaded.load();
    expect(reloaded.interviews.single.role, 'Senior Engineer');


    await reloaded.delete(interview.id);
    final afterDelete = InterviewModel(userId: 'edit-test');
    await afterDelete.load();
    expect(afterDelete.interviews, isEmpty);
  });
}


