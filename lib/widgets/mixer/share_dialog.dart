import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app_theme.dart';

class MixerShareDialog extends StatefulWidget {
  final String gameCode;
  final Map<String, dynamic>? accessSettings;

  const MixerShareDialog({
    Key? key,
    required this.gameCode,
    this.accessSettings,
  }) : super(key: key);

  @override
  State<MixerShareDialog> createState() => _MixerShareDialogState();
}

class _MixerShareDialogState extends State<MixerShareDialog> {
  bool _isPasswordVisible = false;

  String _getAccessModeText() {
    if (widget.accessSettings == null) return 'Loading...';

    final allowViewers =
        widget.accessSettings!['allowViewers'] as bool? ?? false;
    final allowEditors =
        widget.accessSettings!['allowEditors'] as bool? ?? false;

    if (allowViewers && allowEditors) {
      return 'Mix (Viewers & Editors)';
    } else if (allowEditors) {
      return 'Editors Only';
    } else if (allowViewers) {
      return 'Viewers Only';
    }
    return 'Unknown';
  }

  IconData _getAccessIcon() {
    if (widget.accessSettings == null) return Icons.help_outline;

    final allowViewers =
        widget.accessSettings!['allowViewers'] as bool? ?? false;
    final allowEditors =
        widget.accessSettings!['allowEditors'] as bool? ?? false;

    if (allowViewers && allowEditors) {
      return Icons.people;
    } else if (allowEditors) {
      return Icons.edit;
    } else if (allowViewers) {
      return Icons.visibility;
    }
    return Icons.help_outline;
  }

  @override
  Widget build(BuildContext context) {
    final editorPassword = widget.accessSettings?['editorPassword'] as String?;
    final hasPassword = editorPassword != null && editorPassword.isNotEmpty;

    return AlertDialog(
      backgroundColor: AppTheme.getCard(context),
      title: const Row(
        children: [
          Icon(Icons.share, color: AppTheme.primaryTeal),
          SizedBox(width: 8),
          Text('Share Tournament', style: AppTheme.titleText),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Share this code with other players to let them join:',
            style: TextStyle(color: AppTheme.getTextPrimary(context)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingLarge),

          // Game Code Display
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingLarge),
            decoration: BoxDecoration(
              color: AppTheme.getSurface(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.primaryTeal, width: 2),
            ),
            child: Text(
              widget.gameCode,
              style: AppTheme.heroText.copyWith(
                color: AppTheme.primaryTeal,
                letterSpacing: AppTheme.spacingSmall,
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingLarge),

          // Access Mode Display
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMedium),
            decoration: BoxDecoration(
              color: AppTheme.getSurface(context),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              border: Border.all(color: AppTheme.borderGray),
            ),
            child: Row(
              children: [
                Icon(_getAccessIcon(), color: AppTheme.primaryTeal, size: 20),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Access Mode', style: AppTheme.labelText),
                      Text(
                        _getAccessModeText(),
                        style: AppTheme.bodyText.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Editor Password Display (if exists)
          if (hasPassword) ...[
            const SizedBox(height: AppTheme.spacingMedium),
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                border: Border.all(color: AppTheme.warningAmber),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock,
                    color: AppTheme.warningAmber,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingSmall),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Editor Password',
                          style: AppTheme.labelText,
                        ),
                        Text(
                          _isPasswordVisible ? editorPassword : '••••••••',
                          style: AppTheme.bodyText.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppTheme.warningAmber,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                    tooltip:
                        _isPasswordVisible ? 'Hide password' : 'Show password',
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppTheme.spacingLarge),

          // Copy Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: widget.gameCode));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Game code ${widget.gameCode} copied!'),
                    backgroundColor: AppTheme.successGreen,
                    duration: const Duration(seconds: 2),
                  ),
                );
                Navigator.pop(context);
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy Code'),
              style: AppTheme.primaryButton(),
            ),
          ),
        ],
      ),
    );
  }
}
