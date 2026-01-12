import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Dialog for editing round schedule and status
class RoundEditDialog extends StatefulWidget {
  final Round round;
  final Function(Round) onSave;

  const RoundEditDialog({Key? key, required this.round, required this.onSave})
    : super(key: key);

  @override
  State<RoundEditDialog> createState() => _RoundEditDialogState();
}

class _RoundEditDialogState extends State<RoundEditDialog> {
  late RoundStatus _selectedStatus;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.round.status;
    _selectedDate = widget.round.scheduledDate;

    // Parse time from string if available
    if (widget.round.scheduledTime != null) {
      _selectedTime = _parseTimeString(widget.round.scheduledTime!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.cardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            Text(
              'Edit ${widget.round.roundName}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 24),

            // Status Dropdown
            const Text(
              'Status',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.borderGray),
                borderRadius: BorderRadius.circular(6),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<RoundStatus>(
                  value: _selectedStatus,
                  isExpanded: true,
                  items:
                      RoundStatus.values.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(
                            status.displayName,
                            style: TextStyle(
                              color: AppTheme.getTextPrimary(context),
                            ),
                          ),
                        );
                      }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedStatus = value;
                      });
                    }
                  },
                  dropdownColor: AppTheme.surfaceDark,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Date Picker
            const Text(
              'Date',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.borderGray),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedDate != null
                          ? DateFormat('d MMM').format(_selectedDate!)
                          : 'Select Date',
                      style: TextStyle(
                        color:
                            _selectedDate != null
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                      ),
                    ),
                    const Icon(
                      Icons.calendar_today,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Time Picker
            const Text(
              'Time',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickTime,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.borderGray),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedTime != null
                          ? _formatTimeOfDay(_selectedTime!)
                          : 'Select Time',
                      style: TextStyle(
                        color:
                            _selectedTime != null
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                      ),
                    ),
                    const Icon(
                      Icons.access_time,
                      color: AppTheme.primaryTeal,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Pick date
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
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
        _selectedDate = picked;
      });
    }
  }

  /// Pick time
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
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
        _selectedTime = picked;
      });
    }
  }

  /// Format TimeOfDay to "5:30 AM" format
  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  /// Parse time string "5:30 AM" to TimeOfDay
  TimeOfDay? _parseTimeString(String timeStr) {
    try {
      final parts = timeStr.split(' ');
      if (parts.length != 2) return null;

      final timeParts = parts[0].split(':');
      if (timeParts.length != 2) return null;

      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final isPM = parts[1].toUpperCase() == 'PM';

      if (hour == 12) {
        hour = isPM ? 12 : 0;
      } else if (isPM) {
        hour += 12;
      }

      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      return null;
    }
  }

  /// Save changes
  void _save() {
    // Update all matches in the round with the new date/time
    final timeString =
        _selectedTime != null ? _formatTimeOfDay(_selectedTime!) : null;
    final updatedMatches =
        widget.round.matches.map((match) {
          // PROTECT finished/completed matches - never change their status
          if (match.status.isDone) {
            // Only update date/time, not status
            return match.copyWith(
              scheduledDate: _selectedDate,
              scheduledTime: timeString,
            );
          }

          // Auto-update match status based on date/time for non-finished matches
          MatchStatus matchStatus = match.status;

          // If date AND time are set, change TBD to Scheduled
          if (_selectedDate != null && timeString != null) {
            if (matchStatus == MatchStatus.tbd) {
              matchStatus = MatchStatus.scheduled;
            }
          }
          // If date or time are cleared, change Scheduled to TBD
          else if (_selectedDate == null || timeString == null) {
            if (matchStatus == MatchStatus.scheduled) {
              matchStatus = MatchStatus.tbd;
            }
          }

          return match.copyWith(
            scheduledDate: _selectedDate,
            scheduledTime: timeString,
            status: matchStatus,
          );
        }).toList();

    // Auto-determine round status: if date/time is set, status should be at least "scheduled"
    RoundStatus finalStatus = _selectedStatus;
    if (_selectedDate != null && timeString != null) {
      if (finalStatus == RoundStatus.tbd) {
        finalStatus = RoundStatus.scheduled;
      }
    }

    // Check if all matches are finished
    final allFinished = updatedMatches.every(
      (m) =>
          m.status == MatchStatus.finished ||
          m.status == MatchStatus.completed ||
          m.status == MatchStatus.cancelled,
    );

    if (allFinished && updatedMatches.isNotEmpty) {
      finalStatus = RoundStatus.finished;
    }

    final updatedRound = widget.round.copyWith(
      status: finalStatus,
      scheduledDate: _selectedDate,
      scheduledTime: timeString,
      matches: updatedMatches,
    );

    widget.onSave(updatedRound);
    Navigator.pop(context);
  }
}
