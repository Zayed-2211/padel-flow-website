import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> submitReport({
    required String type, // 'tournament', 'user', 'chat'
    required String targetId, // tournamentId, userId, etc.
    required String reason,
    String? description,
    String? reportedByUserId,
  }) async {
    try {
      await _firestore.collection('reports').add({
        'type': type,
        'targetId': targetId,
        'reason': reason,
        'description': description,
        'reportedBy': reportedByUserId ?? 'anonymous',
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending', // pending, reviewed, resolved
      });
    } catch (e) {
      throw Exception('Failed to submit report: $e');
    }
  }

  static void showReportDialog(BuildContext context, {
    required String targetId,
    required String type,
    String? reportedByUserId,
  }) {
    final TextEditingController reasonController = TextEditingController();
    final ReportService reportService = ReportService();
    String selectedReason = 'Inappropriate Content';
    final List<String> reasons = [
      'Inappropriate Content',
      'Abusive Behavior',
      'Spam',
      'Other',
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppTheme.getCard(context),
          title: const Text('Report Content', style: AppTheme.titleText),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Why are you reporting this?',
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedReason,
                dropdownColor: AppTheme.getCard(context),
                style: TextStyle(color: AppTheme.getTextPrimary(context)),
                decoration: AppTheme.inputDecoration(hint: 'Reason'),
                items: reasons.map((r) => DropdownMenuItem(
                  value: r,
                  child: Text(r),
                )).toList(),
                onChanged: (v) => setState(() => selectedReason = v!),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: AppTheme.inputDecoration(
                  hint: 'Additional details (optional)',
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: AppTheme.primaryButton(),
              onPressed: () {
                Navigator.pop(context);
                reportService.submitReport(
                  type: type,
                  targetId: targetId,
                  reason: selectedReason,
                  description: reasonController.text,
                  reportedByUserId: reportedByUserId,
                ).then((_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Report submitted. We will review it shortly.'),
                        backgroundColor: AppTheme.successGreen,
                      ),
                    );
                  }
                }).catchError((e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.errorRed),
                    );
                  }
                });
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }
}
