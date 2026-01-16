import 'package:flutter/material.dart';
import '../../app_theme.dart';

class AddSetDialog extends StatefulWidget {
  final List<String> allPlayers;
  final int totalPlayers;

  const AddSetDialog({
    super.key,
    required this.allPlayers,
    required this.totalPlayers,
  });

  @override
  State<AddSetDialog> createState() => _AddSetDialogState();
}

class _AddSetDialogState extends State<AddSetDialog> {
  List<String> _team1 = [];
  List<String> _team2 = [];
  bool _makeCurrent = false;

  Set<String> get _selectedPlayers {
    return {..._team1, ..._team2};
  }

  String _getPlayerLocation(String player) {
    if (_team1.contains(player)) return '(Team 1)';
    if (_team2.contains(player)) return '(Team 2)';
    return '';
  }

  bool get _canSubmit {
    // For 4 players: both teams must have 2 players
    if (widget.totalPlayers == 4) {
      return _team1.length == 2 && _team2.length == 2;
    }
    // For 5-6 players: both teams must have 2 players (others sit out)
    return _team1.length == 2 && _team2.length == 2;
  }

  List<String> get _sittingOut {
    return widget.allPlayers
        .where((player) => !_selectedPlayers.contains(player))
        .toList();
  }

  void _showPlayerSelector({
    required String title,
    required List<String> currentSelection,
    required Function(List<String>) onDone,
  }) {
    showDialog(
      context: context,
      builder:
          (context) => _PlayerSelectorDialog(
            title: title,
            allPlayers: widget.allPlayers,
            currentSelection: currentSelection,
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
        side: BorderSide(color: AppTheme.primaryTeal.withOpacity(0.3), width: 1.5),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with gradient and shadow
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingMedium, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryTeal, AppTheme.primaryTeal.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.borderRadiusMedium),
                  topRight: Radius.circular(AppTheme.borderRadiusMedium),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryTeal.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add New Set',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1)),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 22),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Team selection - compact padding
            Padding(
              padding: const EdgeInsets.all(AppTheme.spacingSmall + 4),
              child: Column(
                children: [
                  // Team 1
                  _buildTeamField(
                    label: 'Team 1',
                    selectedPlayers: _team1,
                    teamColor: AppTheme.team1Color,
                    teamBgColor: AppTheme.team1Bg,
                    onTap:
                        () => _showPlayerSelector(
                          title: 'Select Team 1 Players',
                          currentSelection: _team1,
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
                  _buildTeamField(
                    label: 'Team 2',
                    selectedPlayers: _team2,
                    teamColor: AppTheme.team2Color,
                    teamBgColor: AppTheme.team2Bg,
                    onTap:
                        () => _showPlayerSelector(
                          title: 'Select Team 2 Players',
                          currentSelection: _team2,
                          onDone: (selected) => _team2 = selected,
                        ),
                  ),

                  // Show sitting out info
                  if (_sittingOut.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spacingMedium),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingSmall),
                      decoration: BoxDecoration(
                        color: AppTheme.getCard(context),
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusSmall,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_seat,
                            size: 16,
                            color: AppTheme.getTextSecondary(context),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Sitting out: ${_sittingOut.join(', ')}',
                              style: AppTheme.smallText.copyWith(
                                color: AppTheme.getTextSecondary(context),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: AppTheme.spacingMedium),

                  // Make current checkbox
                  CheckboxListTile(
                    title: Text(
                      'Make it the current set',
                      style: AppTheme.bodyText,
                    ),
                    value: _makeCurrent,
                    onChanged: (value) {
                      setState(() {
                        _makeCurrent = value ?? false;
                      });
                    },
                    activeColor: AppTheme.primaryTeal,
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: AppTheme.spacingMedium),

                  // Add button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          _canSubmit
                              ? () {
                                Navigator.pop(context, {
                                  'team1': _team1,
                                  'team2': _team2,
                                  'sittingOut': _sittingOut.join(', '),
                                  'makeCurrent': _makeCurrent,
                                });
                              }
                              : null,
                      style: AppTheme.primaryButton(),
                      child: const Text('Add Set'),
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

  Widget _buildTeamField({
    required String label,
    required List<String> selectedPlayers,
    required Color teamColor,
    required Color teamBgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        decoration: BoxDecoration(
          color: teamBgColor.withOpacity(
            selectedPlayers.isNotEmpty ? 0.2 : 0.1,
          ),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
          border: Border.all(
            color:
                selectedPlayers.isNotEmpty
                    ? teamColor
                    : teamColor.withOpacity(0.5),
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
                          selectedPlayers.isNotEmpty
                              ? teamColor
                              : teamColor.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight:
                          selectedPlayers.isNotEmpty
                              ? FontWeight.bold
                              : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedPlayers.isEmpty
                        ? 'Tap to select 2 players'
                        : selectedPlayers.join(', '),
                    style: AppTheme.bodyText.copyWith(
                      color:
                          selectedPlayers.isEmpty
                              ? AppTheme.getTextSecondary(context)
                              : teamColor,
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
                  selectedPlayers.isNotEmpty
                      ? teamColor
                      : teamColor.withOpacity(0.7),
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
  final Set<String> selectedPlayers;
  final String Function(String) getPlayerLocation;
  final Function(List<String>) onDone;

  const _PlayerSelectorDialog({
    required this.title,
    required this.allPlayers,
    required this.currentSelection,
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
    return !widget.selectedPlayers.contains(player) ||
        widget.currentSelection.contains(player);
  }

  bool _canSelectMore() {
    return _selected.length < 2; // Always 2 for teams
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
                enabled: canSelect || isSelected,
                onChanged:
                    canSelect || isSelected
                        ? (bool? value) {
                          setState(() {
                            if (value == true) {
                              if (_selected.length < 2) {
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
