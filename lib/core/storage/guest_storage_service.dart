import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class GuestStorageService {
  static const _guestIdKey = 'pheak_pkum_guest_id';
  static const _guestResultsKey = 'pheak_pkum_guest_results';

  /// Returns the existing random guest ID, or generates & saves a new UUID v4.
  Future<String> getOrCreateGuestId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_guestIdKey);
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await prefs.setString(_guestIdKey, id);
    }
    return id;
  }

  /// Saves a guest level result locally (Best-Progress Wins per level_id).
  Future<void> saveGuestResult(Map<String, dynamic> result) async {
    final prefs = await SharedPreferences.getInstance();
    final results = await loadGuestResults();

    final levelId = result['level_id'] as int;
    final idx = results.indexWhere((r) => r['level_id'] == levelId);

    if (idx == -1) {
      results.add(result);
    } else {
      final existing = results[idx];
      final existingScore = existing['score'] as int? ?? 0;
      final newScore = result['score'] as int? ?? 0;
      final existingStars = existing['stars_earned'] as int? ?? 0;
      final newStars = result['stars_earned'] as int? ?? 0;

      results[idx] = {
        ...existing,
        ...result,
        'score': newScore > existingScore ? newScore : existingScore,
        'stars_earned': newStars > existingStars ? newStars : existingStars,
        'is_completed':
            (existing['is_completed'] == true) ||
            (result['is_completed'] == true),
      };
    }

    await prefs.setString(_guestResultsKey, jsonEncode(results));
  }

  /// Restores all saved guest results on app restart.
  Future<List<Map<String, dynamic>>> loadGuestResults() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_guestResultsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// Clears only pending guest results after a successful server merge.
  /// Keeps guest_id so the device keeps its guest identity.
  Future<void> clearGuestResults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_guestResultsKey);
  }
}
