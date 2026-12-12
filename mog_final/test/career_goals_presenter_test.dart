import 'package:flutter_test/flutter_test.dart';
import 'package:mog_final/models/career_goals_model.dart';
import 'package:mog_final/presenters/career_goals_presenter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'model persists goals and folders and reads legacy goal notes',
    () async {
      SharedPreferences.setMockInitialValues({
        'career_goal_items': '[{"id":7,"name":"Legacy goal","type":"goal","notes":"Saved details"}]',
      });
      final model = CareerGoalsModel();
      await model.load();

      expect(model.items.single.description, 'Saved details');

      await model.addGoal(
        name: 'Lead a team',
        dueDate: DateTime(2027, 1, 15),
        goalTerm: GoalTerm.longTerm,
        description: 'Build leadership experience',
      );
      await model.addFolder(
        name: 'Professional development',
        description: 'Courses and mentoring',
      );

      final reloadedModel = CareerGoalsModel();
      await reloadedModel.load();

      expect(reloadedModel.items, hasLength(3));
      expect(reloadedModel.items[1].goalTerm, GoalTerm.longTerm);
      expect(reloadedModel.items[1].description, 'Build leadership experience');
      expect(reloadedModel.items[2].type, CareerItemType.folder);
      expect(reloadedModel.items[2].description, 'Courses and mentoring');
    },
  );

  test('presenter classifies goals by due date', () async {
    final presenter = CareerGoalsPresenter(CareerGoalsModel());
    await presenter.load();
    final goal = await presenter.addGoal(
      name: 'Finish certification',
      dueDate: DateTime(2027, 1, 8),
      goalTerm: null,
      description: '',
    );

    expect(
      presenter.statusFor(goal, today: DateTime(2027, 1, 1)),
      CareerGoalStatus.dueSoon,
    );
  });

  test('goals can be moved into and out of a folder persistently', () async {
    final model = CareerGoalsModel();
    await model.load();
    final folder = await model.addFolder(name: 'Training', description: '');
    final goal = await model.addGoal(
      name: 'Earn certification',
      dueDate: null,
      goalTerm: null,
      description: '',
    );

    await model.moveGoalToFolder(goal.id, folder.id);
    final loadedModel = CareerGoalsModel();
    await loadedModel.load();
    expect(
      loadedModel.items.singleWhere((item) => item.id == goal.id).folderId,
      folder.id,
    );

    await loadedModel.moveGoalToFolder(goal.id, null);
    final reloadedModel = CareerGoalsModel();
    await reloadedModel.load();
    expect(
      reloadedModel.items.singleWhere((item) => item.id == goal.id).folderId,
      isNull,
    );
  });

  test('goal completion is saved and restored', () async {
    final model = CareerGoalsModel();
    await model.load();
    final goal = await model.addGoal(
      name: 'Complete portfolio',
      dueDate: null,
      goalTerm: null,
      description: '',
    );

    expect(goal.isCompleted, isFalse);
    await model.setGoalCompleted(goal.id, true);

    final reloadedModel = CareerGoalsModel();
    await reloadedModel.load();
    expect(reloadedModel.items.single.isCompleted, isTrue);
  });
}
