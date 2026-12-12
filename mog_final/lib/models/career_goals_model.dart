import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum CareerItemType { goal, folder }

enum GoalTerm { shortTerm, longTerm }

class CareerGoalItem {
  const CareerGoalItem({
    required this.id,
    required this.name,
    required this.type,
    this.dueDate,
    this.goalTerm,
    this.description = '',
    this.folderId,
    this.isCompleted = false,
  });

  final int id;
  final String name;
  final CareerItemType type;
  final DateTime? dueDate;
  final GoalTerm? goalTerm;
  final String description;
  final int? folderId;
  final bool isCompleted;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'dueDate': dueDate?.toIso8601String(),
    'goalTerm': goalTerm?.name,
    'description': description,
    'folderId': folderId,
    'isCompleted': isCompleted,
  };

  factory CareerGoalItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final typeName = json['type'];
    final goalTermName = json['goalTerm'];
    final description = json['description'] ?? json['notes'];
    final folderId = json['folderId'];
    final isCompleted = json['isCompleted'];
    if (id is! int || name is! String || typeName is! String) {
      throw const FormatException('Saved career item has invalid fields.');
    }
    if (folderId != null && folderId is! int) {
      throw const FormatException('Saved career item has an invalid folder.');
    }
    if (isCompleted != null && isCompleted is! bool) {
      throw const FormatException('Saved career item has an invalid status.');
    }

    final type = CareerItemType.values.where((value) => value.name == typeName);
    if (type.isEmpty) {
      throw const FormatException('Saved career item has an unknown type.');
    }
    final goalTerm = goalTermName == null
        ? null
        : GoalTerm.values.where((value) => value.name == goalTermName);
    if (goalTerm != null && goalTerm.isEmpty) {
      throw const FormatException('Saved goal has an unknown term.');
    }

    DateTime? parseDate(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! String) {
        throw FormatException('Saved career item has an invalid $key.');
      }
      final date = DateTime.tryParse(value);
      if (date == null) {
        throw FormatException('Saved career item has an invalid $key.');
      }
      return date;
    }

    return CareerGoalItem(
      id: id,
      name: name,
      type: type.first,
      dueDate: parseDate('dueDate'),
      goalTerm: goalTerm?.first,
      description: description is String ? description : '',
      folderId: folderId as int?,
      isCompleted: isCompleted == true,
    );
  }
}

class CareerGoalsModel {
  static const _storageKey = 'career_goal_items';

  List<CareerGoalItem> _items = [];
  int _nextId = 1;

  List<CareerGoalItem> get items => List.unmodifiable(_items);

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedItems = preferences.getString(_storageKey);
    final decodedItems = savedItems == null
        ? <dynamic>[]
        : jsonDecode(savedItems);
    if (decodedItems is! List) {
      throw const FormatException('Saved career items are not a list.');
    }
    final items = decodedItems.map((item) {
      if (item is! Map) {
        throw const FormatException('Saved career item is not an object.');
      }
      return CareerGoalItem.fromJson(Map<String, dynamic>.from(item));
    }).toList();
    final folderIds = items
        .where((item) => item.type == CareerItemType.folder)
        .map((item) => item.id)
        .toSet();
    if (items.any(
      (item) =>
          item.folderId != null &&
          (item.type != CareerItemType.goal ||
              !folderIds.contains(item.folderId)),
    )) {
      throw const FormatException('Saved career item has an invalid folder.');
    }

    _items = items;
    _nextId = items.fold(
      1,
      (next, item) => item.id >= next ? item.id + 1 : next,
    );
  }

  Future<CareerGoalItem> addGoal({
    required String name,
    required DateTime? dueDate,
    required GoalTerm? goalTerm,
    required String description,
    int? folderId,
  }) async {
    _validateFolderId(folderId);
    final item = CareerGoalItem(
      id: _nextId,
      name: name,
      type: CareerItemType.goal,
      dueDate: dueDate,
      goalTerm: goalTerm,
      description: description,
      folderId: folderId,
    );
    await _saveItems([..._items, item]);
    _nextId++;
    return item;
  }

  Future<CareerGoalItem> addFolder({
    required String name,
    required String description,
  }) async {
    final item = CareerGoalItem(
      id: _nextId,
      name: name,
      type: CareerItemType.folder,
      description: description,
    );
    await _saveItems([..._items, item]);
    _nextId++;
    return item;
  }

  Future<void> updateItem(CareerGoalItem updatedItem) async {
    final itemIndex = _items.indexWhere((item) => item.id == updatedItem.id);
    if (itemIndex == -1) {
      throw StateError('This goal or folder no longer exists.');
    }
    _validateFolderId(updatedItem.folderId);
    if (updatedItem.type == CareerItemType.folder &&
        updatedItem.folderId != null) {
      throw ArgumentError('Folders cannot be placed inside other folders.');
    }

    final updatedItems = [..._items];
    updatedItems[itemIndex] = updatedItem;
    await _saveItems(updatedItems);
  }

  Future<void> deleteItem(int id) async {
    final deletedIndex = _items.indexWhere((item) => item.id == id);
    if (deletedIndex == -1) {
      throw StateError('This goal or folder no longer exists.');
    }
    final deletedItem = _items[deletedIndex];
    final updatedItems = _items
        .where((item) => item.id != id)
        .map(
          (item) => deletedItem.type == CareerItemType.folder &&
                  item.folderId == id
              ? CareerGoalItem(
                  id: item.id,
                  name: item.name,
                  type: item.type,
                  dueDate: item.dueDate,
                  goalTerm: item.goalTerm,
                  description: item.description,
                  isCompleted: item.isCompleted,
                )
              : item,
        )
        .toList();
    await _saveItems(updatedItems);
  }

  Future<void> moveGoalToFolder(int goalId, int? folderId) async {
    _validateFolderId(folderId);
    final goalIndex = _items.indexWhere((item) => item.id == goalId);
    if (goalIndex == -1 || _items[goalIndex].type != CareerItemType.goal) {
      throw StateError('This goal no longer exists.');
    }
    final goal = _items[goalIndex];
    if (goal.folderId == folderId) return;
    final updatedItems = [..._items];
    updatedItems[goalIndex] = CareerGoalItem(
      id: goal.id,
      name: goal.name,
      type: goal.type,
      dueDate: goal.dueDate,
      goalTerm: goal.goalTerm,
      description: goal.description,
      folderId: folderId,
      isCompleted: goal.isCompleted,
    );
    await _saveItems(updatedItems);
  }

  Future<void> setGoalCompleted(int goalId, bool isCompleted) async {
    final goalIndex = _items.indexWhere((item) => item.id == goalId);
    if (goalIndex == -1 || _items[goalIndex].type != CareerItemType.goal) {
      throw StateError('This goal no longer exists.');
    }
    final goal = _items[goalIndex];
    if (goal.isCompleted == isCompleted) return;
    final updatedItems = [..._items];
    updatedItems[goalIndex] = CareerGoalItem(
      id: goal.id,
      name: goal.name,
      type: goal.type,
      dueDate: goal.dueDate,
      goalTerm: goal.goalTerm,
      description: goal.description,
      folderId: goal.folderId,
      isCompleted: isCompleted,
    );
    await _saveItems(updatedItems);
  }

  Future<void> reorderItems(
    int oldIndex,
    int newIndex, {
    int? folderId,
  }) async {
    final positions = [
      for (var index = 0; index < _items.length; index++)
        if (_items[index].folderId == folderId) index,
    ];
    if (oldIndex < 0 || oldIndex >= positions.length) {
      throw RangeError.index(oldIndex, positions, 'oldIndex');
    }
    if (newIndex < 0 || newIndex >= positions.length) {
      throw RangeError.range(newIndex, 0, positions.length - 1, 'newIndex');
    }

    if (newIndex == oldIndex) return;

    final reorderedItems = positions.map((index) => _items[index]).toList();
    final item = reorderedItems.removeAt(oldIndex);
    reorderedItems.insert(newIndex, item);
    final updatedItems = [..._items];
    for (var index = 0; index < positions.length; index++) {
      updatedItems[positions[index]] = reorderedItems[index];
    }
    await _saveItems(updatedItems);
  }

  void _validateFolderId(int? folderId) {
    if (folderId == null) return;
    final folderExists = _items.any(
      (item) => item.id == folderId && item.type == CareerItemType.folder,
    );
    if (!folderExists) {
      throw StateError('The selected folder no longer exists.');
    }
  }

  Future<void> _saveItems(List<CareerGoalItem> items) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Could not save your goals on this device.');
    }
    _items = items;
  }
}
