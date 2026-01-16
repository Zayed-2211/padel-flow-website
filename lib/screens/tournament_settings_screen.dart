import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Screen for editing tournament settings
class TournamentSettingsScreen extends StatefulWidget {
  final TeamTournamentState tournament;
  final Function(TeamTournamentState) onSave;
  final bool isOnline;

  const TournamentSettingsScreen({
    Key? key,
    required this.tournament,
    required this.onSave,
    this.isOnline = false,
  }) : super(key: key);

  @override
  State<TournamentSettingsScreen> createState() =>
      _TournamentSettingsScreenState();
}

class _TournamentSettingsScreenState extends State<TournamentSettingsScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  DateTime? _scheduledDate;
  String? _scheduledTime;
  bool _applyToAll = true;
  bool _overwriteScheduled = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.tournament.tournamentName,
    );
    _descriptionController = TextEditingController(
      text: widget.tournament.descriptionEn ?? '',
    );
    _scheduledDate = widget.tournament.scheduledDate;
    _scheduledTime = widget.tournament.scheduledTime;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.getBackground(context),
      appBar: AppBar(
        backgroundColor: AppTheme.getSurface(context),
        title: Text(
          'Tournament Settings',
          style: TextStyle(color: AppTheme.getTextPrimary(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.close, color: AppTheme.getTextPrimary(context)),
          onPressed: () => _confirmExit(),
        ),
        actions: [
          if (_hasChanges)
            TextButton(
              onPressed: _saveChanges,
              child: const Text(
                'Save',
                style: TextStyle(
                  color: AppTheme.primaryTeal,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic Info Section
            _buildSectionHeader('Basic Info', Icons.info_outline),
            const SizedBox(height: 12),
            _buildBasicInfoCard(),

            const SizedBox(height: 24),

            // Tournament Details Section (Read-only)
            _buildSectionHeader('Tournament Details', Icons.sports_tennis),
            const SizedBox(height: 12),
            _buildDetailsCard(),

            const SizedBox(height: 24),

            // Schedule Section
            _buildSectionHeader('Schedule', Icons.calendar_today),
            const SizedBox(height: 12),
            _buildScheduleCard(),

            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _hasChanges ? _saveChanges : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryTeal,
                  disabledBackgroundColor: AppTheme.withOpacity(
                    AppTheme.primaryTeal,
                    0.3,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Save Changes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryTeal, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.getTextPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildBasicInfoCard() {
    return Card(
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tournament Name
            Text(
              'Tournament Name',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
              decoration: InputDecoration(
                hintText: 'Enter tournament name',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.getSurface(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (_) => _markChanged(),
            ),

            const SizedBox(height: 16),

            // Description
            Text(
              'Description (Optional)',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter description',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.getSurface(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
              onChanged: (_) => _markChanged(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsCard() {
    final tournament = widget.tournament;

    return Card(
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildDetailRow('Teams', '${tournament.teams.length} teams'),
            Divider(height: 24, color: AppTheme.getBorder(context)),
            _buildDetailRow(
              'Format',
              _getFormatName(tournament.tournamentType),
            ),
            Divider(height: 24, color: AppTheme.getBorder(context)),
            _buildDetailRow('Sets per Match', '${tournament.setsPerMatch}'),
            Divider(height: 24, color: AppTheme.getBorder(context)),
            _buildDetailRow(
              'Games Format',
              _getGamesFormatName(tournament.gamesFormat),
            ),
            Divider(height: 24, color: AppTheme.getBorder(context)),
            _buildDetailRow(
              'Type',
              widget.isOnline ? 'Online' : 'Offline',
              valueColor:
                  widget.isOnline
                      ? AppTheme.successGreen
                      : AppTheme.getTextSecondary(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: AppTheme.getTextSecondary(context),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppTheme.getTextPrimary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleCard() {
    final dateText =
        _scheduledDate != null
            ? DateFormat('EEE, d MMM yyyy').format(_scheduledDate!)
            : 'TBD';
    final timeText = _scheduledTime ?? 'TBD';
    final hasSchedule = _scheduledDate != null || _scheduledTime != null;

    return Card(
      color: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: _openScheduleDialog,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.withOpacity(AppTheme.primaryTeal, 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.event,
                  color: AppTheme.primaryTeal,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasSchedule ? dateText : 'Schedule not set',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color:
                            hasSchedule
                                ? AppTheme.getTextPrimary(context)
                                : AppTheme.getTextSecondary(context),
                      ),
                    ),
                    if (hasSchedule) ...[
                      const SizedBox(height: 4),
                      Text(
                        timeText,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.edit,
                color: AppTheme.getTextSecondary(context),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openScheduleDialog() {
    showDialog(
      context: context,
      builder:
          (context) => _ScheduleDialog(
            initialDate: _scheduledDate,
            initialTime: _scheduledTime,
            initialApplyToAll: _applyToAll,
            initialOverwrite: _overwriteScheduled,
            onSave: (date, time, applyToAll, overwrite) {
              setState(() {
                _scheduledDate = date;
                _scheduledTime = time;
                _applyToAll = applyToAll;
                _overwriteScheduled = overwrite;
                _markChanged();
              });
            },
          ),
    );
  }

  void _markChanged() {
    if (!_hasChanges) {
      setState(() {
        _hasChanges = true;
      });
    }
  }

  void _confirmExit() {
    if (_hasChanges) {
      showDialog(
        context: context,
        builder:
            (context) => AlertDialog(
              backgroundColor: AppTheme.getCard(context),
              title: Text(
                'Discard changes?',
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
              ),
              content: Text(
                'You have unsaved changes. Are you sure you want to discard them?',
                style: TextStyle(color: AppTheme.getTextSecondary(context)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Discard',
                    style: TextStyle(color: AppTheme.errorRed),
                  ),
                ),
              ],
            ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  void _saveChanges() {
    // Build updated tournament
    var updatedTournament = widget.tournament.copyWith(
      tournamentName: _nameController.text.trim(),
      descriptionEn:
          _descriptionController.text.trim().isNotEmpty
              ? _descriptionController.text.trim()
              : null,
      scheduledDate: _scheduledDate,
      scheduledTime: _scheduledTime,
    );

    // Apply cascade if enabled and date/time are set
    if (_applyToAll && (_scheduledDate != null || _scheduledTime != null)) {
      updatedTournament = _applyCascade(updatedTournament);
    }

    widget.onSave(updatedTournament);

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: AppTheme.getTextPrimary(context),
              size: 20,
            ),
            SizedBox(width: 12),
            Text(
              'Settings saved',
              style: TextStyle(
                color: AppTheme.getTextPrimary(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.pop(context);
  }

  TeamTournamentState _applyCascade(TeamTournamentState tournament) {
    // Update rounds
    List<Round>? updatedRounds;
    if (tournament.rounds != null) {
      updatedRounds =
          tournament.rounds!.map((round) {
            // Only update if TBD or overwrite is enabled
            final shouldUpdate =
                _overwriteScheduled ||
                (round.scheduledDate == null && round.scheduledTime == null);

            if (!shouldUpdate) return round;

            // Update round
            final updatedRound = round.copyWith(
              scheduledDate: _scheduledDate,
              scheduledTime: _scheduledTime,
              status:
                  (_scheduledDate != null && _scheduledTime != null)
                      ? RoundStatus.scheduled
                      : round.status,
            );

            // Update matches in round
            final updatedMatches =
                updatedRound.matches.map((match) {
                  final matchShouldUpdate =
                      _overwriteScheduled ||
                      (match.scheduledDate == null &&
                          match.scheduledTime == null);

                  if (!matchShouldUpdate) return match;

                  return match.copyWith(
                    scheduledDate: _scheduledDate,
                    scheduledTime: _scheduledTime,
                    status:
                        (_scheduledDate != null && _scheduledTime != null)
                            ? MatchStatus.scheduled
                            : match.status,
                  );
                }).toList();

            return updatedRound.copyWith(matches: updatedMatches);
          }).toList();
    }

    // Update groups
    List<Group>? updatedGroups;
    if (tournament.groups != null) {
      updatedGroups =
          tournament.groups!.map((group) {
            final shouldUpdate =
                _overwriteScheduled ||
                (group.scheduledDate == null && group.scheduledTime == null);

            if (!shouldUpdate) return group;

            // Update group itself
            var updatedGroup = group.copyWith(
              scheduledDate: _scheduledDate,
              scheduledTime: _scheduledTime,
              status:
                  (_scheduledDate != null && _scheduledTime != null)
                      ? RoundStatus.scheduled
                      : group.status,
            );

            // Update rounds in group
            final groupRoundsSource = group.rounds;
            if (groupRoundsSource != null) {
              final groupRounds =
                  groupRoundsSource.map((round) {
                    final roundShouldUpdate =
                        _overwriteScheduled ||
                        (round.scheduledDate == null &&
                            round.scheduledTime == null);

                    if (!roundShouldUpdate) return round;

                    final updatedRound = round.copyWith(
                      scheduledDate: _scheduledDate,
                      scheduledTime: _scheduledTime,
                      status:
                          (_scheduledDate != null && _scheduledTime != null)
                              ? RoundStatus.scheduled
                              : round.status,
                    );

                    final updatedMatches =
                        updatedRound.matches.map((match) {
                          final matchShouldUpdate =
                              _overwriteScheduled ||
                              (match.scheduledDate == null &&
                                  match.scheduledTime == null);

                          if (!matchShouldUpdate) return match;

                          return match.copyWith(
                            scheduledDate: _scheduledDate,
                            scheduledTime: _scheduledTime,
                            status:
                                (_scheduledDate != null &&
                                        _scheduledTime != null)
                                    ? MatchStatus.scheduled
                                    : match.status,
                          );
                        }).toList();

                    return updatedRound.copyWith(matches: updatedMatches);
                  }).toList();

              updatedGroup = updatedGroup.copyWith(rounds: groupRounds);
            }

            return updatedGroup;
          }).toList();
    }

    // Update stages (knockout)
    List<Stage>? updatedStages;
    if (tournament.stages != null) {
      updatedStages =
          tournament.stages!.map((stage) {
            // Check if stage itself should be updated
            final stageShouldUpdate =
                _overwriteScheduled ||
                (stage.scheduledDate == null && stage.scheduledTime == null);

            final updatedMatches =
                stage.matches.map((match) {
                  final shouldUpdate =
                      _overwriteScheduled ||
                      (match.scheduledDate == null &&
                          match.scheduledTime == null);

                  if (!shouldUpdate) return match;

                  return match.copyWith(
                    scheduledDate: _scheduledDate,
                    scheduledTime: _scheduledTime,
                    status:
                        (_scheduledDate != null && _scheduledTime != null)
                            ? MatchStatus.scheduled
                            : match.status,
                  );
                }).toList();

            // Also update the stage itself if applicable
            return stage.copyWith(
              matches: updatedMatches,
              scheduledDate:
                  stageShouldUpdate ? _scheduledDate : stage.scheduledDate,
              scheduledTime:
                  stageShouldUpdate ? _scheduledTime : stage.scheduledTime,
            );
          }).toList();
    }

    return tournament.copyWith(
      rounds: updatedRounds,
      groups: updatedGroups,
      stages: updatedStages,
    );
  }

  String _getFormatName(TeamTournamentType type) {
    switch (type) {
      case TeamTournamentType.roundRobin:
        return 'Round Robin';
      case TeamTournamentType.knockout:
        return 'Knockout';
      case TeamTournamentType.groupKnockout:
        return 'Group + Knockout';
    }
  }

  String _getGamesFormatName(GamesFormat format) {
    switch (format) {
      case GamesFormat.firstTo4:
        return 'First to 4';
      case GamesFormat.firstTo6:
        return 'First to 6';
      case GamesFormat.bestOf3:
        return 'Best of 3';
      case GamesFormat.bestOf5:
        return 'Best of 5';
      case GamesFormat.mixed:
        return 'Mixed';
    }
  }
}

/// Dialog for editing tournament schedule with cascade options
class _ScheduleDialog extends StatefulWidget {
  final DateTime? initialDate;
  final String? initialTime;
  final bool initialApplyToAll;
  final bool initialOverwrite;
  final Function(DateTime?, String?, bool, bool) onSave;

  const _ScheduleDialog({
    this.initialDate,
    this.initialTime,
    required this.initialApplyToAll,
    required this.initialOverwrite,
    required this.onSave,
  });

  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  DateTime? _date;
  String? _time;
  late bool _applyToAll;
  late bool _overwrite;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _time = widget.initialTime;
    _applyToAll = widget.initialApplyToAll;
    _overwrite = widget.initialOverwrite;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.event, color: AppTheme.primaryTeal),
                const SizedBox(width: 12),
                Text(
                  'Tournament Schedule',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.getTextPrimary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Date Row
            _buildPickerRow(
              label: 'Date',
              value:
                  _date != null
                      ? DateFormat('EEE, d MMM yyyy').format(_date!)
                      : 'Not set',
              icon: Icons.calendar_today,
              onTap: _pickDate,
              onClear:
                  _date != null ? () => setState(() => _date = null) : null,
            ),

            const SizedBox(height: 12),

            // Time Row
            _buildPickerRow(
              label: 'Time',
              value: _time ?? 'Not set',
              icon: Icons.access_time,
              onTap: _pickTime,
              onClear:
                  _time != null ? () => setState(() => _time = null) : null,
            ),

            const SizedBox(height: 24),
            Divider(color: AppTheme.getBorder(context)),
            const SizedBox(height: 16),

            // Cascade Options
            Text(
              'Apply to:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
            const SizedBox(height: 12),

            // Apply to all checkbox
            _buildCheckbox(
              value: _applyToAll,
              onChanged: (v) => setState(() => _applyToAll = v ?? true),
              title: 'All rounds and matches',
              subtitle: 'Changes TBD elements to Scheduled',
            ),

            const SizedBox(height: 8),

            // Overwrite checkbox
            _buildCheckbox(
              value: _overwrite,
              onChanged:
                  _applyToAll
                      ? (v) => setState(() => _overwrite = v ?? false)
                      : null,
              title: 'Overwrite scheduled elements',
              subtitle: 'Also updates elements with dates set',
              enabled: _applyToAll,
            ),

            const SizedBox(height: 24),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.getTextSecondary(context)),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    widget.onSave(_date, _time, _applyToAll, _overwrite);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Apply',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerRow({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    final isSet = value != 'Not set';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.getSurface(context),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.primaryTeal, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.getTextSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color:
                          isSet
                              ? AppTheme.getTextPrimary(context)
                              : AppTheme.getTextSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(
                  Icons.close,
                  color: AppTheme.getTextSecondary(context),
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckbox({
    required bool value,
    required ValueChanged<bool?>? onChanged,
    required String title,
    required String subtitle,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled && onChanged != null ? () => onChanged(!value) : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: enabled ? onChanged : null,
              activeColor: AppTheme.primaryTeal,
              checkColor: AppTheme.textLight,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          enabled
                              ? AppTheme.getTextPrimary(context)
                              : AppTheme.getTextSecondary(context),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.getTextSecondary(context),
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.getSurface(context),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime() async {
    final initialTime =
        _time != null
            ? TimeOfDay(
              hour: int.parse(_time!.split(':')[0]),
              minute: int.parse(_time!.split(':')[1]),
            )
            : TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.getSurface(context),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _time =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }
}
