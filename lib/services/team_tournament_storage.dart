import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/team_tournament_models.dart';

/// Service for local storage of team tournaments
/// Handles saving active tournaments and tournament history
class TeamTournamentStorage {
  static const String _activeKey = 'active_team_tournament';
  static const String _historyKey = 'team_tournament_history';
  static const int _maxHistoryItems = 50;

  /// Save active tournament to local storage
  Future<void> saveActiveTournament(TeamTournamentState tournament) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = jsonEncode(tournament.toJson());
      await prefs.setString(_activeKey, json);
    } catch (e) {
      throw Exception('Failed to save tournament: $e');
    }
  }

  /// Load active tournament from local storage
  Future<TeamTournamentState?> loadActiveTournament() async {
    try {
      final prefs = await SharedPreferences.getInstance();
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
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeKey);
    } catch (e) {
      throw Exception('Failed to clear tournament: $e');
    }
  }

  /// Save tournament to history
  Future<void> saveToHistory(TeamTournamentState tournament) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load existing history
      final historyJson = prefs.getString(_historyKey);
      List<Map<String, dynamic>> history = [];
      
      if (historyJson != null) {
        final decoded = jsonDecode(historyJson) as List<dynamic>;
        history = decoded.cast<Map<String, dynamic>>();
      }
      
      // Add tournament to history (avoid duplicates by ID)
      final tournamentJson = tournament.toJson();
      tournamentJson['savedAt'] = DateTime.now().toIso8601String();
      
      // Remove existing entry with same ID if exists
      history.removeWhere((item) => 
        item['tournamentId'] == tournament.tournamentId
      );
      
      // Add to beginning of list
      history.insert(0, tournamentJson);
      
      // Limit history size
      if (history.length > _maxHistoryItems) {
        history = history.sublist(0, _maxHistoryItems);
      }
      
      // Save back to storage
      final encoded = jsonEncode(history);
      await prefs.setString(_historyKey, encoded);
    } catch (e) {
      throw Exception('Failed to save to history: $e');
    }
  }

  /// Load tournament history
  Future<List<TeamTournamentState>> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_historyKey);
      
      if (historyJson == null) {
        return [];
      }
      
      final decoded = jsonDecode(historyJson) as List<dynamic>;
      final history = decoded.cast<Map<String, dynamic>>();
      
      return history
          .map((json) => TeamTournamentState.fromJson(json))
          .toList();
    } catch (e) {
      // If parsing fails, return empty list
      return [];
    }
  }

  /// Delete tournament from history
  Future<void> deleteFromHistory(int tournamentId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyJson = prefs.getString(_historyKey);
      
      if (historyJson == null) {
        return;
      }
      
      final decoded = jsonDecode(historyJson) as List<dynamic>;
      List<Map<String, dynamic>> history = decoded.cast<Map<String, dynamic>>();
      
      // Remove tournament with matching ID
      history.removeWhere((item) => item['tournamentId'] == tournamentId);
      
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
      final prefs = await SharedPreferences.getInstance();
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
  Future<TeamTournamentState?> getTournamentFromHistory(int tournamentId) async {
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
