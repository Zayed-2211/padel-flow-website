import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';

/// Dialog for editing tournament schedule
/// Simplified version: only sets tournament start time with options to apply to matches
class TournamentScheduleDialog extends StatefulWidget {
  final TeamTournamentState tournament;
  final Function(TeamTournamentState) onSave;

  const TournamentScheduleDialog({
    super.key,
    required this.tournament,
    required this.onSave,
  });

  @override
  State<TournamentScheduleDialog> createState() =>
      _TournamentScheduleDialogState();
}

class _TournamentScheduleDialogState extends State<TournamentScheduleDialog> {
  late DateTime? _tournamentDate;
  late TimeOfDay? _tournamentTime;

  bool _applyToAllMatches = true;
  bool _overwriteExisting = false;

  @override
  void initState() {
    super.initState();
    _tournamentDate = widget.tournament.scheduledDate;
    _tournamentTime =
        widget.tournament.scheduledTime != null
            ? _parseTime(widget.tournament.scheduledTime!)
            : null;
  }

  TimeOfDay? _parseTime(String timeStr) {
    try {
      final format = DateFormat.jm(); // 5:30 PM format
      final dt = format.parse(timeStr);
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (e) {
      return null;
    }
  }

  String _formatTime(TimeOfDay time) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat.jm().format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withAlpha(20),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month, color: AppTheme.primaryTeal),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Tournament Schedule',
                      style: TextStyle(
                        color: AppTheme.textLight,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: AppTheme.getTextSecondary(context),
                    ),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Set Tournament Start Time',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Date & Time Pickers
                  _buildDateTimeRow(
                    date: _tournamentDate,
                    time: _tournamentTime,
                    onDateTap:
                        () => _pickDate(
                          initial: _tournamentDate,
                          onPicked: (d) => setState(() => _tournamentDate = d),
                        ),
                    onTimeTap:
                        () => _pickTime(
                          initial: _tournamentTime,
                          onPicked: (t) => setState(() => _tournamentTime = t),
                        ),
                    onClear:
                        () => setState(() {
                          _tournamentDate = null;
                          _tournamentTime = null;
                        }),
                  ),

                  const SizedBox(height: 24),
                  const Divider(color: AppTheme.backgroundDark),
                  const SizedBox(height: 16),

                  // Options
                  CheckboxListTile(
                    value: _applyToAllMatches,
                    onChanged:
                        (v) => setState(() {
                          _applyToAllMatches = v ?? false;
                          if (!v!) _overwriteExisting = false;
                        }),
                    title: const Text(
                      'Apply to all matches',
                      style: TextStyle(color: AppTheme.textLight, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Set this time for every match in the tournament',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppTheme.primaryTeal,
                    checkColor: AppTheme.backgroundDark,
                  ),

                  Opacity(
                    opacity: _applyToAllMatches ? 1.0 : 0.5,
                    child: CheckboxListTile(
                      value: _overwriteExisting,
                      onChanged:
                          _applyToAllMatches
                              ? (v) => setState(
                                () => _overwriteExisting = v ?? false,
                              )
                              : null,
                      title: const Text(
                        'Overwrite existing schedules',
                        style: TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Update matches that already have a time set',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: AppTheme.primaryTeal,
                      checkColor: AppTheme.backgroundDark,
                    ),
                  ),
                ],
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.backgroundDark)),
              ),
              child: Row(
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
                  ElevatedButton.icon(
                    onPressed: _saveSchedule,
                    icon: const Icon(Icons.save),
                    label: const Text('Save Schedule'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryTeal,
                      foregroundColor: AppTheme.backgroundDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimeRow({
    required DateTime? date,
    required TimeOfDay? time,
    required VoidCallback onDateTap,
    required VoidCallback onTimeTap,
    VoidCallback? onClear,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date picker
        InkWell(
          onTap: onDateTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.backgroundDark,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.primaryTeal.withAlpha(50)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 18,
                  color: AppTheme.primaryTeal,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    date != null
                        ? DateFormat('EEEE, d MMMM yyyy').format(date)
                        : 'Select date',
                    style: TextStyle(
                      color:
                          date != null
                              ? AppTheme.textLight
                              : AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTheme.getTextSecondary(context),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Time picker
        InkWell(
          onTap: onTimeTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.backgroundDark,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.primaryTeal.withAlpha(50)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 18,
                  color: AppTheme.primaryTeal,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    time != null ? _formatTime(time) : 'Select time',
                    style: TextStyle(
                      color:
                          time != null
                              ? AppTheme.textLight
                              : AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTheme.getTextSecondary(context),
                ),
              ],
            ),
          ),
        ),
        // Clear button (only if date or time is set)
        if (onClear != null && (date != null || time != null)) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              onPressed: () => _showClearConfirmation(onClear),
              icon: const Icon(Icons.clear, size: 16, color: AppTheme.errorRed),
              label: const Text(
                'Clear Schedule',
                style: TextStyle(color: AppTheme.errorRed, fontSize: 13),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Show confirmation dialog before clearing schedule
  void _showClearConfirmation(VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            title: const Text(
              'Clear Schedule?',
              style: TextStyle(color: AppTheme.textLight),
            ),
            content: const Text(
              'This will remove the date and time. Are you sure?',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
    );
  }

  Future<void> _pickDate({
    DateTime? initial,
    required Function(DateTime) onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.surfaceDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickTime({
    TimeOfDay? initial,
    required Function(TimeOfDay) onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial ?? const TimeOfDay(hour: 10, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.surfaceDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) onPicked(picked);
  }

  void _saveSchedule() {
    final timeFormatted =
        _tournamentTime != null ? _formatTime(_tournamentTime!) : null;
    final hasFullSchedule = _tournamentDate != null && timeFormatted != null;

    // Update tournament with new schedule
    var updated = widget.tournament.copyWith(
      scheduledDate: _tournamentDate,
      scheduledTime: timeFormatted,
    );

    if (_applyToAllMatches && _tournamentDate != null) {
      if (updated.rounds != null) {
        final newRounds = <Round>[];
        for (final round in updated.rounds!) {
          final newMatches =
              round.matches.map((match) {
                // Apply if overwrite is true OR if match has no schedule
                if (_overwriteExisting || match.scheduledDate == null) {
                  // Update status to scheduled if we have full schedule and match is TBD
                  final newStatus =
                      (hasFullSchedule && match.status == MatchStatus.tbd)
                          ? MatchStatus.scheduled
                          : match.status;
                  return match.copyWith(
                    scheduledDate: _tournamentDate,
                    scheduledTime: timeFormatted,
                    status: newStatus,
                    clearScheduledTime: _tournamentTime == null,
                  );
                }
                return match;
              }).toList();
          // Also apply schedule to the round itself
          final shouldUpdateRound =
              _overwriteExisting ||
              (round.scheduledDate == null && round.scheduledTime == null);
          // Update round status to scheduled if we have full schedule and round is TBD
          final newRoundStatus =
              (hasFullSchedule &&
                      shouldUpdateRound &&
                      round.status == RoundStatus.tbd)
                  ? RoundStatus.scheduled
                  : round.status;
          newRounds.add(
            round.copyWith(
              matches: newMatches,
              scheduledDate:
                  shouldUpdateRound ? _tournamentDate : round.scheduledDate,
              scheduledTime:
                  shouldUpdateRound ? timeFormatted : round.scheduledTime,
              status: newRoundStatus,
            ),
          );
        }
        updated = updated.copyWith(rounds: newRounds);
      }

      // Also apply to groups and stages if necessary
      if (updated.groups != null) {
        final newGroups = <Group>[];
        for (final group in updated.groups!) {
          final newRounds = <Round>[];
          for (final round in group.rounds) {
            final newMatches =
                round.matches.map((match) {
                  if (_overwriteExisting || match.scheduledDate == null) {
                    // Update status to scheduled if we have full schedule and match is TBD
                    final newStatus =
                        (hasFullSchedule && match.status == MatchStatus.tbd)
                            ? MatchStatus.scheduled
                            : match.status;
                    return match.copyWith(
                      scheduledDate: _tournamentDate,
                      scheduledTime: timeFormatted,
                      status: newStatus,
                      clearScheduledTime: _tournamentTime == null,
                    );
                  }
                  return match;
                }).toList();
            // Also apply schedule to the round itself
            final shouldUpdateRound =
                _overwriteExisting ||
                (round.scheduledDate == null && round.scheduledTime == null);
            // Update round status to scheduled if we have full schedule and round is TBD
            final newRoundStatus =
                (hasFullSchedule &&
                        shouldUpdateRound &&
                        round.status == RoundStatus.tbd)
                    ? RoundStatus.scheduled
                    : round.status;
            newRounds.add(
              round.copyWith(
                matches: newMatches,
                scheduledDate:
                    shouldUpdateRound ? _tournamentDate : round.scheduledDate,
                scheduledTime:
                    shouldUpdateRound ? timeFormatted : round.scheduledTime,
                status: newRoundStatus,
              ),
            );
          }
          // Also apply schedule to the group itself
          final shouldUpdateGroup =
              _overwriteExisting ||
              (group.scheduledDate == null && group.scheduledTime == null);
          // Update group status to scheduled if we have full schedule and group is TBD
          final newGroupStatus =
              (hasFullSchedule &&
                      shouldUpdateGroup &&
                      group.status == RoundStatus.tbd)
                  ? RoundStatus.scheduled
                  : group.status;
          newGroups.add(
            group.copyWith(
              rounds: newRounds,
              scheduledDate:
                  shouldUpdateGroup ? _tournamentDate : group.scheduledDate,
              scheduledTime:
                  shouldUpdateGroup ? timeFormatted : group.scheduledTime,
              status: newGroupStatus,
            ),
          );
        }
        updated = updated.copyWith(groups: newGroups);
      }

      if (updated.stages != null) {
        final newStages = <Stage>[];
        for (final stage in updated.stages!) {
          final newMatches =
              stage.matches.map((match) {
                if (_overwriteExisting || match.scheduledDate == null) {
                  // Update status to scheduled if we have full schedule and match is TBD
                  final newStatus =
                      (hasFullSchedule && match.status == MatchStatus.tbd)
                          ? MatchStatus.scheduled
                          : match.status;
                  return match.copyWith(
                    scheduledDate: _tournamentDate,
                    scheduledTime: timeFormatted,
                    status: newStatus,
                    clearScheduledTime: _tournamentTime == null,
                  );
                }
                return match;
              }).toList();
          // Also apply schedule to the stage itself
          final shouldUpdateStage =
              _overwriteExisting ||
              (stage.scheduledDate == null && stage.scheduledTime == null);
          // Update stage status to scheduled if we have full schedule and stage is TBD
          final newStageStatus =
              (hasFullSchedule &&
                      shouldUpdateStage &&
                      stage.status == RoundStatus.tbd)
                  ? RoundStatus.scheduled
                  : stage.status;
          newStages.add(
            stage.copyWith(
              matches: newMatches,
              scheduledDate:
                  shouldUpdateStage ? _tournamentDate : stage.scheduledDate,
              scheduledTime:
                  shouldUpdateStage ? timeFormatted : stage.scheduledTime,
              status: newStageStatus,
            ),
          );
        }
        updated = updated.copyWith(stages: newStages);
      }
    }

    widget.onSave(updated);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Schedule saved'),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
