import 'package:flutter/material.dart';
import '../app_theme.dart';

class MatchFilterDialog extends StatefulWidget {
  final List<String> allPlayers;
  final int totalPlayers;
  final List<String> initialTeam1;
  final List<String> initialTeam2;
  final List<String> initialSittingOut;

  const MatchFilterDialog({
    super.key,
    required this.allPlayers,
    required this.totalPlayers,
    this.initialTeam1 = const [],
    this.initialTeam2 = const [],
    this.initialSittingOut = const [],
  });

  @override
  State<MatchFilterDialog> createState() => _MatchFilterDialogState();
}

class _MatchFilterDialogState extends State<MatchFilterDialog> {
  late List<String> _team1;
  late List<String> _team2;
  late List<String> _sittingOut;

  @override
  void initState() {
    super.initState();
    _team1 = List.from(widget.initialTeam1);
    _team2 = List.from(widget.initialTeam2);
    _sittingOut = List.from(widget.initialSittingOut);
  }

  int get _maxSittingOut {
    if (widget.totalPlayers == 4) return 0;
    if (widget.totalPlayers == 5) return 1;
    return 2; // 6 players
  }

  bool get _hasAnyFilter {
    return _team1.isNotEmpty || _team2.isNotEmpty || _sittingOut.isNotEmpty;
  }

  Set<String> get _selectedPlayers {
    return {..._team1, ..._team2, ..._sittingOut};
  }

  String _getPlayerLocation(String player) {
    if (_team1.contains(player)) return '(Team 1)';
    if (_team2.contains(player)) return '(Team 2)';
    if (_sittingOut.contains(player)) return '(Sitting out)';
    return '';
  }

  void _showPlayerSelector({
    required String title,
    required List<String> currentSelection,
    required int maxSelection,
    required Function(List<String>) onDone,
  }) {
    showDialog(
      context: context,
      builder:
          (context) => _PlayerSelectorDialog(
            title: title,
            allPlayers: widget.allPlayers,
            currentSelection: currentSelection,
            maxSelection: maxSelection,
            selectedPlayers: _selectedPlayers,
            getPlayerLocation: _getPlayerLocation,
            onDone: (selected) {
              setState(() {
                onDone(selected);
              });
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.borderRadiusMedium),
                  topRight: Radius.circular(AppTheme.borderRadiusMedium),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filter Sets',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Filter options
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              child: Column(
                children: [
                  // Sitting Out (only if more than 4 players)
                  if (_maxSittingOut > 0) ...[
                    _buildFilterField(
                      label: 'Sitting out',
                      selectedPlayers: _sittingOut,
                      maxSelection: _maxSittingOut,
                      onTap:
                          () => _showPlayerSelector(
                            title: 'Select Sitting Out Players',
                            currentSelection: _sittingOut,
                            maxSelection: _maxSittingOut,
                            onDone: (selected) => _sittingOut = selected,
                          ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                    // Thick separator line
                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppTheme.getBorder(context),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingLarge),
                  ],

                  // Team 1
                  _buildFilterField(
                    label: 'Team 1',
                    selectedPlayers: _team1,
                    maxSelection: 2,
                    teamColor: AppTheme.team1Color,
                    teamBgColor: AppTheme.team1Bg,
                    onTap:
                        () => _showPlayerSelector(
                          title: 'Select Team 1 Players',
                          currentSelection: _team1,
                          maxSelection: 2,
                          onDone: (selected) => _team1 = selected,
                        ),
                  ),

                  const SizedBox(height: AppTheme.spacingSmall),

                  // VS Divider
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppTheme.spacingSmall,
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Divider(color: AppTheme.getBorder(context))),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingMedium,
                          ),
                          child: Text(
                            'VS',
                            style: AppTheme.bodyText.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: AppTheme.getBorder(context))),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.spacingSmall),

                  // Team 2
                  _buildFilterField(
                    label: 'Team 2',
                    selectedPlayers: _team2,
                    maxSelection: 2,
                    teamColor: AppTheme.team2Color,
                    teamBgColor: AppTheme.team2Bg,
                    onTap:
                        () => _showPlayerSelector(
                          title: 'Select Team 2 Players',
                          currentSelection: _team2,
                          maxSelection: 2,
                          onDone: (selected) => _team2 = selected,
                        ),
                  ),

                  const SizedBox(height: AppTheme.spacingLarge),

                  // Done button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          _hasAnyFilter
                              ? () {
                                Navigator.pop(context, {
                                  'team1': _team1,
                                  'team2': _team2,
                                  'sittingOut': _sittingOut,
                                });
                              }
                              : null,
                      style: AppTheme.primaryButton(),
                      child: const Text('Apply Filter'),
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

  Widget _buildFilterField({
    required String label,
    required List<String> selectedPlayers,
    required int maxSelection,
    required VoidCallback onTap,
    Color? teamColor,
    Color? teamBgColor,
  }) {
    final hasTeamColor = teamColor != null && teamBgColor != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        decoration: BoxDecoration(
          color:
              hasTeamColor
                  ? teamBgColor.withOpacity(
                    selectedPlayers.isNotEmpty ? 0.2 : 0.1,
                  )
                  : AppTheme.getSurface(context),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          border: Border.all(
            color:
                hasTeamColor
                    ? (selectedPlayers.isNotEmpty
                        ? teamColor
                        : teamColor.withOpacity(0.5))
                    : (selectedPlayers.isNotEmpty
                        ? AppTheme.primaryTeal
                        : AppTheme.getBorder(context)),
            width: selectedPlayers.isNotEmpty ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTheme.labelText.copyWith(
                      color:
                          hasTeamColor
                              ? (selectedPlayers.isNotEmpty
                                  ? teamColor
                                  : teamColor.withOpacity(0.7))
                              : AppTheme.getTextSecondary(context),
                      fontSize: 12,
                      fontWeight:
                          hasTeamColor && selectedPlayers.isNotEmpty
                              ? FontWeight.bold
                              : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedPlayers.isEmpty
                        ? 'Tap to select (max $maxSelection)'
                        : selectedPlayers.join(', '),
                    style: AppTheme.bodyText.copyWith(
                      color:
                          selectedPlayers.isEmpty
                              ? AppTheme.getTextSecondary(context)
                              : (hasTeamColor
                                  ? teamColor
                                  : AppTheme.getTextPrimary(context)),
                      fontWeight:
                          selectedPlayers.isEmpty
                              ? FontWeight.normal
                              : FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color:
                  hasTeamColor && selectedPlayers.isNotEmpty
                      ? teamColor
                      : AppTheme.getTextSecondary(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerSelectorDialog extends StatefulWidget {
  final String title;
  final List<String> allPlayers;
  final List<String> currentSelection;
  final int maxSelection;
  final Set<String> selectedPlayers;
  final String Function(String) getPlayerLocation;
  final Function(List<String>) onDone;

  const _PlayerSelectorDialog({
    required this.title,
    required this.allPlayers,
    required this.currentSelection,
    required this.maxSelection,
    required this.selectedPlayers,
    required this.getPlayerLocation,
    required this.onDone,
  });

  @override
  State<_PlayerSelectorDialog> createState() => _PlayerSelectorDialogState();
}

class _PlayerSelectorDialogState extends State<_PlayerSelectorDialog> {
  late List<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.currentSelection);
  }

  bool _isPlayerAvailable(String player) {
    // Player is available if not selected elsewhere OR if already in current selection
    return !widget.selectedPlayers.contains(player) ||
        widget.currentSelection.contains(player);
  }

  bool _canSelectMore() {
    // Can select more if haven't reached max selection
    return _selected.length < widget.maxSelection;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.allPlayers.length,
          itemBuilder: (context, index) {
            final player = widget.allPlayers[index];
            final isAvailable = _isPlayerAvailable(player);
            final isSelected = _selected.contains(player);
            final location = widget.getPlayerLocation(player);

            // Calculate if this player can be selected
            final canSelect = isAvailable && (isSelected || _canSelectMore());

            return Opacity(
              opacity: canSelect || isSelected ? 1.0 : 0.4,
              child: CheckboxListTile(
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        player,
                        style: TextStyle(
                          color:
                              isAvailable
                                  ? AppTheme.getTextPrimary(context)
                                  : AppTheme.getTextSecondary(context),
                        ),
                      ),
                    ),
                    if (!isAvailable && location.isNotEmpty)
                      Text(
                        location,
                        style: AppTheme.smallText.copyWith(
                          color: AppTheme.getTextSecondary(context),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
                value: isSelected,
                enabled: isAvailable || isSelected,
                onChanged:
                    isAvailable || isSelected
                        ? (bool? value) {
                          setState(() {
                            if (value == true) {
                              if (_selected.length < widget.maxSelection) {
                                _selected.add(player);
                              }
                            } else {
                              _selected.remove(player);
                            }
                          });
                        }
                        : null,
                activeColor: AppTheme.primaryTeal,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onDone(_selected);
            Navigator.pop(context);
          },
          style: AppTheme.primaryButton(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
