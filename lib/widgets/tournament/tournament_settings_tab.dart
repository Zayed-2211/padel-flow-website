import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app_theme.dart';
import '../../models/team_tournament_models.dart';
import '../dialogs/tournament_schedule_dialog.dart';

/// Settings tab for team tournament screen
/// Shows tournament configuration with editable/read-only modes based on state
class TournamentSettingsTab extends StatefulWidget {
  final TeamTournamentState tournament;
  final bool canEdit;
  final bool isDraft;
  final Function(TeamTournamentState)? onSave;

  const TournamentSettingsTab({
    super.key,
    required this.tournament,
    required this.canEdit,
    required this.isDraft,
    this.onSave,
  });

  @override
  State<TournamentSettingsTab> createState() => _TournamentSettingsTabState();
}

class _TournamentSettingsTabState extends State<TournamentSettingsTab> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;

  // Format settings state
  late TeamTournamentType _selectedType;
  late GamesFormat _selectedGamesFormat;
  late int _selectedSets;
  late String _groupSizePref;
  late int _teamsAdvance;
  late int _matchesPerPairing;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.tournament.tournamentName,
    );
    _descriptionController = TextEditingController(
      text: widget.tournament.descriptionEn ?? '',
    );

    _selectedType = widget.tournament.tournamentType;
    _selectedGamesFormat = widget.tournament.gamesFormat;
    _selectedSets = widget.tournament.setsPerMatch;
    _groupSizePref = widget.tournament.groupSizePreference;
    _teamsAdvance = widget.tournament.teamsAdvancePerGroup;
    _matchesPerPairing = widget.tournament.matchesPerPairing;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(TournamentSettingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tournament.tournamentId != widget.tournament.tournamentId) {
      _nameController.text = widget.tournament.tournamentName;
      _descriptionController.text = widget.tournament.descriptionEn ?? '';

      _selectedType = widget.tournament.tournamentType;
      _selectedGamesFormat = widget.tournament.gamesFormat;
      _selectedSets = widget.tournament.setsPerMatch;
      _groupSizePref = widget.tournament.groupSizePreference;
      _teamsAdvance = widget.tournament.teamsAdvancePerGroup;
      _matchesPerPairing = widget.tournament.matchesPerPairing;
    }
  }

  bool get _isFullyEditable => widget.isDraft || _hasNoGamesPlayed();

  bool _hasNoGamesPlayed() {
    // Check if any matches have been played
    for (final round in widget.tournament.rounds ?? []) {
      for (final match in round.matches) {
        if (match.status == MatchStatus.finished ||
            match.status == MatchStatus.completed ||
            match.status == MatchStatus.playingNow ||
            match.status == MatchStatus.inProgress) {
          return false;
        }
      }
    }
    for (final stage in widget.tournament.stages ?? []) {
      for (final match in stage.matches) {
        if (match.status == MatchStatus.finished ||
            match.status == MatchStatus.completed ||
            match.status == MatchStatus.playingNow ||
            match.status == MatchStatus.inProgress) {
          return false;
        }
      }
    }
    for (final group in widget.tournament.groups ?? []) {
      for (final round in group.rounds) {
        for (final match in round.matches) {
          if (match.status == MatchStatus.finished ||
              match.status == MatchStatus.completed ||
              match.status == MatchStatus.playingNow ||
              match.status == MatchStatus.inProgress) {
            return false;
          }
        }
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Edit mode indicator
          _buildEditModeIndicator(),
          const SizedBox(height: 16),

          // Basic Info Section
          _buildSectionHeader('Basic Info', Icons.info_outline),
          const SizedBox(height: 12),
          _buildBasicInfoCard(),

          const SizedBox(height: 24),

          // Tournament Format Section
          _buildSectionHeader('Tournament Format', Icons.sports_tennis),
          const SizedBox(height: 12),
          _buildFormatCard(),

          const SizedBox(height: 24),

          // Match Configuration Section
          _buildSectionHeader('Match Configuration', Icons.settings),
          const SizedBox(height: 12),
          _buildMatchConfigCard(),

          const SizedBox(height: 24),

          // Schedule Section
          _buildSectionHeader('Schedule', Icons.calendar_today),
          const SizedBox(height: 12),
          _buildScheduleCard(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildEditModeIndicator() {
    final Color color;
    final IconData icon;
    final String text;

    if (widget.isDraft) {
      color = AppTheme.infoBlue;
      icon = Icons.edit_note;
      text = 'DRAFT MODE - All settings are editable';
    } else if (_isFullyEditable) {
      color = AppTheme.successGreen;
      icon = Icons.lock_open;
      text = 'No matches played - Settings editable';
    } else {
      color = AppTheme.warningAmber;
      icon = Icons.lock;
      text = 'Tournament in progress - Settings locked';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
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
          style: AppTheme.titleText.copyWith(
            color: AppTheme.textLight,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildBasicInfoCard() {
    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tournament Name
            Text(
              'Tournament Name',
              style: AppTheme.smallText.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              enabled: widget.canEdit,
              style: const TextStyle(color: AppTheme.textLight),
              decoration: InputDecoration(
                hintText: 'Enter tournament name',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (_) => _autoSave(),
            ),

            const SizedBox(height: 16),

            // Description
            Text(
              'Description (Optional)',
              style: AppTheme.smallText.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              enabled: widget.canEdit,
              style: const TextStyle(color: AppTheme.textLight),
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter description',
                hintStyle: TextStyle(color: AppTheme.getTextSecondary(context)),
                filled: true,
                fillColor: AppTheme.backgroundDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
              onChanged: (_) => _autoSave(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatCard() {
    final isLocked = !_isFullyEditable || !widget.canEdit;
    // Only allow changing structure in Draft mode AND if user can edit
    final canEditStructure = widget.canEdit && widget.isDraft;

    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (canEditStructure)
              _buildDropdown<TeamTournamentType>(
                label: 'Format',
                value: _selectedType,
                items: TeamTournamentType.values,
                labelBuilder: _getFormatName,
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedType = val;
                      _autoSave();
                    });
                  }
                },
              )
            else
              _buildDetailRow(
                'Format',
                _getFormatName(_selectedType),
                locked: isLocked,
              ),

            const Divider(height: 24, color: AppTheme.backgroundDark),
            _buildDetailRow(
              'Teams',
              '${widget.tournament.teams.length} teams',
              locked: isLocked,
            ),

            if (_selectedType == TeamTournamentType.groupKnockout) ...[
              const Divider(height: 24, color: AppTheme.backgroundDark),
              if (canEditStructure)
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdown<String>(
                        label: 'Group Size',
                        value: _groupSizePref,
                        items: const ['prefer3', 'prefer4', 'mix'],
                        labelBuilder: (v) {
                          switch (v) {
                            case 'prefer3':
                              return '3 teams';
                            case 'prefer4':
                              return '4 teams';
                            case 'mix':
                              return 'Auto (Mix)';
                            default:
                              return v;
                          }
                        },
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _groupSizePref = val;
                              _autoSave();
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildDropdown<int>(
                        label: 'Advancing',
                        value: _teamsAdvance,
                        items: [1, 2],
                        labelBuilder: (v) => '$v per group',
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _teamsAdvance = val;
                              _autoSave();
                            });
                          }
                        },
                      ),
                    ),
                  ],
                )
              else ...[
                _buildDetailRow(
                  'Group Size',
                  _groupSizePref == 'prefer3'
                      ? '3 teams per group'
                      : _groupSizePref == 'prefer4'
                      ? '4 teams per group'
                      : 'Auto (Mix)',
                  locked: isLocked,
                ),
                const Divider(height: 24, color: AppTheme.backgroundDark),
                _buildDetailRow(
                  'Advancing',
                  '$_teamsAdvance teams per group',
                  locked: isLocked,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMatchConfigCard() {
    final isLocked = !_isFullyEditable || !widget.canEdit;

    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!isLocked)
              _buildDropdown<int>(
                label: 'Sets per Match',
                value: _selectedSets,
                items: [1, 3, 5],
                labelBuilder: (v) => '$v sets',
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedSets = val;
                      _autoSave();
                    });
                  }
                },
              )
            else
              _buildDetailRow(
                'Sets per Match',
                '$_selectedSets sets',
                locked: isLocked,
              ),

            const Divider(height: 24, color: AppTheme.backgroundDark),

            if (!isLocked)
              _buildDropdown<GamesFormat>(
                label: 'Games Format',
                value: _selectedGamesFormat,
                items: GamesFormat.values,
                labelBuilder: _getGamesFormatName,
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedGamesFormat = val;
                      _autoSave();
                    });
                  }
                },
              )
            else
              _buildDetailRow(
                'Games Format',
                _getGamesFormatName(_selectedGamesFormat),
                locked: isLocked,
              ),

            if (_selectedType == TeamTournamentType.roundRobin) ...[
              const Divider(height: 24, color: AppTheme.backgroundDark),
              if (!isLocked)
                _buildDropdown<int>(
                  label: 'Matches per Pairing',
                  value: _matchesPerPairing,
                  items: [1, 2],
                  labelBuilder: (v) => '${v}x',
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _matchesPerPairing = val;
                        _autoSave();
                      });
                    }
                  },
                )
              else
                _buildDetailRow(
                  'Matches per Pairing',
                  '${_matchesPerPairing}x',
                  locked: isLocked,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleCard() {
    final dateText =
        widget.tournament.scheduledDate != null
            ? DateFormat(
              'EEE, d MMM yyyy',
            ).format(widget.tournament.scheduledDate!)
            : 'Not set';
    final timeText = widget.tournament.scheduledTime ?? 'Not set';
    final hasSchedule =
        widget.tournament.scheduledDate != null ||
        widget.tournament.scheduledTime != null;

    return Card(
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withAlpha(30),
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
                              ? AppTheme.textLight
                              : AppTheme.textSecondary,
                    ),
                  ),
                  if (hasSchedule) ...[
                    const SizedBox(height: 4),
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.canEdit)
              IconButton(
                icon: const Icon(Icons.edit, color: AppTheme.primaryTeal),
                onPressed: _openScheduleDialog,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool locked = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            if (locked)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.lock,
                  color: AppTheme.textSecondary,
                  size: 14,
                ),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.getTextSecondary(context),
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppTheme.textLight,
          ),
        ),
      ],
    );
  }

  /// Auto-save settings when changed
  void _autoSave() {
    if (widget.onSave == null) return;

    final updated = widget.tournament.copyWith(
      tournamentName:
          _nameController.text.trim().isNotEmpty
              ? _nameController.text.trim()
              : widget.tournament.tournamentName,
      descriptionEn:
          _descriptionController.text.trim().isNotEmpty
              ? _descriptionController.text.trim()
              : null,
      tournamentType: _selectedType,
      gamesFormat: _selectedGamesFormat,
      setsPerMatch: _selectedSets,
      groupSizePreference: _groupSizePref,
      teamsAdvancePerGroup: _teamsAdvance,
      matchesPerPairing: _matchesPerPairing,
    );

    widget.onSave!(updated);
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) labelBuilder,
    required Function(T?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.smallText.copyWith(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppTheme.backgroundDark,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderGray),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: AppTheme.surfaceDark,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
              items:
                  items.map((item) {
                    return DropdownMenuItem<T>(
                      value: item,
                      child: Text(labelBuilder(item)),
                    );
                  }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  void _openScheduleDialog() {
    showDialog(
      context: context,
      builder:
          (context) => TournamentScheduleDialog(
            tournament: widget.tournament,
            onSave: (updated) {
              widget.onSave?.call(updated);
            },
          ),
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
