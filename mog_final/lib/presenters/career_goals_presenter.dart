import '../models/career_goals_model.dart';

enum CareerGoalStatus { ongoing, dueSoon, overdue }

class CareerGoalsPresenter {
  CareerGoalsPresenter(this._model);

  final CareerGoalsModel _model;

  List<CareerGoalItem> get items => _model.items;

  Future<void> load() => _model.load();

  Future<CareerGoalItem> addGoal({
    required String name,
    required DateTime? dueDate,
    required GoalTerm? goalTerm,
    required String description,
    int? folderId,
  }) => _model.addGoal(
    name: name,
    dueDate: dueDate,
    goalTerm: goalTerm,
    description: description,
    folderId: folderId,
  );

  Future<CareerGoalItem> addFolder({
    required String name,
    required String description,
  }) => _model.addFolder(name: name, description: description);

  Future<void> updateItem(CareerGoalItem item) => _model.updateItem(item);

  Future<void> deleteItem(int id) => _model.deleteItem(id);

  Future<void> moveGoalToFolder(int goalId, int? folderId) =>
      _model.moveGoalToFolder(goalId, folderId);

  Future<void> setGoalCompleted(int goalId, bool isCompleted) =>
      _model.setGoalCompleted(goalId, isCompleted);

  Future<void> reorderItems(
    int oldIndex,
    int newIndex, {
    int? folderId,
  }) => _model.reorderItems(oldIndex, newIndex, folderId: folderId);

  CareerGoalStatus statusFor(CareerGoalItem item, {DateTime? today}) {
    final dueDate = item.dueDate;
    if (dueDate == null) return CareerGoalStatus.ongoing;

    final currentDay = today ?? DateTime.now();
    final todayDate = DateTime(
      currentDay.year,
      currentDay.month,
      currentDay.day,
    );
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    if (dueDay.isBefore(todayDate)) return CareerGoalStatus.overdue;
    if (!dueDay.isAfter(todayDate.add(const Duration(days: 7)))) {
      return CareerGoalStatus.dueSoon;
    }
    return CareerGoalStatus.ongoing;
  }
}
