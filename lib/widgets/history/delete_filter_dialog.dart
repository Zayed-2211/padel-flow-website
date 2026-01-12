import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../app_theme.dart';
import '../../models/unified_tournament.dart';
import '../../models/mixer_tournament_models.dart';
import '../../services/team_tournament_storage.dart';
import '../../services/mixer_firebase_service.dart';
import '../../services/auth_service.dart';

class DeleteFilterDialog extends StatefulWidget {
  final List<UnifiedTournament> allTournaments;
  final Set<dynamic> favoriteTournamentIds;
  final VoidCallback onDelete;

  const DeleteFilterDialog({
    Key? key,
    required this.allTournaments,
    required this.favoriteTournamentIds,
    required this.onDelete,
  }) : super(key: key);

  @override
  State<DeleteFilterDialog> createState() => _DeleteFilterDialogState();
}

class _DeleteFilterDialogState extends State<DeleteFilterDialog> {
  bool selectAll = false;
  bool filterActive = false;
  bool filterFinished = false;
  bool filterOnline = false;
  bool filterOffline = false;
  bool keepFavorites = true; // Default: true (protect favorites)

  List<UnifiedTournament> get filteredTournaments {
    // Convert UnifiedTournament back to TournamentState for deletion logic
    // Note: This assumes we are only deleting mixer tournaments or that TournamentState can handle team tournaments partially?
    // Actually, UnifiedTournament wraps either TournamentState or TeamTournamentState.
    // The original code used TournamentState.fromJson(item) which implies it was only handling mixer tournaments or the JSON structure is compatible.
    // However, allTournaments is List<UnifiedTournament>.
    // We need to extract the underlying tournament state.

    // Wait, the original code had:
    // List<TournamentState> filtered = List.from(widget.allTournaments);
    // This implies allTournaments was List<TournamentState> in the original code?
    // Let's check the original code again.
    // In tournament_history_screen.dart:
    // List<UnifiedTournament> allTournaments = [];
    // But _DeleteFilterDialog definition:
    // final List<UnifiedTournament> allTournaments;
    // But in _DeleteFilterDialogState:
    // List<TournamentState> get filteredTournaments {
    //   List<TournamentState> filtered = List.from(widget.allTournaments);
    // }
    // This looks like a type mismatch in the original code if allTournaments is UnifiedTournament but it tries to cast to TournamentState?
    // Or maybe UnifiedTournament extends TournamentState? No.
    // Let's check the original code carefully.
    // Line 827: List<TournamentState> filtered = List.from(widget.allTournaments);
    // If widget.allTournaments is List<UnifiedTournament>, this line would fail at runtime if the types don't match.
    // Unless UnifiedTournament is compatible.

    // Actually, looking at the original code in Step 681:
    // class _DeleteFilterDialog extends StatefulWidget {
    //   final List<UnifiedTournament> allTournaments;
    // ...
    // List<TournamentState> get filteredTournaments {
    //   List<TournamentState> filtered = List.from(widget.allTournaments);

    // This looks like a bug in the original code or I am missing something.
    // UnifiedTournament is a wrapper.
    // If I look at `_performDeletion`, it uses `toDelete.map((t) => t.id)`.
    // `UnifiedTournament` has `id`. `TournamentState` has `id`.
    // But `List.from` doesn't automatically convert.

    // I suspect the original code might have been using `List<TournamentState>` for `allTournaments` in the dialog, but the screen passes `allTournaments` which is `List<UnifiedTournament>`.
    // Let's check `_showDeleteHistoryDialog` in Step 667:
    // _DeleteFilterDialog(
    //   allTournaments: allTournaments,
    // ...
    // And `allTournaments` in the screen is `List<UnifiedTournament>`.

    // So the original code:
    // List<TournamentState> filtered = List.from(widget.allTournaments);
    // This MUST be throwing an error if run, or Dart's dynamic typing is hiding it until runtime.
    // Or `UnifiedTournament` is not what I think it is.

    // I will fix this by using `UnifiedTournament` in the dialog instead of `TournamentState`.
    // And in `_performDeletion`, I will use `unified.id`.

    List<UnifiedTournament> filtered = List.from(widget.allTournaments);

    // If Select All is checked, show all
    if (selectAll) {
      // Apply favorite filter if enabled
      if (keepFavorites) {
        filtered =
            filtered
                .where(
                  (t) =>
                      t.id == null ||
                      !widget.favoriteTournamentIds.contains(t.id!),
                )
                .toList();
      }
      return filtered; // Returns List<UnifiedTournament>
    }

    // If no filters selected, show none
    if (!filterActive && !filterFinished && !filterOnline && !filterOffline) {
      return [];
    }

    // Apply selected filters
    List<UnifiedTournament> result = [];

    for (var tournament in filtered) {
      bool matches = false;

      // Check status filters
      if (filterActive && !tournament.isFinished) matches = true;
      if (filterFinished && tournament.isFinished) matches = true;

      // Check online/offline filters
      if (filterOnline && tournament.gameCode != null) matches = true;
      if (filterOffline && tournament.gameCode == null) matches = true;

      // If tournament matches any filter, include it
      if (matches) {
        // Check if we should keep favorites
        if (keepFavorites &&
            tournament.id != null &&
            widget.favoriteTournamentIds.contains(tournament.id!)) {
          continue; // Skip favorites
        }
        result.add(tournament);
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final toDelete = filteredTournaments;

    return AlertDialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      title: const Row(
        children: [
          Icon(Icons.delete_outline, color: AppTheme.errorRed),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Delete Tournaments',
              style: AppTheme.titleText,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select filters to delete tournaments:',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            const SizedBox(height: AppTheme.spacingMedium),

            // Select All checkbox
            CheckboxListTile(
              title: const Text('Select All', style: AppTheme.bodyText),
              value: selectAll,
              onChanged: (value) {
                setState(() {
                  selectAll = value ?? false;
                  if (selectAll) {
                    // Uncheck individual filters when Select All is checked
                    filterActive = false;
                    filterFinished = false;
                    filterOnline = false;
                    filterOffline = false;
                  }
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const Divider(height: 16),

            // Filter checkboxes
            CheckboxListTile(
              title: const Text('Active Tournaments', style: AppTheme.bodyText),
              value: filterActive,
              onChanged: (value) {
                setState(() {
                  filterActive = value ?? false;
                  if (filterActive) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: Text(
                'Finished Tournaments',
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
              ),
              value: filterFinished,
              onChanged: (value) {
                setState(() {
                  filterFinished = value ?? false;
                  if (filterFinished) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: const Text('Online Tournaments', style: AppTheme.bodyText),
              value: filterOnline,
              onChanged: (value) {
                setState(() {
                  filterOnline = value ?? false;
                  if (filterOnline) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              title: Text(
                'Offline Tournaments',
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
              ),
              value: filterOffline,
              onChanged: (value) {
                setState(() {
                  filterOffline = value ?? false;
                  if (filterOffline) selectAll = false;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const Divider(height: 24),

            // Keep favorites toggle
            SwitchListTile(
              title: const Text('Keep Favorites', style: AppTheme.bodyText),
              subtitle: Text(
                'Protect starred tournaments from deletion',
                style: TextStyle(
                  color: AppTheme.getTextSecondary(context),
                  fontSize: 12,
                ),
              ),
              value: keepFavorites,
              onChanged: (value) {
                setState(() {
                  keepFavorites = value;
                });
              },
              activeColor: AppTheme.primaryTeal,
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: AppTheme.spacingMedium),

            // Preview count - responsive single line (centered)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      toDelete.isEmpty
                          ? AppTheme.successGreen.withOpacity(0.2)
                          : AppTheme.errorRed.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(
                    AppTheme.borderRadiusSmall,
                  ),
                  border: Border.all(
                    color:
                        toDelete.isEmpty
                            ? AppTheme.successGreen
                            : AppTheme.errorRed,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      toDelete.isEmpty ? Icons.check_circle : Icons.warning,
                      color:
                          toDelete.isEmpty
                              ? AppTheme.successGreen
                              : AppTheme.errorRed,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        toDelete.isEmpty
                            ? 'No tournaments to delete'
                            : '${toDelete.length} to delete',
                        style: AppTheme.bodyText.copyWith(
                          color:
                              toDelete.isEmpty
                                  ? AppTheme.successGreen
                                  : AppTheme.errorRed,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: AppTheme.spacingSmall),
        ElevatedButton(
          onPressed:
              toDelete.isEmpty
                  ? null
                  : () => _confirmDeletion(context, toDelete),
          style: AppTheme.dangerButton(),
          child: const Text('Delete'),
        ),
      ],
    );
  }

  Future<void> _confirmDeletion(
    BuildContext context,
    List<UnifiedTournament> toDelete,
  ) async {
    // First confirmation
    final confirm1 = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'Confirm Deletion',
              style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
            ),
            content: Text(
              'You are about to delete ${toDelete.length} tournament${toDelete.length == 1 ? '' : 's'}. This action cannot be undone!',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.dangerButton(),
                child: const Text('Continue'),
              ),
            ],
          ),
    );

    if (confirm1 != true || !context.mounted) return;

    // Second confirmation
    final confirm2 = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: AppTheme.getSurface(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            title: Text(
              'Final Confirmation',
              style: AppTheme.titleText.copyWith(color: AppTheme.errorRed),
            ),
            content: Text(
              'This is your last chance. Are you absolutely sure?',
              style: TextStyle(color: AppTheme.getTextPrimary(context)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: AppTheme.spacingSmall),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: AppTheme.dangerButton(),
                child: const Text('Delete Now'),
              ),
            ],
          ),
    );

    if (confirm2 != true || !context.mounted) return;

    // Perform deletion
    await _performDeletion(context, toDelete);
  }

  Future<void> _performDeletion(
    BuildContext context,
    List<UnifiedTournament> toDelete,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Separate mixer and team tournaments
      final mixerToDelete = toDelete.where((t) => t.type == 'mixer').toList();
      final teamToDelete = toDelete.where((t) => t.type == 'team').toList();

      final mixerIdsToDelete =
          mixerToDelete.map((t) => t.id).where((id) => id != null).toSet();
      final teamIdsToDelete =
          teamToDelete
              .map((t) => t.id as int?)
              .where((id) => id != null)
              .cast<int>()
              .toSet();

      // Delete mixer tournaments
      if (mixerToDelete.isNotEmpty) {
          final authService = AuthService();
          final mixerService = MixerFirebaseService();
          final currentUserEmail = authService.currentUserEmail;

          for (final unified in mixerToDelete) {
             // 1. Cloud Deletion (if Creator & Online)
             if (unified.gameCode != null) {
                // We need to check if this user is the creator.
                // We don't have the full TournamentState easily accessible if we just have UnifiedTournament wrapper
                // unless we cast it.
                if (unified.tournament is TournamentState) {
                   final t = unified.tournament as TournamentState;
                   // Check if Creator
                   // Note: We might not have 'Admin' role in t.userRole if it wasn't synced perfectly, 
                   // so we check creatorEmail/Id if available, or fallback to local role.
                   final isCreator = (t.creatorEmail != null && t.creatorEmail == currentUserEmail) || 
                                     t.userRole == 'Admin';
                   
                   if (isCreator) {
                      try {
                         await mixerService.deleteTournament(unified.gameCode!);
                         if (kDebugMode) print('🗑️ Cloud delete: ${unified.gameCode}');
                      } catch (e) {
                         if (kDebugMode) print('⚠️ Cloud delete failed: $e');
                      }
                   }
                }
                // Always remove from User Profile
                await authService.removeTournamentFromUser(unified.gameCode!);
             }
          }

          // 2. Local Deletion
          final historyStr = prefs.getString('padelTournamentsHistory');
          if (historyStr != null) {
            final historyJson = jsonDecode(historyStr) as List;
            final remainingHistory =
                historyJson.where((item) {
                  try {
                    final t = TournamentState.fromJson(item);
                    return t.id == null || !mixerIdsToDelete.contains(t.id);
                  } catch (e) {
                    return true;
                  }
                }).toList();

            if (remainingHistory.isEmpty) {
              await prefs.remove('padelTournamentsHistory');
            } else {
              await prefs.setString(
                'padelTournamentsHistory',
                jsonEncode(remainingHistory),
              );
            }
          }
          
          // Clear active if matches
          final activeStr = prefs.getString('padelTournamentState');
          if (activeStr != null) {
            try {
              final activeJson = jsonDecode(activeStr);
              final activeTournament = TournamentState.fromJson(activeJson);
              if (activeTournament.id != null && mixerIdsToDelete.contains(activeTournament.id)) {
                 await prefs.remove('padelTournamentState');
              }
            } catch (e) { }
          }
      }

      // Delete team tournaments from history
      if (teamIdsToDelete.isNotEmpty) {
        final teamStorage = TeamTournamentStorage();

        for (final id in teamIdsToDelete) {
          try {
            await teamStorage.deleteFromHistory(id);
          } catch (e) {
            if (kDebugMode) print('Error deleting team tournament $id: $e');
          }
        }

        // Check if active team tournament should be deleted
        final activeTeam = await teamStorage.loadActiveTournament();
        if (activeTeam != null &&
            activeTeam.tournamentId != null &&
            teamIdsToDelete.contains(activeTeam.tournamentId)) {
          await teamStorage.clearActiveTournament();
        }
      }

      if (context.mounted) {
        Navigator.pop(context); // Close filter dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${toDelete.length} tournament${toDelete.length == 1 ? '' : 's'} deleted',
            ),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }

      widget.onDelete();
    } catch (e) {
      if (kDebugMode) print('Error deleting tournaments: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error deleting tournaments'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }
}
