import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/interview_model.dart';

const _background = Color(0xFFF4F7FF);
const _navy = Color(0xFF142447);
const _blue = Color(0xFF246BFD);

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final InterviewModel _model = InterviewModel(
    userId: FirebaseAuth.instance.currentUser?.uid,
  );
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadInterviews();
  }

  Future<void> _loadInterviews() async {
    try {
      await _model.load();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = null;
      });
    } on PlatformException catch (error) {
      _showLoadError(
        'Could not load interviews: ${error.message ?? error.code}',
      );
    } on FormatException catch (error) {
      _showLoadError('Saved interviews could not be read: ${error.message}');
    }
  }

  void _showLoadError(String message) {
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _loadError = message;
    });
  }

  Future<void> _openInterviewForm({Interview? interview}) async {
    final draft = await showDialog<_InterviewDraft>(
      context: context,
      builder: (context) => _InterviewFormDialog(
        initialDate: interview?.dateTime ?? _selectedDate,
        interview: interview,
      ),
    );
    if (draft == null || !mounted) return;

    try {
      if (interview == null) {
        await _model.add(
          company: draft.company,
          role: draft.role,
          dateTime: draft.dateTime,
          location: draft.location,
          notes: draft.notes,
        );
      } else {
        await _model.update(
          Interview(
            id: interview.id,
            company: draft.company,
            role: draft.role,
            dateTime: draft.dateTime,
            location: draft.location,
            notes: draft.notes,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _selectedDate = DateUtils.dateOnly(draft.dateTime);
        _visibleMonth = DateTime(draft.dateTime.year, draft.dateTime.month);
      });
    } on PlatformException catch (error) {
      _showMessage('Could not save interview: ${error.message ?? error.code}');
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  Future<void> _deleteInterview(Interview interview) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete interview?'),
        content: Text('Remove your interview with ${interview.company}?'),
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
    if (shouldDelete != true || !mounted) return;

    try {
      await _model.delete(interview.id);
      if (mounted) setState(() {});
    } on PlatformException catch (error) {
      _showMessage(
        'Could not delete interview: ${error.message ?? error.code}',
      );
    } on StateError catch (error) {
      _showMessage(error.message.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _changeMonth(int offset) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + offset,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.event_busy_rounded, size: 40, color: _navy),
              const SizedBox(height: 12),
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  setState(() => _isLoading = true);
                  _loadInterviews();
                },
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final dayInterviews = _model.interviews
        .where(
          (interview) => DateUtils.isSameDay(interview.dateTime, _selectedDate),
        )
        .toList();
    return ColoredBox(
      color: _background,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interview calendar',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('Plan and keep track of your interviews'),
                  ],
                ),
              ),
              IconButton.filled(
                tooltip: 'Add interview',
                onPressed: () => _openInterviewForm(),
                icon: const Icon(Icons.add_rounded),
                style: IconButton.styleFrom(backgroundColor: _blue),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildCalendar(),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  _isToday(_selectedDate)
                      ? 'Today'
                      : _formatLongDate(_selectedDate),
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openInterviewForm(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (dayInterviews.isEmpty)
            _buildEmptyState()
          else
            ...dayInterviews.map(_buildInterviewCard),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month);
    final offset = firstOfMonth.weekday % 7;
    final interviewsByDay = <DateTime, int>{};
    for (final interview in _model.interviews) {
      final date = DateUtils.dateOnly(interview.dateTime);
      interviewsByDay[date] = (interviewsByDay[date] ?? 0) + 1;
    }

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    _monthLabel(_visibleMonth),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Row(
              children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            day,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 42,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, index) {
                final date = DateTime(
                  _visibleMonth.year,
                  _visibleMonth.month,
                  index - offset + 1,
                );
                final isCurrentMonth = date.month == _visibleMonth.month;
                final isSelected = DateUtils.isSameDay(date, _selectedDate);
                final isToday = _isToday(date);
                final count = interviewsByDay[DateUtils.dateOnly(date)] ?? 0;
                return InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _selectedDate = date),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? _blue : Colors.transparent,
                          shape: BoxShape.circle,
                          border: isToday && !isSelected
                              ? Border.all(color: _blue)
                              : null,
                        ),
                        child: Text(
                          '${date.day}',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : isCurrentMonth
                                ? _navy
                                : Colors.black38,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: count > 0 ? _blue : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.event_available_rounded, size: 38, color: _blue),
            const SizedBox(height: 10),
            const Text(
              'No interviews scheduled',
              style: TextStyle(color: _navy, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            const Text('Add an interview and it will appear here.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _openInterviewForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Schedule interview'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterviewCard(Interview interview) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF0FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.business_center_outlined,
                    color: _blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        interview.role,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(interview.company),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Interview actions',
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openInterviewForm(interview: interview);
                    }
                    if (action == 'delete') {
                      _deleteInterview(interview);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            _detailRow(Icons.schedule_rounded, _formatTime(interview.dateTime)),
            if (interview.location.isNotEmpty) ...[
              const SizedBox(height: 8),
              _detailRow(Icons.location_on_outlined, interview.location),
            ],
            if (interview.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                interview.notes,
                style: const TextStyle(color: Colors.black87),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _blue),
        const SizedBox(width: 8),
        Expanded(child: Text(label)),
      ],
    );
  }

  bool _isToday(DateTime date) => DateUtils.isSameDay(date, DateTime.now());

  String _monthLabel(DateTime date) =>
      '${_monthNames[date.month - 1]} ${date.year}';

  String _formatLongDate(DateTime date) =>
      '${_weekdayNames[date.weekday % 7]}, ${_monthNames[date.month - 1]} ${date.day}';

  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${date.hour < 12 ? 'AM' : 'PM'}';
  }
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdayNames = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

class _InterviewDraft {
  const _InterviewDraft({
    required this.company,
    required this.role,
    required this.dateTime,
    required this.location,
    required this.notes,
  });

  final String company;
  final String role;
  final DateTime dateTime;
  final String location;
  final String notes;
}

class _InterviewFormDialog extends StatefulWidget {
  const _InterviewFormDialog({required this.initialDate, this.interview});

  final DateTime initialDate;
  final Interview? interview;

  @override
  State<_InterviewFormDialog> createState() => _InterviewFormDialogState();
}

class _InterviewFormDialogState extends State<_InterviewFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyController;
  late final TextEditingController _roleController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;
  late DateTime _dateTime;

  @override
  void initState() {
    super.initState();
    final interview = widget.interview;
    _companyController = TextEditingController(text: interview?.company);
    _roleController = TextEditingController(text: interview?.role);
    _locationController = TextEditingController(text: interview?.location);
    _notesController = TextEditingController(text: interview?.notes);
    _dateTime = widget.initialDate;
  }

  @override
  void dispose() {
    _companyController.dispose();
    _roleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        date.year,
        date.month,
        date.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (time == null || !mounted) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.interview != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit interview' : 'Schedule an interview'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _companyController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    hintText: 'e.g. Acme Inc.',
                  ),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _roleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Job title',
                    hintText: 'e.g. Software Engineer',
                  ),
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          '${_dateTime.month}/${_dateTime.day}/${_dateTime.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectTime,
                        icon: const Icon(Icons.schedule_rounded),
                        label: Text(
                          TimeOfDay.fromDateTime(_dateTime).format(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _locationController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Location or meeting link (optional)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              _InterviewDraft(
                company: _companyController.text.trim(),
                role: _roleController.text.trim(),
                dateTime: _dateTime,
                location: _locationController.text.trim(),
                notes: _notesController.text.trim(),
              ),
            );
          },
          child: Text(isEditing ? 'Save changes' : 'Schedule'),
        ),
      ],
    );
  }

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
}
