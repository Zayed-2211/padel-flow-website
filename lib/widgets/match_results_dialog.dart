import 'package:flutter/material.dart';
import '../models/team_tournament_models.dart';
import '../services/score_validation_service.dart';
import '../app_theme.dart';

/// Dialog for entering match results with score validation
class MatchResultsDialog extends StatefulWidget {
  final TeamMatch match;
  final int setsPerMatch;
  final GamesFormat gamesFormat;
  final Function(TeamMatch) onSave;

  const MatchResultsDialog({
    Key? key,
    required this.match,
    required this.setsPerMatch,
    required this.gamesFormat,
    required this.onSave,
  }) : super(key: key);

  @override
  State<MatchResultsDialog> createState() => _MatchResultsDialogState();
}

class _MatchResultsDialogState extends State<MatchResultsDialog> {
  late List<SetScore> _setScores;
  late MatchStatus _currentStatus;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.match.status;

    // Initialize set scores from existing result or create empty ones
    _setScores = [];
    if (widget.match.result != null) {
      for (var set in widget.match.result!.sets) {
        _setScores.add(
          SetScore(
            setNumber: set.setNumber,
            homeScore: set.gamesHome,
            awayScore: set.gamesAway,
          ),
        );
      }
    }

    // Fill remaining sets with zeros
    while (_setScores.length < widget.setsPerMatch) {
      _setScores.add(
        SetScore(setNumber: _setScores.length + 1, homeScore: 0, awayScore: 0),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Match ${widget.match.matchId}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                _buildStatusBadge(),
              ],
            ),
            const SizedBox(height: 16),

            // Teams Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.match.teamHome.teamName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const Text(
                        'V.S',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          widget.match.teamAway?.teamName ?? 'TBD',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              widget.match.teamHome.player1,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              widget.match.teamHome.player2,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              widget.match.teamAway?.player1 ?? '',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              widget.match.teamAway?.player2 ?? '',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Sets
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.setsPerMatch,
                itemBuilder: (context, index) => _buildSetRow(index),
              ),
            ),

            // Error message
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.errorRed),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppTheme.errorRed,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppTheme.errorRed,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build a set row with dropdowns
  Widget _buildSetRow(int index) {
    final validScores = ScoreValidationService.getValidScoreRange(
      widget.gamesFormat,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.borderGray),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set ${index + 1}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildScoreDropdown(
                  value: _setScores[index].homeScore,
                  scores: validScores,
                  onChanged: (value) {
                    setState(() {
                      _setScores[index].homeScore = value!;
                      _errorMessage = null;
                      _updateStatus();
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                '-',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildScoreDropdown(
                  value: _setScores[index].awayScore,
                  scores: validScores,
                  onChanged: (value) {
                    setState(() {
                      _setScores[index].awayScore = value!;
                      _errorMessage = null;
                      _updateStatus();
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build score dropdown
  Widget _buildScoreDropdown({
    required int value,
    required List<int> scores,
    required Function(int?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border.all(color: AppTheme.borderGray),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          isExpanded: true,
          items:
              scores.map((score) {
                return DropdownMenuItem(
                  value: score,
                  child: Text(
                    score.toString(),
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                );
              }).toList(),
          onChanged: onChanged,
          dropdownColor: AppTheme.surfaceDark,
        ),
      ),
    );
  }

  /// Build status badge
  Widget _buildStatusBadge() {
    Color color;
    switch (_currentStatus) {
      case MatchStatus.tbd:
        color = Colors.grey;
        break;
      case MatchStatus.scheduled:
        color = Colors.blue;
        break;
      case MatchStatus.playingNow:
        color = Colors.orange;
        break;
      case MatchStatus.finished:
        color = Colors.green;
        break;
      case MatchStatus.cancelled:
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        _currentStatus.displayName,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  /// Update status based on scores
  void _updateStatus() {
    // Check if any score has been entered
    final hasScores = _setScores.any(
      (set) => set.homeScore > 0 || set.awayScore > 0,
    );

    if (!hasScores) {
      // No scores entered, keep current status if it's TBD or Scheduled
      if (_currentStatus == MatchStatus.tbd ||
          _currentStatus == MatchStatus.scheduled) {
        return;
      }
    }

    // Convert to SetResult for validation
    final setResults =
        _setScores
            .map(
              (set) => SetResult(
                setNumber: set.setNumber,
                gamesHome: set.homeScore,
                gamesAway: set.awayScore,
              ),
            )
            .toList();

    // Determine new status
    final newStatus = ScoreValidationService.determineMatchStatus(
      sets: setResults,
      setsPerMatch: widget.setsPerMatch,
      format: widget.gamesFormat,
      currentStatus: _currentStatus,
    );

    setState(() {
      _currentStatus = newStatus;
    });
  }

  /// Validate and save
  void _save() {
    // Convert to SetResult for validation
    final setResults =
        _setScores
            .map(
              (set) => SetResult(
                setNumber: set.setNumber,
                gamesHome: set.homeScore,
                gamesAway: set.awayScore,
              ),
            )
            .toList();

    // Validate all sets
    final validation = ScoreValidationService.validateAllSets(
      sets: setResults,
      format: widget.gamesFormat,
    );

    if (!validation['valid']) {
      setState(() {
        _errorMessage = validation['message'];
      });
      return;
    }

    // Create match result
    final result = MatchResult.fromSets(setResults, widget.setsPerMatch);

    // Auto-set status to Playing Now if currently TBD or Scheduled
    // (unless user explicitly set it to Finished/Completed)
    MatchStatus finalStatus = _currentStatus;
    if (_currentStatus == MatchStatus.tbd ||
        _currentStatus == MatchStatus.scheduled) {
      finalStatus = MatchStatus.playingNow;
    }

    // Update match with result and status
    final updatedMatch = widget.match.copyWith(
      result: result,
      status: finalStatus,
    );

    widget.onSave(updatedMatch);
    Navigator.pop(context);
  }
}

/// Helper class for set scores
class SetScore {
  final int setNumber;
  int homeScore;
  int awayScore;

  SetScore({
    required this.setNumber,
    required this.homeScore,
    required this.awayScore,
  });
}
