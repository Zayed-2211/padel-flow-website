import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Dialog for editing group details (status, date, time)
class GroupEditDialog extends StatefulWidget {
  final Group group;
  final Function(Group) onSave;

  const GroupEditDialog({Key? key, required this.group, required this.onSave})
    : super(key: key);

  @override
  State<GroupEditDialog> createState() => _GroupEditDialogState();
}

class _GroupEditDialogState extends State<GroupEditDialog> {
  late RoundStatus _status;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;
  bool _cascadeToRounds = true;

  @override
  void initState() {
    super.initState();
    _status = widget.group.status;
    _scheduledDate = widget.group.scheduledDate;
    if (widget.group.scheduledTime != null) {
      final parts = widget.group.scheduledTime!.split(':');
      if (parts.length == 2) {
        _scheduledTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundDark,
      title: Text(
        'Edit ${widget.group.groupName}',
        style: const TextStyle(color: AppTheme.textPrimary),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status dropdown
            const Text(
              'Status',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<RoundStatus>(
              value: _status,
              dropdownColor: AppTheme.cardDark,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.cardDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppTheme.borderGray),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items:
                  RoundStatus.values.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Text(
                        _getStatusText(status),
                        style: const TextStyle(color: AppTheme.textPrimary),
                      ),
                    );
                  }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),

            const SizedBox(height: 16),

            // Date picker
            const Text(
              'Date',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderGray),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _scheduledDate != null
                          ? DateFormat('d MMMM yyyy').format(_scheduledDate!)
                          : 'Select date',
                      style: TextStyle(
                        color:
                            _scheduledDate != null
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    if (_scheduledDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        color: AppTheme.textSecondary,
                        onPressed: () {
                          setState(() => _scheduledDate = null);
                        },
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Time picker
            const Text(
              'Time',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderGray),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _scheduledTime != null
                          ? _scheduledTime!.format(context)
                          : 'Select time',
                      style: TextStyle(
                        color:
                            _scheduledTime != null
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    if (_scheduledTime != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        color: AppTheme.textSecondary,
                        onPressed: () {
                          setState(() => _scheduledTime = null);
                        },
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Cascade checkbox
            CheckboxListTile(
              value: _cascadeToRounds,
              onChanged: (value) {
                setState(() => _cascadeToRounds = value ?? true);
              },
              title: const Text(
                'Apply date/time to all rounds',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                'Update all rounds and matches in this group',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              activeColor: AppTheme.primaryTeal,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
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
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryTeal,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }

  String _getStatusText(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return 'TBD';
      case RoundStatus.scheduled:
        return 'Scheduled';
      case RoundStatus.playingNow:
        return 'Playing Now';
      case RoundStatus.finished:
        return 'Finished';
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.cardDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() => _scheduledDate = date);
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _scheduledTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.cardDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time != null) {
      setState(() => _scheduledTime = time);
    }
  }

  void _save() {
    // Format time as HH:mm string
    String? timeString;
    if (_scheduledTime != null) {
      timeString =
          '${_scheduledTime!.hour.toString().padLeft(2, '0')}:'
          '${_scheduledTime!.minute.toString().padLeft(2, '0')}';
    }

    // Auto-set status to scheduled if date AND time are set
    RoundStatus finalStatus = _status;
    if (_scheduledDate != null &&
        timeString != null &&
        _status == RoundStatus.tbd) {
      finalStatus = RoundStatus.scheduled;
    }

    // Create updated group
    Group updatedGroup = widget.group.copyWith(
      status: finalStatus,
      scheduledDate: _scheduledDate,
      scheduledTime: timeString,
    );

    // Cascade date/time to rounds if enabled
    if (_cascadeToRounds && (_scheduledDate != null || timeString != null)) {
      final updatedRounds =
          updatedGroup.rounds.map((round) {
            // Auto-set round status to scheduled if date AND time are set
            RoundStatus roundStatus = round.status;
            if (_scheduledDate != null &&
                timeString != null &&
                roundStatus == RoundStatus.tbd) {
              roundStatus = RoundStatus.scheduled;
            }

            // Update round date/time and status
            final updatedRound = round.copyWith(
              scheduledDate: _scheduledDate,
              scheduledTime: timeString,
              status: roundStatus,
            );

            // Update all matches in the round
            final updatedMatches =
                updatedRound.matches.map((match) {
                  return match.copyWith(
                    scheduledDate: _scheduledDate,
                    scheduledTime: timeString,
                    status:
                        (_scheduledDate != null && timeString != null)
                            ? MatchStatus.scheduled
                            : MatchStatus.tbd,
                  );
                }).toList();

            return updatedRound.copyWith(matches: updatedMatches);
          }).toList();

      updatedGroup = updatedGroup.copyWith(rounds: updatedRounds);
    }

    widget.onSave(updatedGroup);
    Navigator.pop(context);
  }
}
