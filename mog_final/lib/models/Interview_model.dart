import 'dart:convert';


import 'package:shared_preferences/shared_preferences.dart';


class Interview {
  const Interview({
    required this.id,
    required this.company,
    required this.role,
    required this.dateTime,
    this.location = '',
    this.notes = '',
  });


  final int id;
  final String company;
  final String role;
  final DateTime dateTime;
  final String location;
  final String notes;


  Map<String, Object?> toJson() => {
    'id': id,
    'company': company,
    'role': role,
    'dateTime': dateTime.toIso8601String(),
    'location': location,
    'notes': notes,
  };


  factory Interview.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final company = json['company'];
    final role = json['role'];
    final dateTimeValue = json['dateTime'];
    final location = json['location'] ?? '';
    final notes = json['notes'] ?? '';
    if (id is! int ||
        company is! String ||
        role is! String ||
        dateTimeValue is! String ||
        location is! String ||
        notes is! String) {
      throw const FormatException('Saved interview has invalid fields.');
    }
    final dateTime = DateTime.tryParse(dateTimeValue);
    if (dateTime == null) {
      throw const FormatException('Saved interview has an invalid date.');
    }
    return Interview(
      id: id,
      company: company,
      role: role,
      dateTime: dateTime,
      location: location,
      notes: notes,
    );
  }
}


class InterviewModel {
  InterviewModel({String? userId}) : _userId = userId ?? 'local';


  final String _userId;
  List<Interview> _interviews = [];
  int _nextId = 1;


  String get _storageKey => 'mog.interviews.$_userId';


  List<Interview> get interviews => List.unmodifiable(_interviews);


  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedInterviews = preferences.getString(_storageKey);
    final decoded = savedInterviews == null ? <dynamic>[] : jsonDecode(savedInterviews);
    if (decoded is! List) {
      throw const FormatException('Saved interviews are not a list.');
    }
    final interviews = decoded.map((item) {
      if (item is! Map) {
        throw const FormatException('Saved interview is not an object.');
      }
      return Interview.fromJson(Map<String, dynamic>.from(item));
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));


    _interviews = interviews;
    _nextId = interviews.fold(
      1,
      (next, interview) => interview.id >= next ? interview.id + 1 : next,
    );
  }


  Future<Interview> add({
    required String company,
    required String role,
    required DateTime dateTime,
    required String location,
    required String notes,
  }) async {
    final interview = Interview(
      id: _nextId,
      company: company,
      role: role,
      dateTime: dateTime,
      location: location,
      notes: notes,
    );
    final next = [..._interviews, interview]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    await _save(next);
    _interviews = next;
    _nextId++;
    return interview;
  }


  Future<void> update(Interview updatedInterview) async {
    if (!_interviews.any((item) => item.id == updatedInterview.id)) {
      throw StateError('Interview no longer exists.');
    }
    final next = _interviews
        .map((item) => item.id == updatedInterview.id ? updatedInterview : item)
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    await _save(next);
    _interviews = next;
  }


  Future<void> delete(int id) async {
    if (!_interviews.any((item) => item.id == id)) {
      throw StateError('Interview no longer exists.');
    }
    final next = _interviews.where((item) => item.id != id).toList();
    await _save(next);
    _interviews = next;
  }


  Future<void> _save(List<Interview> interviews) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(interviews.map((item) => item.toJson()).toList()),
    );
    if (!saved) throw StateError('Interviews could not be saved.');
  }
}
