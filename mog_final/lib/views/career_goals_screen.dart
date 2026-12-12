import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/career_goals_model.dart';
import '../presenters/career_goals_presenter.dart';

const _pageBackground = Color(0xFFF4F7FF);
const _navy = Color(0xFF142447);
const _blue = Color(0xFF246BFD);

enum _GoalStatus {
  completed('Completed', Icons.check_circle_outline_rounded, Color(0xFF2E7D32)),
  ongoing('Ongoing', Icons.autorenew_rounded, Color(0xFF2E7D32)),
  dueSoon('Due soon', Icons.schedule_rounded, Color(0xFFF9A825)),
  overdue('Overdue', Icons.error_outline_rounded, Color(0xFFC62828));

  const _GoalStatus(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

enum _ItemAction { edit, delete, moveToFolder, removeFromFolder }

enum _CreateAction { goal, folder, existingGoal }

class _GoalDraft {
  const _GoalDraft({
    required this.name,
    required this.dueDate,
    required this.goalTerm,
    required this.description,
  });

  final String name;
  final DateTime? dueDate;
  final GoalTerm? goalTerm;
  final String description;
}

class _FolderDraft {
  const _FolderDraft({required this.name, required this.description});

  final String name;
  final String description;
}

class CareerGoalsScreen extends StatefulWidget {
  const CareerGoalsScreen({super.key});

  @override
  State<CareerGoalsScreen> createState() => _CareerGoalsScreenState();
}

class _CareerGoalsScreenState extends State<CareerGoalsScreen> {
  final CareerGoalsPresenter _presenter = CareerGoalsPresenter(
    CareerGoalsModel(),
  );
  bool _isLoading = true;
  String? _loadError;
  int? _activeFolderId;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      await _presenter.load();

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } on PlatformException catch (error) {
      _setLoadError(
        'Could not load saved goals: ${error.message ?? error.code}',
      );
    } on FormatException catch (error) {
      _setLoadError('Saved goals could not be read: ${error.message}');
    }
  }

  void _setLoadError(String message) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadError = message;
    });
  }

  Future<void> _showCreateOptions() async {
    final isInFolder = _activeFolderId != null;
    final action = await showModalBottomSheet<_CreateAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(isInFolder ? 'Create a goal here' : 'Create a goal'),
              onTap: () => Navigator.pop(context, _CreateAction.goal),
            ),
            if (isInFolder)
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('Add an existing goal'),
                onTap: () => Navigator.pop(context, _CreateAction.existingGoal),
              )
            else
              ListTile(
                leading: const Icon(Icons.folder_outlined),
                title: const Text('Create a folder'),
                onTap: () => Navigator.pop(context, _CreateAction.folder),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (action == null || !mounted) return;
    if (action == _CreateAction.goal) {
      await _createGoal();
    } else if (action == _CreateAction.folder) {
      await _createFolder();
    } else {
      await _addExistingGoalToFolder(_activeFolderId!);
    }
  }

  Future<void> _createGoal() async {
    final draft = await showDialog<_GoalDraft>(
      context: context,
      builder: (context) => const _CreateGoalDialog(),
    );
    if (draft == null || !mounted) return;

    try {
      await _presenter.addGoal(
        name: draft.name,
        dueDate: draft.dueDate,
        goalTerm: draft.goalTerm,
        description: draft.description,
        folderId: _activeFolderId,
      );
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Could not save your goal: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _createFolder() async {
    final draft = await showDialog<_FolderDraft>(
      context: context,
      builder: (context) => const _CreateFolderDialog(),
    );

    if (draft != null && mounted) {
      try {
        await _presenter.addFolder(
          name: draft.name,
          description: draft.description,
        );
        if (mounted) setState(() {});
      } on PlatformException catch (error) {
        _showMessage(
          'Could not save your folder: ${error.message ?? error.code}',
        );
      } on StateError catch (error) {
        _showMessage(error.message.toString());
      }
    }
  }

  Future<void> _editItem(CareerGoalItem item) async {
    if (item.type == CareerItemType.goal) {
      final draft = await showDialog<_GoalDraft>(
        context: context,
        builder: (context) => _CreateGoalDialog(initialItem: item),
      );
      if (draft == null || !mounted) return;

      try {
        await _presenter.updateItem(
          CareerGoalItem(
            id: item.id,
            name: draft.name,
            type: item.type,
            dueDate: draft.dueDate,
            goalTerm: draft.goalTerm,
            description: draft.description,
            folderId: item.folderId,
            isCompleted: item.isCompleted,
          ),
        );
        if (mounted) setState(() {});
      } on PlatformException catch (error) {
        _showMessage(
          'Could not update your goal: ${error.message ?? error.code}',
        );
      } on StateError catch (error) {
        _showMessage(error.message.toString());
      }
      return;
    }

    final draft = await showDialog<_FolderDraft>(
      context: context,
      builder: (context) => _CreateFolderDialog(initialItem: item),
    );
    if (draft == null || !mounted) return;

    try {
      await _presenter.updateItem(
        CareerGoalItem(
          id: item.id,
          name: draft.name,
          type: item.type,
          description: draft.description,
        ),
      );
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage(
        'Could not update your folder: ${error.message ?? error.code}',
      );
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _deleteItem(CareerGoalItem item) async {
    final itemType = item.type == CareerItemType.goal ? 'goal' : 'folder';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $itemType?'),
        content: Text('Are you sure you want to delete "${item.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _presenter.deleteItem(item.id);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage(
        'Could not delete your $itemType: ${error.message ?? error.code}',
      );
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  void _handleItemAction(_ItemAction action, CareerGoalItem item) {
    switch (action) {
      case _ItemAction.edit:
        _editItem(item);
      case _ItemAction.delete:
        _deleteItem(item);
      case _ItemAction.moveToFolder:
        _moveGoalToFolder(item);
      case _ItemAction.removeFromFolder:
        _removeGoalFromFolder(item);
    }
  }

  Future<void> _addExistingGoalToFolder(int folderId) async {
    final candidates = _presenter.items
        .where(
          (item) =>
              item.type == CareerItemType.goal && item.folderId != folderId,
        )
        .toList();
    if (candidates.isEmpty) {
      _showMessage('There are no other goals to add to this folder.');
      return;
    }

    final goalId = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add an existing goal'),
        content: SizedBox(
          width: 360,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final goal in candidates)
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(goal.name),
                  onTap: () => Navigator.pop(context, goal.id),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (goalId == null || !mounted) return;

    try {
      await _presenter.moveGoalToFolder(goalId, folderId);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Could not add the goal: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _moveGoalToFolder(CareerGoalItem goal) async {
    final folders = _presenter.items
        .where(
          (item) =>
              item.type == CareerItemType.folder && item.id != goal.folderId,
        )
        .toList();
    if (folders.isEmpty) {
      _showMessage('There are no other folders to move this goal to.');
      return;
    }

    final folderId = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Move goal to folder'),
        content: SizedBox(
          width: 360,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final folder in folders)
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(folder.name),
                  onTap: () => Navigator.pop(context, folder.id),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (folderId == null || !mounted) return;

    try {
      await _presenter.moveGoalToFolder(goal.id, folderId);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Could not move the goal: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _removeGoalFromFolder(CareerGoalItem goal) async {
    try {
      await _presenter.moveGoalToFolder(goal.id, null);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Could not remove the goal: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _toggleGoalCompletion(
    CareerGoalItem goal,
    bool? isCompleted,
  ) async {
    if (isCompleted == null) return;
    try {
      await _presenter.setGoalCompleted(goal.id, isCompleted);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage('Could not update the goal: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  void _openFolder(CareerGoalItem folder) {
    if (folder.type != CareerItemType.folder) return;
    setState(() => _activeFolderId = folder.id);
  }

  List<CareerGoalItem> get _visibleItems => _presenter.items
      .where((item) => item.folderId == _activeFolderId)
      .toList();

  Future<void> _reorderItems(int oldIndex, int newIndex) async {
    try {
      await _presenter.reorderItems(
        oldIndex,
        newIndex,
        folderId: _activeFolderId,
      );
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage(
        'Could not save the new order: ${error.message ?? error.code}',
      );
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  _GoalStatus _statusFor(CareerGoalItem item) {
    if (item.isCompleted) return _GoalStatus.completed;
    return switch (_presenter.statusFor(item)) {
      CareerGoalStatus.ongoing => _GoalStatus.ongoing,
      CareerGoalStatus.dueSoon => _GoalStatus.dueSoon,
      CareerGoalStatus.overdue => _GoalStatus.overdue,
    };
  }

  Widget _buildItemsView() {
    final activeFolder = _activeFolderId == null
        ? null
        : _presenter.items.where((item) => item.id == _activeFolderId).first;
    final visibleItems = _visibleItems;
    return Column(
      children: [
        if (activeFolder != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back to goals',
                  onPressed: () => setState(() => _activeFolderId = null),
                  icon: const Icon(Icons.arrow_back),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeFolder.name,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (activeFolder.description.isNotEmpty)
                        Text(activeFolder.description),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: visibleItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: activeFolder == null
                        ? const Text(
                            'Create a goal or folder to organize your career plans.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _navy, fontSize: 16),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'This folder is empty.',
                                style: TextStyle(color: _navy, fontSize: 16),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                key: const ValueKey('create-goal-in-folder'),
                                onPressed: _createGoal,
                                icon: const Icon(Icons.add),
                                label: const Text('Create a goal here'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                key: const ValueKey('add-existing-goal'),
                                onPressed: () =>
                                    _addExistingGoalToFolder(activeFolder.id),
                                icon: const Icon(Icons.playlist_add),
                                label: const Text('Add an existing goal'),
                              ),
                            ],
                          ),
                  ),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  onReorderItem: _reorderItems,
                  padding: const EdgeInsets.all(16),
                  itemCount: visibleItems.length,
                  itemBuilder: (context, index) {
                    final item = visibleItems[index];
                    return Card(
                      key: ValueKey(item.id),
                      color: Colors.white,
                      child: ListTile(
                        onTap: item.type == CareerItemType.folder
                            ? () => _openFolder(item)
                            : null,
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ReorderableDragStartListener(
                              index: index,
                              child: const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Icon(Icons.drag_handle, color: _navy),
                              ),
                            ),
                            if (item.type == CareerItemType.goal)
                              const Icon(Icons.flag_outlined, color: _blue)
                            else
                              const Icon(Icons.folder_outlined, color: _blue),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.type == CareerItemType.goal)
                              Checkbox(
                                key: ValueKey('goal-completion-${item.id}'),
                                value: item.isCompleted,
                                onChanged: (isCompleted) =>
                                    _toggleGoalCompletion(item, isCompleted),
                              ),
                            PopupMenuButton<_ItemAction>(
                              tooltip: 'Options for ${item.name}',
                              icon: const Icon(Icons.more_vert),
                              onSelected: (action) =>
                                  _handleItemAction(action, item),
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: _ItemAction.edit,
                                  child: Text('Edit'),
                                ),
                                const PopupMenuItem(
                                  value: _ItemAction.delete,
                                  child: Text('Delete'),
                                ),
                                if (item.type == CareerItemType.goal)
                                  const PopupMenuItem(
                                    value: _ItemAction.moveToFolder,
                                    child: Text('Move to folder'),
                                  ),
                                if (item.type == CareerItemType.goal &&
                                    item.folderId != null)
                                  const PopupMenuItem(
                                    value: _ItemAction.removeFromFolder,
                                    child: Text('Remove from folder'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        title: Text(
                          item.name,
                          style: item.isCompleted
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                )
                              : null,
                        ),
                        subtitle: item.type == CareerItemType.folder
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Folder (tap to open)'),
                                  if (item.description.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(item.description),
                                    ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _GoalStatusBadge(status: _statusFor(item)),
                                  if (item.goalTerm != null) ...[
                                    const SizedBox(height: 4),
                                    _GoalDetailBadge(
                                      label: item.goalTerm == GoalTerm.shortTerm
                                          ? 'Short-term goal'
                                          : 'Long-term goal',
                                      icon: item.goalTerm == GoalTerm.shortTerm
                                          ? Icons.bolt_rounded
                                          : Icons.trending_up_rounded,
                                      color: item.goalTerm == GoalTerm.shortTerm
                                          ? const Color(0xFF00796B)
                                          : const Color(0xFF6A1B9A),
                                    ),
                                  ],
                                  if (item.dueDate != null) ...[
                                    const SizedBox(height: 4),
                                    _GoalDetailBadge(
                                      label:
                                          'Due ${_formatDate(item.dueDate!)}',
                                      icon: Icons.calendar_today_rounded,
                                      color: _statusFor(item).color,
                                    ),
                                  ],
                                  if (item.description.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(item.description),
                                    ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _isLoading = true;
                          _loadError = null;
                        });
                        _loadItems();
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : _buildItemsView(),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading || _loadError != null ? null : _showCreateOptions,
        tooltip: 'Add a goal or folder',
        backgroundColor: _blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _GoalStatusBadge extends StatelessWidget {
  const _GoalStatusBadge({required this.status});

  final _GoalStatus status;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: status.label,
      child: Chip(
        avatar: Icon(status.icon, color: status.color, size: 18),
        label: Text(status.label),
        visualDensity: VisualDensity.compact,
        backgroundColor: status.color.withValues(alpha: 0.1),
        side: BorderSide(color: status.color.withValues(alpha: 0.35)),
      ),
    );
  }
}

class _GoalDetailBadge extends StatelessWidget {
  const _GoalDetailBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, color: color, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      labelStyle: TextStyle(color: color),
    );
  }
}

class _CreateFolderDialog extends StatefulWidget {
  const _CreateFolderDialog({this.initialItem});

  final CareerGoalItem? initialItem;

  @override
  State<_CreateFolderDialog> createState() => _CreateFolderDialogState();
}

class _CreateFolderDialogState extends State<_CreateFolderDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialItem?.name ?? '';
    _descriptionController.text = widget.initialItem?.description ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Enter a name for this folder.');
      return;
    }
    Navigator.pop(
      context,
      _FolderDraft(name: name, description: _descriptionController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialItem == null ? 'New folder' : 'Edit folder'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('folder-name-field'),
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Folder name'),
              onChanged: (_) {
                if (_errorMessage != null) {
                  setState(() => _errorMessage = null);
                }
              },
              onSubmitted: (_) => _save(),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('folder-description-field'),
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.initialItem == null ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}

class _CreateGoalDialog extends StatefulWidget {
  const _CreateGoalDialog({this.initialItem});

  final CareerGoalItem? initialItem;

  @override
  State<_CreateGoalDialog> createState() => _CreateGoalDialogState();
}

class _CreateGoalDialogState extends State<_CreateGoalDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _dueDate;
  GoalTerm? _goalTerm;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController.text = item?.name ?? '';
    _descriptionController.text = item?.description ?? '';
    _dueDate = item?.dueDate;
    _goalTerm = item?.goalTerm;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseDueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) {
      setState(() {
        _dueDate = date;
        _errorMessage = null;
      });
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Enter a name for this goal.');
      return;
    }
    Navigator.pop(
      context,
      _GoalDraft(
        name: name,
        dueDate: _dueDate,
        goalTerm: _goalTerm,
        description: _descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.initialItem == null ? 'New goal' : 'Edit goal'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('goal-name-field'),
                controller: _nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Goal name'),
              ),
              const SizedBox(height: 16),
              Text('Due date', style: Theme.of(context).textTheme.labelLarge),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _chooseDueDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        _dueDate == null
                            ? 'Set due date'
                            : localizations.formatMediumDate(_dueDate!),
                      ),
                    ),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      tooltip: 'Clear due date',
                      onPressed: () => setState(() => _dueDate = null),
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Goal term', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Short term'),
                    selected: _goalTerm == GoalTerm.shortTerm,
                    onSelected: (selected) => setState(
                      () => _goalTerm = selected ? GoalTerm.shortTerm : null,
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Long term'),
                    selected: _goalTerm == GoalTerm.longTerm,
                    onSelected: (selected) => setState(
                      () => _goalTerm = selected ? GoalTerm.longTerm : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('goal-description-field'),
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText:
                      'Add any details that will help you reach this goal',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.initialItem == null ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}
