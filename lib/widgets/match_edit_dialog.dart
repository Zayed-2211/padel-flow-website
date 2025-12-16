import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/team_tournament_models.dart';
import '../app_theme.dart';

/// Dialog for editing match schedule and status
class MatchEditDialog extends StatefulWidget {
  final TeamMatch match;
  final Function(TeamMatch) onSave;

  const MatchEditDialog({Key? key, required this.match, required this.onSave})
    : super(key: key);

  @override
  State<MatchEditDialog> createState() => _MatchEditDialogState();
}

class _MatchEditDialogState extends State<MatchEditDialog> {
  late MatchStatus _selectedStatus;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.match.status;
    _selectedDate = widget.match.scheduledDate;

    // Parse time from string if available
    if (widget.match.scheduledTime != null) {
      _selectedTime = _parseTimeString(widget.match.scheduledTime!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.backgroundDark,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Edit Match',
            style: const TextStyle(color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.match.teamHome.teamName} vs ${widget.match.teamAway?.teamName ?? "Waiting..."}',
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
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
            DropdownButtonFormField<MatchStatus>(
              value: _selectedStatus,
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
              items: [
                MatchStatus.tbd,
                MatchStatus.scheduled,
                MatchStatus.playingNow,
                MatchStatus.finished,
                MatchStatus.cancelled,
              ].map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Text(
                    status.displayName,
                    style: const TextStyle(color: AppTheme.textPrimary),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStatus = value);
                }
              },
            ),

            const SizedBox(height: 16),

            // Date & Time in a row
            const Text(
              'Schedule',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                // Date picker
                Expanded(
                  flex: 3,
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(8),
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
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedDate != null
                                  ? DateFormat('EEE, d MMM yyyy').format(_selectedDate!)
                                  : 'Date',
                              style: TextStyle(
                                fontSize: 13,
                                color: _selectedDate != null
                                    ? AppTheme.textPrimary
                                    : AppTheme.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Time picker
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(8),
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
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _selectedTime != null
                                ? _formatTimeOfDay(_selectedTime!)
                                : 'Time',
                            style: TextStyle(
                              fontSize: 13,
                              color: _selectedTime != null
                                  ? AppTheme.textPrimary
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
    // Auto-change status from TBD to Scheduled if date and time are set
    MatchStatus finalStatus = _selectedStatus;
    if (_selectedStatus == MatchStatus.tbd &&
        _selectedDate != null &&
        _selectedTime != null) {
      finalStatus = MatchStatus.scheduled;
    }
    // Auto-change status from Scheduled to TBD if date or time are cleared
    else if (_selectedStatus == MatchStatus.scheduled &&
        (_selectedDate == null || _selectedTime == null)) {
      finalStatus = MatchStatus.tbd;
    }

    final updatedMatch = widget.match.copyWith(
      status: finalStatus,
      scheduledDate: _selectedDate,
      scheduledTime:
          _selectedTime != null ? _formatTimeOfDay(_selectedTime!) : null,
    );

    widget.onSave(updatedMatch);
    Navigator.pop(context);
  }
}
