import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ReadingProgress {
  final String bookId;
  final int currentPage;
  final int totalPages;
  final DateTime lastRead;

  ReadingProgress({
    required this.bookId,
    required this.currentPage,
    required this.totalPages,
    required this.lastRead,
  });

  double get percentage =>
      totalPages > 0 ? (currentPage / totalPages).clamp(0.0, 1.0) : 0.0;
  bool get isFinished => totalPages > 0 && currentPage >= totalPages;

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'currentPage': currentPage,
        'totalPages': totalPages,
        'lastRead': lastRead.toIso8601String(),
      };

  factory ReadingProgress.fromJson(Map<String, dynamic> json) => ReadingProgress(
        bookId: json['bookId'].toString(),
        currentPage: (json['currentPage'] ?? 0) as int,
        totalPages: (json['totalPages'] ?? 0) as int,
        lastRead: DateTime.tryParse(json['lastRead'] ?? '') ?? DateTime.now(),
      );
}

class ReadingStats {
  final int booksStarted;
  final int booksCompleted;
  final int booksDownloaded;

  ReadingStats({
    required this.booksStarted,
    required this.booksCompleted,
    required this.booksDownloaded,
  });
}

class ReadingService {
  static const _keyProgress = 'reading_progress';
  static const _keyDownloaded = 'downloaded_books';

  Future<Map<String, ReadingProgress>> getAllProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyProgress);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) =>
            MapEntry(k, ReadingProgress.fromJson(v as Map<String, dynamic>)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<ReadingProgress?> getProgress(String bookId) async {
    final all = await getAllProgress();
    return all[bookId];
  }

  Future<void> saveProgress(String bookId, int currentPage, int totalPages) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAllProgress();
    all[bookId] = ReadingProgress(
      bookId: bookId,
      currentPage: currentPage,
      totalPages: totalPages,
      lastRead: DateTime.now(),
    );
    await prefs.setString(
      _keyProgress,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  Future<void> clearProgress(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAllProgress();
    all.remove(bookId);
    await prefs.setString(
      _keyProgress,
      jsonEncode(all.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  Future<void> markDownloaded(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyDownloaded) ?? [];
    if (!list.contains(bookId)) {
      list.add(bookId);
      await prefs.setStringList(_keyDownloaded, list);
    }
  }

  Future<Set<String>> getDownloadedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_keyDownloaded) ?? []).toSet();
  }

  Future<void> clearDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDownloaded);
  }

  Future<ReadingStats> getStats() async {
    final all = await getAllProgress();
    final downloaded = await getDownloadedIds();
    final completed = all.values.where((p) => p.isFinished).length;
    return ReadingStats(
      booksStarted: all.length,
      booksCompleted: completed,
      booksDownloaded: downloaded.length,
    );
  }

  Future<List<ReadingProgress>> getRecentProgress({int limit = 5}) async {
    final all = await getAllProgress();
    final list = all.values.toList()
      ..sort((a, b) => b.lastRead.compareTo(a.lastRead));
    return list.take(limit).toList();
  }
}
