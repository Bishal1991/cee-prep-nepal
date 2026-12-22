import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class SavedProgress {
  final Map<int, List<bool>> conceptHistory;
  final Set<int> mistakeQuestionIds;
  final Set<int> bookmarkedQuestionIds;
  final Map<int, String> bookmarkNotes;
  final List<AttemptRecord> attemptHistory;
  final Set<int> syncedRemoteAnswerIds;

  const SavedProgress({
    required this.conceptHistory,
    required this.mistakeQuestionIds,
    required this.bookmarkedQuestionIds,
    this.bookmarkNotes = const {},
    required this.attemptHistory,
    this.syncedRemoteAnswerIds = const {},
  });

  static const empty = SavedProgress(
    conceptHistory: {},
    mistakeQuestionIds: {},
    bookmarkedQuestionIds: {},
    bookmarkNotes: {},
    attemptHistory: [],
    syncedRemoteAnswerIds: {},
  );

  Map<String, dynamic> toJson() => {
        'conceptHistory': conceptHistory.map((k, v) => MapEntry(k.toString(), v)),
        'mistakeQuestionIds': mistakeQuestionIds.toList(),
        'bookmarkedQuestionIds': bookmarkedQuestionIds.toList(),
        'bookmarkNotes': bookmarkNotes.map((k, v) => MapEntry(k.toString(), v)),
        'attemptHistory': attemptHistory.map((a) => a.toJson()).toList(),
        'syncedRemoteAnswerIds': syncedRemoteAnswerIds.toList(),
      };

  factory SavedProgress.fromJson(Map<String, dynamic> json) {
    final rawConcepts = (json['conceptHistory'] as Map<String, dynamic>?) ?? {};
    final conceptMap = <int, List<bool>>{};
    for (final entry in rawConcepts.entries) {
      final id = int.tryParse(entry.key);
      if (id != null && entry.value is List) {
        conceptMap[id] = (entry.value as List).whereType<bool>().toList();
      }
    }

    final mistakes = ((json['mistakeQuestionIds'] as List?) ?? const [])
        .whereType<num>()
        .map((n) => n.toInt())
        .toSet();
    final bookmarks = ((json['bookmarkedQuestionIds'] as List?) ?? const [])
        .whereType<num>()
        .map((n) => n.toInt())
        .toSet();
    final rawNotes = (json['bookmarkNotes'] as Map<String, dynamic>?) ?? {};
    final notesMap = <int, String>{};
    for (final entry in rawNotes.entries) {
      final id = int.tryParse(entry.key);
      if (id != null && entry.value is String && (entry.value as String).trim().isNotEmpty) {
        notesMap[id] = entry.value as String;
      }
    }
    final attempts = ((json['attemptHistory'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AttemptRecord.fromJson)
        .toList();
    final syncedIds = ((json['syncedRemoteAnswerIds'] as List?) ?? const [])
        .whereType<num>()
        .map((n) => n.toInt())
        .toSet();

    return SavedProgress(
      conceptHistory: conceptMap,
      mistakeQuestionIds: mistakes,
      bookmarkedQuestionIds: bookmarks,
      bookmarkNotes: notesMap,
      attemptHistory: attempts,
      syncedRemoteAnswerIds: syncedIds,
    );
  }
}

abstract class ProgressStore {
  Future<SavedProgress> load();
  Future<void> save(SavedProgress progress);
  Future<bool> loadDarkMode();
  Future<void> saveDarkMode(bool isDark);
  Future<StudentProfile> loadProfile();
  Future<void> saveProfile(StudentProfile profile);
  Future<ExamDraft?> loadExamDraft();
  Future<void> saveExamDraft(ExamDraft? draft);
}

class SharedPrefsProgressStore implements ProgressStore {
  static const _progressKey = 'cee_prep_progress_v1';
  static const _darkModeKey = 'cee_prep_dark_mode_v1';
  static const _profileKey = 'cee_prep_profile_v1';
  static const _draftKey = 'cee_prep_active_draft_v1';

  @override
  Future<SavedProgress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_progressKey);
      if (raw == null || raw.isEmpty) return SavedProgress.empty;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return SavedProgress.fromJson(decoded);
    } catch (_) {
      return SavedProgress.empty;
    }
  }

  @override
  Future<void> save(SavedProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_progressKey, jsonEncode(progress.toJson()));
    } catch (_) {
      // Ignore storage quota/serialization errors gracefully
    }
  }

  @override
  Future<bool> loadDarkMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_darkModeKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> saveDarkMode(bool isDark) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeKey, isDark);
    } catch (_) {}
  }

  @override
  Future<StudentProfile> loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileKey);
      if (raw == null || raw.isEmpty) return StudentProfile.defaults;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return StudentProfile.fromJson(decoded);
    } catch (_) {
      return StudentProfile.defaults;
    }
  }

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    } catch (_) {}
  }

  @override
  Future<ExamDraft?> loadExamDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final draft = ExamDraft.fromJson(decoded);
      return draft.questionIds.isEmpty ? null : draft;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveExamDraft(ExamDraft? draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (draft == null) {
        await prefs.remove(_draftKey);
      } else {
        await prefs.setString(_draftKey, jsonEncode(draft.toJson()));
      }
    } catch (_) {}
  }
}

class InMemoryProgressStore implements ProgressStore {
  SavedProgress _data = SavedProgress.empty;
  bool _dark = false;
  StudentProfile _profile = StudentProfile.defaults;
  ExamDraft? _draft;

  @override
  Future<SavedProgress> load() async => _data;

  @override
  Future<void> save(SavedProgress progress) async {
    _data = progress;
  }

  @override
  Future<bool> loadDarkMode() async => _dark;

  @override
  Future<void> saveDarkMode(bool isDark) async {
    _dark = isDark;
  }

  @override
  Future<StudentProfile> loadProfile() async => _profile;

  @override
  Future<void> saveProfile(StudentProfile profile) async {
    _profile = profile;
  }

  @override
  Future<ExamDraft?> loadExamDraft() async => _draft;

  @override
  Future<void> saveExamDraft(ExamDraft? draft) async {
    _draft = draft;
  }
}
