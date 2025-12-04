import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'main.dart';
import 'models/mixer_tournament_models.dart';

class TournamentSettingsScreen extends StatefulWidget {
  final TournamentState state;
  final Function(bool) onAutoSortChanged;
  final Function(GameFormat)? onGameFormatChanged;

  const TournamentSettingsScreen({
    super.key,
    required this.state,
    required this.onAutoSortChanged,
    this.onGameFormatChanged,
  });

  @override
  State<TournamentSettingsScreen> createState() => _TournamentSettingsScreenState();
}

class _TournamentSettingsScreenState extends State<TournamentSettingsScreen> {
  late bool autoSort;

  @override
  void initState() {
    super.initState();
    autoSort = widget.state.autoSort;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingLarge),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.primaryTeal,
                  AppTheme.primaryTealDark,
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.sports_tennis,
                  size: AppTheme.iconSizeLarge,
                  color: AppTheme.textLight,
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tournament Settings',
                        style: AppTheme.titleText.copyWith(
                          color: AppTheme.textLight,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingTiny),
                      Text(
                        'Configure tournament behavior',
                        style: AppTheme.bodyText.copyWith(
                          color: AppTheme.textLight.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacingLarge),

          // Schedule Section
          _buildSectionHeader('Schedule Management'),
          const SizedBox(height: AppTheme.spacingSmall),
          
          Card(
            color: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              side: BorderSide(color: AppTheme.getBorder(context), width: 1),
            ),
            child: SwitchListTile(
              title: const Text(
                'Auto-sort schedule',
                style: AppTheme.bodyText,
              ),
              subtitle: const Text(
                'Automatically reorder sets for optimal balance when actions are performed',
                style: AppTheme.smallText,
              ),
              value: autoSort,
              onChanged: (value) {
                setState(() {
                  autoSort = value;
                  widget.onAutoSortChanged(value);
                });
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      value 
                        ? 'Auto-sort enabled - schedule will reorder automatically'
                        : 'Auto-sort disabled - schedule order is fixed',
                    ),
                    backgroundColor: AppTheme.successGreen,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              activeColor: AppTheme.primaryTeal,
              secondary: Container(
                padding: const EdgeInsets.all(AppTheme.spacingSmall),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                ),
                child: const Icon(
                  Icons.sort,
                  color: AppTheme.primaryTeal,
                ),
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingMedium),

          // Game Format Setting
          Card(
            color: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              side: BorderSide(color: AppTheme.getBorder(context), width: 1),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(AppTheme.spacingSmall),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                ),
                child: const Icon(
                  Icons.sports_tennis,
                  color: AppTheme.primaryTeal,
                ),
              ),
              title: const Text(
                'Game Format',
                style: AppTheme.bodyText,
              ),
              subtitle: Text(
                getGameFormatDisplayName(widget.state.gameFormat),
                style: AppTheme.smallText,
              ),
              trailing: Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppTheme.getTextSecondary(context),
              ),
              onTap: () => _showGameFormatDialog(),
            ),
          ),

          const SizedBox(height: AppTheme.spacingMedium),

          // Info card explaining auto-sort
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.getCard(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppTheme.primaryTeal,
                      size: AppTheme.iconSizeSmall,
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Text(
                      'About Auto-Sort',
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                const Text(
                  'When enabled, the schedule automatically reorders after each action (complete set, skip, play now, etc.) to maintain optimal balance.',
                  style: AppTheme.smallText,
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                const Text(
                  'The algorithm considers:\n'
                  '• Play count balance\n'
                  '• Preventing back-to-back teams\n'
                  '• Sit-out rotation (5-6 players)\n'
                  '• Rest period fairness',
                  style: AppTheme.smallText,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacingMedium),

          // Info card explaining game format
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.getCard(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppTheme.primaryTeal,
                      size: AppTheme.iconSizeSmall,
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Text(
                      'About Game Format',
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                const Text(
                  'The game format determines how many games are played in each set and how winners are decided.',
                  style: AppTheme.smallText,
                ),
                const SizedBox(height: AppTheme.spacingSmall),
                const Text(
                  'Available formats:\n'
                  '• Best of 3: First to win 2 games\n'
                  '• Best of 5: First to win 3 games\n'
                  '• First to 4: First to win 4 games\n'
                  '• First to 6: First to win 6 games\n'
                  '• Mix: Flexible (2-13 games)',
                  style: AppTheme.smallText,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacingLarge),

          // Tournament Info Section
          _buildSectionHeader('Tournament Info'),
          const SizedBox(height: AppTheme.spacingSmall),
          
          _buildInfoCard(
            icon: Icons.people,
            title: 'Players',
            value: '${widget.state.players.length}',
          ),

          _buildInfoCard(
            icon: Icons.event,
            title: 'Total Sets',
            value: '${widget.state.schedule.length}',
          ),

          _buildInfoCard(
            icon: Icons.check_circle,
            title: 'Completed',
            value: '${widget.state.schedule.where((s) => s.status == 'done').length}',
          ),

          // Online status
          _buildInfoCard(
            icon: widget.state.gameCode != null ? Icons.cloud : Icons.cloud_off,
            title: 'Tournament Type',
            value: widget.state.gameCode != null ? 'Online' : 'Offline',
          ),

          if (widget.state.gameCode != null) ...[
            _buildInfoCard(
              icon: Icons.qr_code,
              title: 'Game Code',
              value: widget.state.gameCode!,
            ),
            _buildInfoCard(
              icon: Icons.people,
              title: 'Guest Access',
              value: _getAccessModeDisplay(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: AppTheme.spacingSmall),
      child: Text(
        title,
        style: AppTheme.labelText.copyWith(
          color: AppTheme.primaryTeal,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      color: AppTheme.getSurface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: BorderSide(color: AppTheme.getBorder(context), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingSmall),
              decoration: BoxDecoration(
                color: AppTheme.getCard(context),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              ),
              child: Icon(
                icon,
                color: AppTheme.getTextSecondary(context),
                size: AppTheme.iconSizeMedium,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: Text(
                title,
                style: AppTheme.bodyText,
              ),
            ),
            Text(
              value,
              style: AppTheme.bodyText.copyWith(
                color: AppTheme.getTextSecondary(context),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getAccessModeDisplay() {
    // This info is stored in Firebase, not in local state
    // For now, show a generic message
    return 'Check share dialog for details';
  }

  void _showGameFormatDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.getSurface(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        ),
        title: const Text(
          'Select Game Format',
          style: AppTheme.titleText,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: GameFormat.values.map((format) {
            return RadioListTile<GameFormat>(
              title: Text(
                getGameFormatDisplayName(format),
                style: AppTheme.bodyText,
              ),
              value: format,
              groupValue: widget.state.gameFormat,
              activeColor: AppTheme.primaryTeal,
              onChanged: (value) {
                Navigator.pop(context);
                if (value != null && widget.onGameFormatChanged != null) {
                  widget.onGameFormatChanged!(value);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Game format changed to ${getGameFormatDisplayName(value)}',
                      ),
                      backgroundColor: AppTheme.successGreen,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.primaryTeal),
            ),
          ),
        ],
      ),
    );
  }
}
