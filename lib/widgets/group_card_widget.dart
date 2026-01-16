import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';
import '../services/standings_calculator.dart';

/// Modern group card widget with progress and qualified teams display
class GroupCardWidget extends StatelessWidget {
  final Group group;
  final VoidCallback onTap;
  final int teamsAdvancePerGroup;

  const GroupCardWidget({
    Key? key, 
    required this.group, 
    required this.onTap,
    this.teamsAdvancePerGroup = 2,
  }) : super(key: key);

  // Text shadow for better visibility
  static const List<Shadow> _textShadow = [
    Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
  ];

  @override
  Widget build(BuildContext context) {
    // Calculate progress from matches
    int completedMatches = 0;
    int totalMatches = 0;
    List<TeamMatch> allMatches = [];
    for (var round in group.rounds) {
      for (var match in round.matches) {
        totalMatches++;
        allMatches.add(match);
        if (match.status.isDone) completedMatches++;
      }
    }
    final progress = totalMatches > 0 ? completedMatches / totalMatches : 0.0;
    final isComplete = completedMatches == totalMatches && totalMatches > 0;

    // Get qualified teams if group is complete
    List<String>? qualifiedTeamNames;
    if (isComplete && group.teams.isNotEmpty) {
      qualifiedTeamNames = _getQualifiedTeams(group.teams, allMatches, teamsAdvancePerGroup);
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: AppTheme.cardDark,
      elevation: 4,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isComplete 
              ? AppTheme.successGreen.withOpacity(0.6) 
              : AppTheme.primaryTeal.withOpacity(0.4),
          width: 1.5,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  // Group name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.groupName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                            shadows: _textShadow,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${group.teams.length} teams • ${group.rounds.length} rounds',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            shadows: _textShadow,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Progress badge
                  _buildProgressBadge(completedMatches, totalMatches, isComplete),
                ],
              ),
              
              // Team names list with standings (vertical for better long name display)
              if (group.teams.isNotEmpty) ...[ 
                const SizedBox(height: 10),
                Builder(builder: (context) {
                  // Calculate standings when some matches are played
                  final standings = completedMatches > 0 
                      ? StandingsCalculator.calculateStandings(group.teams, allMatches)
                      : null;
                  
                  // Sort teams by standings if available, otherwise keep original order
                  List<Team> sortedTeams;
                  if (standings != null && standings.isNotEmpty) {
                    // Create a map of team name to position in standings
                    final standingsOrder = <String, int>{};
                    for (int i = 0; i < standings.length; i++) {
                      standingsOrder[standings[i].teamName] = i;
                    }
                    // Sort teams by their position in standings
                    sortedTeams = List.from(group.teams)
                      ..sort((a, b) {
                        final posA = standingsOrder[a.teamName] ?? 999;
                        final posB = standingsOrder[b.teamName] ?? 999;
                        return posA.compareTo(posB);
                      });
                  } else {
                    sortedTeams = group.teams;
                  }
                  
                  return Column(
                    children: sortedTeams.asMap().entries.map((entry) {
                      final index = entry.key;
                      final team = entry.value;
                      final isDisqualified = team.isDisqualified;
                      
                      // Find standing for this team
                      final standing = standings?.where((s) => s.teamName == team.teamName).firstOrNull;
                      
                      return Container(
                        margin: EdgeInsets.only(
                          bottom: index < sortedTeams.length - 1 ? 6 : 0,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDisqualified 
                              ? AppTheme.errorRed.withOpacity(0.08)
                              : const Color(0xFF1A2F3A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDisqualified 
                                ? AppTheme.errorRed.withOpacity(0.3)
                                : AppTheme.primaryTeal.withOpacity(0.15),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Position number
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: isDisqualified 
                                    ? AppTheme.errorRed.withOpacity(0.2)
                                    : AppTheme.primaryTeal.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Center(
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isDisqualified ? AppTheme.errorRed : AppTheme.primaryTeal,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Team name
                            Expanded(
                              child: Text(
                                team.teamName,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDisqualified ? AppTheme.textSecondary : AppTheme.textPrimary,
                                  fontWeight: FontWeight.w500,
                                  shadows: _textShadow,
                                  decoration: isDisqualified ? TextDecoration.lineThrough : null,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            // DQ badge for disqualified teams
                            if (isDisqualified) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.errorRed.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'DQ',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.errorRed,
                                  ),
                                ),
                              ),
                            ]
                            // Win/Loss stats (only when matches are played and not DQ)
                            else if (standing != null) ...[
                              Text(
                                '${standing.matchesWon}W',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: standing.matchesWon > 0 ? AppTheme.successGreen : AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${standing.matchesLost}L',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: standing.matchesLost > 0 ? AppTheme.errorRed : AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  );
                }),
              ],
              
              const SizedBox(height: 12),
              
              // Progress bar
              Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: const Color(0xFF2A3A4A), // Darker gray
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: LinearGradient(
                        colors: isComplete 
                            ? [AppTheme.successGreen, AppTheme.successGreen.withOpacity(0.8)]
                            : [AppTheme.primaryTeal, AppTheme.primaryTeal.withOpacity(0.7)],
                      ),
                    ),
                  ),
                ),
              ),
              
              // Qualified teams (when complete)
              if (qualifiedTeamNames != null && qualifiedTeamNames.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2F3A), // Darker background
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.successGreen.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      // Arrow/forward icon instead of trophy
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded, 
                          size: 14, 
                          color: AppTheme.successGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Qualifies: ',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          shadows: _textShadow,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          qualifiedTeamNames.join(', '),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.successGreen,
                            shadows: _textShadow,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 10),
              
              // Bottom row: Schedule + Arrow
              Row(
                children: [
                  // Schedule info
                  if (group.scheduledDate != null || group.scheduledTime != null)
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 14,
                            color: AppTheme.textSecondary.withOpacity(0.8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatSchedule(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              shadows: _textShadow,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  
                  // Arrow
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build progress badge showing X/Y completed
  Widget _buildProgressBadge(int completed, int total, bool isComplete) {
    final Color bgColor;
    final Color textColor;
    final Color borderColor;
    
    if (isComplete) {
      bgColor = AppTheme.successGreen;
      textColor = Colors.white;
      borderColor = AppTheme.successGreen;
    } else if (completed > 0) {
      bgColor = AppTheme.primaryTeal.withOpacity(0.25);
      textColor = AppTheme.primaryTeal;
      borderColor = AppTheme.primaryTeal;
    } else {
      bgColor = const Color(0xFF2A3A4A);
      textColor = AppTheme.textSecondary;
      borderColor = AppTheme.borderGray;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor.withOpacity(0.6), width: 1),
      ),
      child: Text(
        isComplete ? 'Done' : '$completed / $total',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: textColor,
          shadows: _textShadow,
        ),
      ),
    );
  }

  /// Format schedule in compact format
  String _formatSchedule() {
    final parts = <String>[];
    if (group.scheduledDate != null) {
      parts.add(DateFormat('d MMM').format(group.scheduledDate!));
    }
    if (group.scheduledTime != null) {
      parts.add(group.scheduledTime!);
    }
    return parts.join(' • ');
  }

  /// Get qualified team names using proper standings calculation
  /// Uses the same tiebreaker logic as the standings tab:
  /// 1. Points (higher first)
  /// 2. Games won (higher first - tiebreaker)
  /// 3. Goal difference (higher first - tiebreaker)
  /// 4. Alphabetical by name (final tiebreaker)
  List<String> _getQualifiedTeams(List<Team> teams, List<TeamMatch> matches, int qualifyCount) {
    // Use StandingsCalculator for proper tiebreaker logic
    final standings = StandingsCalculator.calculateStandings(teams, matches);
    
    // Return top N team names based on qualifier count
    return standings.take(qualifyCount).map((s) => s.teamName).toList();
  }
}
