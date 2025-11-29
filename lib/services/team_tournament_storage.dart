import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/team_tournament_models.dart';

/// Service for local storage of team tournaments
/// Handles saving active tournaments and tournament history
class TeamTournamentStorage {
  static const String _activeKey = 'active_team_tournament';
  static const String _historyKey = 'team_tournament_history';
  static const int _maxHistoryItems = 50;

  // Cached SharedPreferences instance for better performance
  static SharedPreferences? _prefsCache;

  /// Get cached SharedPreferences instance
  Future<SharedPreferences> get _prefs async {
    _prefsCache ??= await SharedPreferences.getInstance();
    return _prefsCache!;
  }

  /// Save active tournament to local storage
  Future<void> saveActiveTournament(TeamTournamentState tournament) async {
    try {
      final prefs = await _prefs;
      final json = jsonEncode(tournament.toJson());
      await prefs.setString(_activeKey, json);
    } catch (e) {
      throw Exception('Failed to save tournament: $e');
    }
  }

  /// Load active tournament from local storage
  Future<TeamTournamentState?> loadActiveTournament() async {
    try {
      final prefs = await _prefs;
      final json = prefs.getString(_activeKey);

      if (json == null) {
        return null;
      }

      final data = jsonDecode(json) as Map<String, dynamic>;
      return TeamTournamentState.fromJson(data);
    } catch (e) {
      // If parsing fails, return null
      return null;
    }
  }

  /// Clear active tournament
  Future<void> clearActiveTournament() async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_activeKey);
    } catch (e) {
      throw Exception('Failed to clear tournament: $e');
    }
  }

  /// Save tournament to history
  Future<void> saveToHistory(TeamTournamentState tournament) async {
    try {
      final prefs = await _prefs;

      // Load existing history
      final historyJson = prefs.getString(_historyKey);
      List<Map<String, dynamic>> history = [];

      if (historyJson != null) {
        final decoded = jsonDecode(historyJson) as List<dynamic>;
        for (var item in decoded) {
          history.add(Map<String, dynamic>.from(item as Map));
        }
      }

      // Add tournament to history (avoid duplicates by ID)
      final tournamentJson = tournament.toJson();
      tournamentJson['savedAt'] = DateTime.now().toIso8601String();

      // Remove existing entry with same ID if exists (JSON uses snake_case)
      if (tournament.tournamentId != null) {
        history.removeWhere(
          (item) => item['tournament_id'] == tournament.tournamentId,
        );
      }

      // Add to beginning of list
      history.insert(0, tournamentJson);

      // Limit history size
      if (history.length > _maxHistoryItems) {
        history = history.sublist(0, _maxHistoryItems);
      }

      // Save back to storage
      final encoded = jsonEncode(history);
      await prefs.setString(_historyKey, encoded);
      if (kDebugMode) {
        print(
          '💾 Saved team tournament to history: ${tournament.tournamentName} (ID: ${tournament.tournamentId})',
        );
      }
    } catch (e) {
      if (kDebugMode) print('❌ Failed to save to history: $e');
      throw Exception('Failed to save to history: $e');
    }
  }

  /// Load tournament history
  Future<List<TeamTournamentState>> loadHistory() async {
    try {
      final prefs = await _prefs;
      final historyJson = prefs.getString(_historyKey);

      if (historyJson == null) {
        if (kDebugMode) print('📋 Team tournament history: No data found');
        return [];
      }

      final decoded = jsonDecode(historyJson) as List<dynamic>;
      if (kDebugMode)
        print('📋 Team tournament history: Found ${decoded.length} entries');

      final List<TeamTournamentState> result = [];
      for (var item in decoded) {
        try {
          final json = Map<String, dynamic>.from(item as Map);
          result.add(TeamTournamentState.fromJson(json));
        } catch (e) {
          if (kDebugMode) print('⚠️ Failed to parse team tournament entry: $e');
        }
      }

      if (kDebugMode) {
        print(
          '📋 Team tournament history: Successfully loaded ${result.length} tournaments',
        );
      }
      return result;
    } catch (e) {
      if (kDebugMode) print('❌ Error loading team tournament history: $e');
      return [];
    }
  }

  /// Delete tournament from history
  Future<void> deleteFromHistory(int tournamentId) async {
    try {
      final prefs = await _prefs;
      final historyJson = prefs.getString(_historyKey);

      if (historyJson == null) {
        return;
      }

      final decoded = jsonDecode(historyJson) as List<dynamic>;
      List<Map<String, dynamic>> history = [];
      for (var item in decoded) {
        history.add(Map<String, dynamic>.from(item as Map));
      }

      // Remove tournament with matching ID (JSON uses snake_case)
      history.removeWhere((item) => item['tournament_id'] == tournamentId);

      // Save back to storage
      final encoded = jsonEncode(history);
      await prefs.setString(_historyKey, encoded);
    } catch (e) {
      throw Exception('Failed to delete from history: $e');
    }
  }

  /// Clear all history
  Future<void> clearHistory() async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_historyKey);
    } catch (e) {
      throw Exception('Failed to clear history: $e');
    }
  }

  /// Get history count
  Future<int> getHistoryCount() async {
    try {
      final history = await loadHistory();
      return history.length;
    } catch (e) {
      return 0;
    }
  }

  /// Check if tournament exists in history
  Future<bool> existsInHistory(int tournamentId) async {
    try {
      final history = await loadHistory();
      return history.any((t) => t.tournamentId == tournamentId);
    } catch (e) {
      return false;
    }
  }

  /// Get tournament from history by ID
  Future<TeamTournamentState?> getTournamentFromHistory(
    int tournamentId,
  ) async {
    try {
      final history = await loadHistory();
      return history.firstWhere(
        (t) => t.tournamentId == tournamentId,
        orElse: () => throw Exception('Tournament not found'),
      );
    } catch (e) {
      return null;
    }
  }

  /// Update tournament in history
  Future<void> updateInHistory(TeamTournamentState tournament) async {
    try {
      // Remove old entry and add updated one
      if (tournament.tournamentId != null) {
        await deleteFromHistory(tournament.tournamentId!);
      }
      await saveToHistory(tournament);
    } catch (e) {
      throw Exception('Failed to update in history: $e');
    }
  }

  /// Export tournament as JSON string
  String exportTournament(TeamTournamentState tournament) {
    try {
      final json = tournament.toJson();
      return jsonEncode(json);
    } catch (e) {
      throw Exception('Failed to export tournament: $e');
    }
  }

  /// Import tournament from JSON string
  TeamTournamentState importTournament(String jsonString) {
    try {
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return TeamTournamentState.fromJson(json);
    } catch (e) {
      throw Exception('Failed to import tournament: $e');
    }
  }
}
