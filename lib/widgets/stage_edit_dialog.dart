import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Dialog for editing stage details (status, date, time)
class StageEditDialog extends StatefulWidget {
  final Stage stage;
  final int setsPerMatch;
  final GamesFormat gamesFormat;

  const StageEditDialog({
    Key? key,
    required this.stage,
    required this.setsPerMatch,
    required this.gamesFormat,
  }) : super(key: key);

  @override
  State<StageEditDialog> createState() => _StageEditDialogState();
}

class _StageEditDialogState extends State<StageEditDialog> {
  late RoundStatus _status;
  DateTime? _scheduledDate;
  TimeOfDay? _scheduledTime;
  bool _cascadeToMatches = true;

  @override
  void initState() {
    super.initState();
    _status = widget.stage.status;
    _scheduledDate = widget.stage.scheduledDate;
    if (widget.stage.scheduledTime != null) {
      _scheduledTime = _parseTimeString(widget.stage.scheduledTime!);
    }
  }
  
  /// Parse time string to TimeOfDay - handles multiple formats
  TimeOfDay? _parseTimeString(String timeStr) {
    try {
      // Try HH:mm format first (e.g., "14:30")
      if (timeStr.contains(':') && !timeStr.contains(' ')) {
        final parts = timeStr.split(':');
        if (parts.length == 2) {
          return TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );
        }
      }
      
      // Try 12-hour format (e.g., "5:30 PM")
      final amPmParts = timeStr.split(' ');
      if (amPmParts.length == 2) {
        final timeParts = amPmParts[0].split(':');
        if (timeParts.length == 2) {
          int hour = int.parse(timeParts[0]);
          final minute = int.parse(timeParts[1]);
          final isPM = amPmParts[1].toUpperCase() == 'PM';
          
          if (hour == 12) {
            hour = isPM ? 12 : 0;
          } else if (isPM) {
            hour += 12;
          }
          
          return TimeOfDay(hour: hour, minute: minute);
        }
      }
      
      return null;
    } catch (e) {
      return null;
    }
  }
  
  /// Format TimeOfDay to "5:30 PM" AM/PM format
  String _formatTimeToAmPm(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundDark,
      title: Text(
        'Edit ${widget.stage.stageName}',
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
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<RoundStatus>(
              value: _status,
              dropdownColor: AppTheme.surfaceDark,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.surfaceDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              items:
                  RoundStatus.values.map((status) {
                    return DropdownMenuItem(
                      value: status,
                      child: Row(
                        children: [
                          Icon(_getStatusIcon(status), size: 16),
                          const SizedBox(width: 8),
                          Text(_getStatusText(status)),
                        ],
                      ),
                    );
                  }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _status = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Date picker
            const Text(
              'Scheduled Date',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: AppTheme.primaryTeal,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _scheduledDate != null
                          ? DateFormat('MMM dd, yyyy').format(_scheduledDate!)
                          : 'No date set',
                      style: const TextStyle(color: AppTheme.textPrimary),
                    ),
                    const Spacer(),
                    if (_scheduledDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        color: AppTheme.textSecondary,
                        onPressed: () {
                          setState(() {
                            _scheduledDate = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Time picker
            const Text(
              'Scheduled Time',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, color: AppTheme.primaryTeal),
                    const SizedBox(width: 12),
                    Text(
                      _scheduledTime != null
                          ? _scheduledTime!.format(context)
                          : 'No time set',
                      style: const TextStyle(color: AppTheme.textPrimary),
                    ),
                    const Spacer(),
                    if (_scheduledTime != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        color: AppTheme.textSecondary,
                        onPressed: () {
                          setState(() {
                            _scheduledTime = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Cascade checkbox
            CheckboxListTile(
              value: _cascadeToMatches,
              onChanged: (value) {
                setState(() {
                  _cascadeToMatches = value ?? true;
                });
              },
              title: const Text(
                'Apply date & time to all matches',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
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
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryTeal,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.surfaceDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _scheduledDate = picked;
        // Auto-set status to Scheduled if date AND time are set
        if (_scheduledTime != null && _status == RoundStatus.tbd) {
          _status = RoundStatus.scheduled;
        }
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduledTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppTheme.primaryTeal,
              surface: AppTheme.surfaceDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _scheduledTime = picked;
        // Auto-set status to Scheduled if date AND time are set
        if (_scheduledDate != null && _status == RoundStatus.tbd) {
          _status = RoundStatus.scheduled;
        }
      });
    }
  }

  void _save() {
    // Format time as AM/PM string
    String? timeString;
    if (_scheduledTime != null) {
      timeString = _formatTimeToAmPm(_scheduledTime!);
    }
    
    // Create updated matches if cascading
    List<TeamMatch> updatedMatches = widget.stage.matches;

    if (_cascadeToMatches &&
        (_scheduledDate != null || _scheduledTime != null)) {
      updatedMatches =
          widget.stage.matches.map((match) {
            return match.copyWith(
              scheduledDate: _scheduledDate,
              scheduledTime: timeString,
              // Auto-set match status to Scheduled if date AND time are set
              status:
                  (_scheduledDate != null && _scheduledTime != null)
                      ? MatchStatus.scheduled
                      : match.status,
            );
          }).toList();
    }

    final updatedStage = widget.stage.copyWith(
      status: _status,
      scheduledDate: _scheduledDate,
      scheduledTime: timeString,
      matches: updatedMatches,
    );

    Navigator.pop(context, updatedStage);
  }

  IconData _getStatusIcon(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return Icons.help_outline;
      case RoundStatus.scheduled:
        return Icons.schedule;
      case RoundStatus.playingNow:
        return Icons.play_circle_outline;
      case RoundStatus.finished:
        return Icons.check_circle_outline;
    }
  }

  String _getStatusText(RoundStatus status) {
    switch (status) {
      case RoundStatus.tbd:
        return '—';
      case RoundStatus.scheduled:
        return 'Scheduled';
      case RoundStatus.playingNow:
        return 'Playing Now';
      case RoundStatus.finished:
        return 'Finished';
    }
  }
}
