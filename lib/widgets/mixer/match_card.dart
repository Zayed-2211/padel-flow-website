import 'package:flutter/material.dart';
import '../../app_theme.dart';
import '../../models/mixer_tournament_models.dart';

/// Premium shadow for text visibility on any background
const List<Shadow> _textShadow = [
  Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1)),
  Shadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
];

/// Light shadow for secondary text
const List<Shadow> _lightTextShadow = [
  Shadow(color: Colors.black38, blurRadius: 2, offset: Offset(0, 1)),
];

class MixerMatchCard extends StatefulWidget {
  final PadelMatch match;
  final int index;
  final Function(int index, String action, {int? team}) onAction;
  final Function(int games) onGameCountChanged;
  final List<int> availableGameCounts;
  final bool canEdit;
  final bool isNextUp;       // Calculated by parent based on display position
  final bool isPrioritized;  // Show indicator for manual priority

  const MixerMatchCard({
    Key? key,
    required this.match,
    required this.index,
    required this.onAction,
    required this.onGameCountChanged,
    required this.availableGameCounts,
    this.canEdit = true,
    required this.isNextUp,
    this.isPrioritized = false,
  }) : super(key: key);

  @override
  State<MixerMatchCard> createState() => _MixerMatchCardState();
}

class _MixerMatchCardState extends State<MixerMatchCard> with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  
  // Local state for swap preview (only affects visuals until Save is pressed)
  int? _previewWinner;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
  }
  
  @override
  void didUpdateWidget(MixerMatchCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset preview when editing stops
    if (!widget.match.isEditing && oldWidget.match.isEditing) {
      _previewWinner = null;
    }
    // Initialize preview when editing starts
    if (widget.match.isEditing && !oldWidget.match.isEditing) {
      // If winner is null (e.g., skipped match), default to Team 1 so SWAP works
      _previewWinner = widget.match.winner ?? 1;
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isCurrent = widget.match.status == 'current' || widget.match.status == 'active';
    final bool isNextUp = widget.isNextUp;  // Use parent-calculated value
    final bool isDone = widget.match.status == 'done';
    final bool isSkipped = widget.match.status == 'skipped';
    
    Widget? statusBadge;
    BoxBorder? border;

    switch (widget.match.status) {
      case 'active': 
      case 'current':
        statusBadge = _buildPremiumBadge('PLAYING NOW', AppTheme.primaryTeal);
        break;
      case 'done':
        statusBadge = _buildPremiumBadge('FINISHED', AppTheme.successGreen);
        break;
      case 'skipped':
        statusBadge = _buildPremiumBadge('SKIPPED', AppTheme.errorRed);
        break;
      default:
        if (isNextUp) {
           statusBadge = _buildPremiumBadge('UP NEXT', AppTheme.infoBlue);
        } else if (widget.isPrioritized) {
           statusBadge = _buildPremiumBadge('⭐ PRIORITIZED', AppTheme.warningAmber);
        }
        break;
    }

    if (widget.match.isEditing) {
       statusBadge = _buildPremiumBadge('EDITING', AppTheme.warningAmber);
    }
    
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        List<BoxShadow> shadows = [
           BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ];
        
        if (isCurrent) {
           shadows = [
             BoxShadow(
               color: AppTheme.primaryTeal.withOpacity(0.5 * _glowAnimation.value),
               blurRadius: 20 * _glowAnimation.value,
               spreadRadius: 3 * _glowAnimation.value,
             ),
             ...shadows
           ];
           border = Border.all(
             color: AppTheme.primaryTeal.withOpacity(0.8 + 0.2 * _glowAnimation.value), 
             width: 2.5
           );
        } else if (isNextUp) {
           border = Border.all(color: AppTheme.infoBlue.withOpacity(0.7), width: 2);
        } else if (widget.match.isEditing) {
           border = Border.all(color: AppTheme.warningAmber, width: 2.5);
        } else if (isDone) {
           // Finished sets - green tinted border to show completion
           border = Border.all(color: AppTheme.successGreen.withOpacity(0.5), width: 1.5);
        } else if (isSkipped) {
           // Skipped sets - reddish tinted border
           border = Border.all(color: AppTheme.errorRed.withOpacity(0.4), width: 1.5);
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.getCard(context),
            borderRadius: BorderRadius.circular(10),
            border: border,
            boxShadow: shadows,
          ),
          child: child,
        );
      },
      child: Column(
        children: [
          // HEADER ROW
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      (widget.match.setName ?? 'SET ${widget.match.originalIndex + 1}').toUpperCase(),
                      style: TextStyle(
                        color: AppTheme.getTextSecondary(context),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        fontSize: 13,
                        shadows: _lightTextShadow,
                      ),
                    ),
                  ),
                ),
                if (statusBadge != null) statusBadge,
                
                // 3-Dot Menu for Prioritizing (hide for already prioritized or next-up sets)
                if (widget.canEdit && widget.match.status == 'upcoming' && !widget.match.isEditing && !isNextUp && !widget.isPrioritized) ...[
                   const SizedBox(width: 8),
                   SizedBox(
                     height: 24,
                     width: 24,
                     child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert, color: AppTheme.getTextSecondary(context), size: 18),
                      onSelected: (value) {
                        if (value == 'prioritize') {
                          widget.onAction(widget.index, 'prioritize');
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'prioritize',
                          child: Row(
                            children: [
                              Icon(Icons.vertical_align_top, color: AppTheme.primaryTeal, size: 20),
                              SizedBox(width: 12),
                              Text('Move to Next Up'),
                            ],
                          ),
                        ),
                      ],
                    ),
                   ),
                ] else if (!(isCurrent) && !(widget.match.isEditing)) ...[ 
                   // Maintain height consistency if no menu
                ],
              ],
            ),
          ),
          
          const Divider(height: 1, thickness: 0.5),

          // CONTENT BODY
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            child: Column(
              children: [
                 // Sitting Out (Moved to Top) - Full width, 8px radius like serve order
                if (widget.match.sittingOut != null && widget.match.sittingOut!.isNotEmpty) ...[
                   Container(
                     width: double.infinity,
                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                     margin: const EdgeInsets.only(bottom: 12),
                     decoration: BoxDecoration(
                       color: AppTheme.getBackground(context).withOpacity(0.5),
                       borderRadius: BorderRadius.circular(8),
                       border: Border.all(color: AppTheme.borderGray.withOpacity(0.3), width: 1),
                     ),
                     child: FittedBox(
                       fit: BoxFit.scaleDown,
                       child: Text(
                          'Sitting out: ${widget.match.sittingOut}',
                          style: TextStyle(
                            color: AppTheme.getTextSecondary(context),
                            fontStyle: FontStyle.italic,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            shadows: _lightTextShadow,
                          ),
                        ),
                     ),
                   ),
                ],

                // TEAMS ROW
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // TEAM 1
                      Expanded(
                        child: _buildTeamContainer(
                          context, 
                          widget.match.team1, 
                          AppTheme.team1Color, 
                          AppTheme.team1Bg,
                          // Use preview winner when editing (with fallback to actual winner), otherwise use actual winner
                          // Include skipped status when editing to show preview highlighting
                          isWinner: (widget.match.status == 'done' || (widget.match.status == 'skipped' && widget.match.isEditing)) && 
                              (widget.match.isEditing 
                                  ? (_previewWinner ?? widget.match.winner) == 1 
                                  : widget.match.winner == 1),
                          isLoser: (widget.match.status == 'done' || (widget.match.status == 'skipped' && widget.match.isEditing)) && 
                              (widget.match.isEditing 
                                  ? (_previewWinner ?? widget.match.winner) == 2 
                                  : widget.match.winner == 2),
                        ),
                      ),
                      
                      // VS
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            'VS',
                            style: TextStyle(
                              color: AppTheme.getTextSecondary(context),
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              shadows: _lightTextShadow,
                            ),
                          ),
                        ),
                      ),
  
                      // TEAM 2
                      Expanded(
                        child: _buildTeamContainer(
                          context, 
                          widget.match.team2, 
                          AppTheme.team2Color, 
                          AppTheme.team2Bg,
                          isWinner: (widget.match.status == 'done' || (widget.match.status == 'skipped' && widget.match.isEditing)) && 
                              (widget.match.isEditing 
                                  ? (_previewWinner ?? widget.match.winner) == 2 
                                  : widget.match.winner == 2),
                          isLoser: (widget.match.status == 'done' || (widget.match.status == 'skipped' && widget.match.isEditing)) && 
                              (widget.match.isEditing 
                                  ? (_previewWinner ?? widget.match.winner) == 1 
                                  : widget.match.winner == 1),
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Serving Order (Below Teams) - Full width - ONLY show for active/upcoming matches
                if (widget.match.servingOrder != null && 
                    widget.match.servingOrder!.isNotEmpty && 
                    widget.match.status != 'done' && 
                    widget.match.status != 'skipped') ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.primaryTeal.withOpacity(0.3), width: 1),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sports_tennis, size: 14, color: AppTheme.primaryTeal, shadows: _lightTextShadow),
                          const SizedBox(width: 6),
                          Text(
                            'Serve: ${widget.match.servingOrder!.take(2).join(' → ')}',
                            style: TextStyle(
                              color: AppTheme.primaryTeal,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              shadows: _lightTextShadow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                
                // ACTION BUTTONS
                if (widget.canEdit) ...[
                   const SizedBox(height: 20),
                   _buildActionButtons(context, isCurrent),
                ]
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamContainer(BuildContext context, List<String> players, Color color, Color bg, {bool isWinner = false, bool isLoser = false}) {
    // Determine container color based on win/lose state
    Color containerBg = bg;
    Color borderColor = bg.withOpacity(0.6);
    double borderWidth = 1.5;
    List<BoxShadow>? shadows;
    
    if (isWinner) {
      containerBg = AppTheme.successGreen;
      borderColor = AppTheme.successGreen;
      borderWidth = 2;
      shadows = [BoxShadow(color: AppTheme.successGreen.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)];
    } else if (isLoser) {
      containerBg = AppTheme.errorRed.withOpacity(0.7);
      borderColor = AppTheme.errorRed.withOpacity(0.5);
      borderWidth = 1.5;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: containerBg.withOpacity(isWinner || isLoser ? 0.6 : 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              players.isNotEmpty ? players[0] : '?',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
                shadows: _textShadow,
              ),
            ),
          ),
          if (players.length > 1) ...[
             const SizedBox(height: 4),
             FittedBox(
               fit: BoxFit.scaleDown,
               child: Text(
                players[1],
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  shadows: _textShadow,
                ),
              ),
             ),
          ],
        ],
      ),
    );
  }

  Widget _buildPremiumBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 0.5,
          shadows: const [
            Shadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildActionButtons(BuildContext context, bool isCurrent) {
    if (widget.match.isEditing) {
       return _buildEditActions(context);
    }

    // FINISHED/SKIPPED - Compact edit button
    if (widget.match.status == 'done' || widget.match.status == 'skipped') {
       return OutlinedButton.icon(
         icon: const Icon(Icons.edit_note_rounded, size: 18),
         label: const Text('EDIT'),
         style: OutlinedButton.styleFrom(
           foregroundColor: AppTheme.getTextSecondary(context),
           side: BorderSide(color: AppTheme.borderGray.withOpacity(0.5), width: 1),
           padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
         ),
         onPressed: () => widget.onAction(widget.index, 'start-edit'),
       );
    }
    
    // PLAYABLE STATE
    if (isCurrent) {
       return Row(
         children: [
           // TEAM 1 WON
           Expanded(
             flex: 3,
             child: Container(
               decoration: BoxDecoration(
                 borderRadius: BorderRadius.circular(10),
                 boxShadow: [BoxShadow(color: AppTheme.team1Color.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4))],
                 gradient: AppTheme.winGradient(AppTheme.team1Color),
                 border: Border.all(color: AppTheme.team1Color.withOpacity(0.5), width: 1),
               ),
               child: ElevatedButton(
                 onPressed: () => widget.onAction(widget.index, 'win', team: 1),
                 style: ElevatedButton.styleFrom(
                   backgroundColor: Colors.transparent,
                   shadowColor: Colors.transparent,
                   padding: const EdgeInsets.symmetric(vertical: 14),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                 ),
                 child: FittedBox(
                   fit: BoxFit.scaleDown,
                   child: Text('TEAM 1 WON', style: TextStyle(
                     fontWeight: FontWeight.bold, 
                     fontSize: 12,
                     shadows: _textShadow,
                   )),
                 ),
               ),
             ),
           ),
           
           const SizedBox(width: 12),
           
           // SKIP (Middle - Outlined)
           Expanded(
             flex: 2,
             child: OutlinedButton(
               onPressed: () => widget.onAction(widget.index, 'skip'),
               style: OutlinedButton.styleFrom(
                 foregroundColor: AppTheme.warningAmber,
                 side: const BorderSide(color: AppTheme.warningAmber, width: 1.5),
                 padding: const EdgeInsets.symmetric(vertical: 14),
                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
               ),
               child: const Text('SKIP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
             ),
           ),

           const SizedBox(width: 12),

           // TEAM 2 WON
           Expanded(
             flex: 3,
              child: Container(
               decoration: BoxDecoration(
                 borderRadius: BorderRadius.circular(10),
                 boxShadow: [BoxShadow(color: AppTheme.team2Color.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4))],
                 gradient: AppTheme.winGradient(AppTheme.team2Color),
                 border: Border.all(color: AppTheme.team2Color.withOpacity(0.5), width: 1),
               ),
               child: ElevatedButton(
                 onPressed: () => widget.onAction(widget.index, 'win', team: 2),
                 style: ElevatedButton.styleFrom(
                   backgroundColor: Colors.transparent,
                   shadowColor: Colors.transparent,
                   padding: const EdgeInsets.symmetric(vertical: 14),
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                 ),
                 child: FittedBox(
                   fit: BoxFit.scaleDown,
                   child: Text('TEAM 2 WON', style: TextStyle(
                     fontWeight: FontWeight.bold, 
                     fontSize: 12,
                     shadows: _textShadow,
                   )),
                 ),
               ),
             ),
           ),
         ],
       );
    }
    
    // UPCOMING
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('START MATCH'),
         style: OutlinedButton.styleFrom(
           foregroundColor: AppTheme.primaryTeal,
           side: const BorderSide(color: AppTheme.primaryTeal, width: 1.5),
           padding: const EdgeInsets.symmetric(vertical: 14),
           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
         ),
        onPressed: () => widget.onAction(widget.index, 'play'),
      ),
    );
  }
  
  Widget _buildEditActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.warningAmber.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.warningAmber.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          // Score dropdown row with SWAP button
          Row(
            children: [
              Icon(Icons.sports_score_rounded, size: 18, color: AppTheme.warningAmber),
              const SizedBox(width: 8),
              Text('SCORE', style: TextStyle(
                color: AppTheme.warningAmber, 
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.0,
              )),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.getCard(context),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.warningAmber.withOpacity(0.3)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: widget.match.gamesCount,
                      items: widget.availableGameCounts.map((g) => DropdownMenuItem(
                        value: g, 
                        child: Text('$g GAMES', style: const TextStyle(fontSize: 13)),
                      )).toList(), 
                      onChanged: (v) => v != null ? widget.onGameCountChanged(v) : null,
                      style: TextStyle(color: AppTheme.getTextPrimary(context), fontWeight: FontWeight.w600),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                      isExpanded: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Swap winner button - next to score
              SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                  label: const Text('SWAP', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    setState(() {
                      // Toggle preview winner between 1 and 2
                      _previewWinner = _previewWinner == 1 ? 2 : 1;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryTeal,
                    side: BorderSide(color: AppTheme.primaryTeal.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Action buttons row: SKIP, CANCEL, SAVE
          Row(
            children: [
              // Skip button with confirmation
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.skip_next_rounded, size: 16),
                  label: const Text('SKIP', style: TextStyle(fontSize: 12)),
                  onPressed: () => _showSkipConfirmation(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorRed,
                    side: BorderSide(color: AppTheme.errorRed.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Cancel
              Expanded(
                child: OutlinedButton(
                  onPressed: () => widget.onAction(widget.index, 'cancel-edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.getTextSecondary(context),
                    side: BorderSide(color: AppTheme.borderGray.withOpacity(0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              // Save - Primary action
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  // Pass the preview winner to parent so it gets saved
                  onPressed: () {
                    // First update the winner if it changed
                    if (_previewWinner != null && _previewWinner != widget.match.winner) {
                      widget.onAction(widget.index, 'change-winner');
                    }
                    widget.onAction(widget.index, 'done-edit');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Show confirmation dialog before skipping a finished match
  void _showSkipConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed),
            SizedBox(width: 8),
            Text('Skip Match?'),
          ],
        ),
        content: const Text(
          'This will mark the match as skipped and remove its result from player stats. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onAction(widget.index, 'skip');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('SKIP MATCH'),
          ),
        ],
      ),
    );
  }
}
