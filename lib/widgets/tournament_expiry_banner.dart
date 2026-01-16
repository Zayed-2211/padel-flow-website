import 'dart:async';
import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../config/online_tournament_config.dart';

/// Banner widget that displays tournament expiry countdown
/// Shows warning when less than 6 hours remaining
/// Shows critical warning when less than 1 hour remaining
class TournamentExpiryBanner extends StatefulWidget {
  final DateTime? expiresAt;
  final VoidCallback? onExpired;

  const TournamentExpiryBanner({
    Key? key,
    required this.expiresAt,
    this.onExpired,
  }) : super(key: key);

  @override
  State<TournamentExpiryBanner> createState() => _TournamentExpiryBannerState();
}

class _TournamentExpiryBannerState extends State<TournamentExpiryBanner> {
  Timer? _timer;
  String _remainingTime = '';
  bool _isWarning = false;
  bool _isCritical = false;
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _updateRemainingTime();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(TournamentExpiryBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt != widget.expiresAt) {
      _updateRemainingTime();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      _updateRemainingTime();
    });
  }

  void _updateRemainingTime() {
    if (widget.expiresAt == null) {
      setState(() {
        _remainingTime = '';
        _isWarning = false;
        _isCritical = false;
        _isExpired = false;
      });
      return;
    }

    final isExpired = OnlineTournamentConfig.isExpired(widget.expiresAt);

    if (isExpired && !_isExpired) {
      widget.onExpired?.call();
    }

    setState(() {
      _remainingTime = OnlineTournamentConfig.getFormattedRemainingTime(
        widget.expiresAt,
      );
      _isWarning = OnlineTournamentConfig.shouldShowExpiryWarning(
        widget.expiresAt,
      );
      _isCritical = OnlineTournamentConfig.shouldShowCriticalWarning(
        widget.expiresAt,
      );
      _isExpired = isExpired;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Don't show banner if no expiry or more than 6 hours remaining
    if (widget.expiresAt == null ||
        (!_isWarning && !_isCritical && !_isExpired)) {
      return const SizedBox.shrink();
    }

    Color backgroundColor;
    Color textColor;
    IconData icon;
    String message;

    if (_isExpired) {
      backgroundColor = AppTheme.errorRed;
      textColor = Colors.white;
      icon = Icons.error;
      message = 'Tournament has expired - Online sync disabled';
    } else if (_isCritical) {
      backgroundColor = AppTheme.errorRed;
      textColor = Colors.white;
      icon = Icons.warning;
      message = 'Expires soon! $_remainingTime';
    } else {
      backgroundColor = AppTheme.warningAmber;
      textColor = Colors.black87;
      icon = Icons.access_time;
      message = 'Online access: $_remainingTime';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: backgroundColor,
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!_isExpired)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${OnlineTournamentConfig.validityHours}h limit',
                style: TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small badge showing connection count
class ConnectionCountBadge extends StatelessWidget {
  final int currentConnections;
  final int maxConnections;

  const ConnectionCountBadge({
    Key? key,
    required this.currentConnections,
    required this.maxConnections,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isNearLimit = currentConnections >= maxConnections - 1;
    final isAtLimit = currentConnections >= maxConnections;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color:
            isAtLimit
                ? AppTheme.errorRed
                : isNearLimit
                ? AppTheme.warningAmber
                : AppTheme.getSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isAtLimit
                  ? AppTheme.errorRed
                  : isNearLimit
                  ? AppTheme.warningAmber
                  : AppTheme.borderGray,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.people,
            size: 14,
            color:
                isAtLimit || isNearLimit
                    ? Colors.white
                    : AppTheme.getTextSecondary(context),
          ),
          const SizedBox(width: 4),
          Text(
            '$currentConnections/$maxConnections',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color:
                  isAtLimit || isNearLimit
                      ? Colors.white
                      : AppTheme.getTextPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog shown when connection limit is reached
class ConnectionLimitDialog extends StatelessWidget {
  final int maxConnections;

  const ConnectionLimitDialog({Key? key, required this.maxConnections})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      title: Row(
        children: [
          Icon(Icons.people_outline, color: AppTheme.errorRed),
          const SizedBox(width: 8),
          const Flexible(
            child: Text('Tournament Full', style: AppTheme.titleText),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This tournament has reached its maximum of $maxConnections concurrent viewers.',
            style: TextStyle(color: AppTheme.getTextPrimary(context)),
          ),
          const SizedBox(height: 16),
          Text(
            'Please try again later when someone leaves.',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 13,
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: AppTheme.primaryButton(),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

/// Dialog shown when tournament has expired
class TournamentExpiredDialog extends StatelessWidget {
  const TournamentExpiredDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.getCard(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
      ),
      title: Row(
        children: [
          Icon(Icons.timer_off, color: AppTheme.errorRed),
          const SizedBox(width: 8),
          const Flexible(
            child: Text('Tournament Expired', style: AppTheme.titleText),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This online tournament has exceeded its ${OnlineTournamentConfig.validityHours}-hour validity period.',
            style: TextStyle(color: AppTheme.getTextPrimary(context)),
          ),
          const SizedBox(height: 16),
          Text(
            'Online synchronization has been disabled. You can continue viewing the tournament offline.',
            style: TextStyle(
              color: AppTheme.getTextSecondary(context),
              fontSize: 13,
            ),
          ),
        ],
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: AppTheme.primaryButton(),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
