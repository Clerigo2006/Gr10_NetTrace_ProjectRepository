import 'dart:async';

import 'package:flutter/material.dart';
import 'package:nettrace_development/services/auth_service.dart';
import 'package:nettrace_development/services/player_database_service.dart';
import 'package:nettrace_development/widget/game_pressable.dart';
import 'package:nettrace_development/widget/game_transitions.dart';

/// Formats a remaining suspension duration into a readable live countdown.
String formatSuspensionCountdown(Duration remaining) {
  if (remaining <= Duration.zero) return '00:00:00';
  final days = remaining.inDays;
  final hours = remaining.inHours.remainder(24).toString().padLeft(2, '0');
  final mins = remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
  final secs = remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (days > 0) {
    return '${days}d ${hours}h ${mins}m ${secs}s';
  }
  return '$hours:$mins:$secs';
}

/// Handles immediate auto-logout and displays the ban/suspension reason card
/// whenever an active or signing-in player is restricted by an admin.
class AccountModerationGuard {
  AccountModerationGuard._();

  static final AccountModerationGuard instance = AccountModerationGuard._();

  Future<void> Function() _signOutHandler =
      () => AuthService.instance.signOutOfflineSafe();
  bool _enforcing = false;

  @visibleForTesting
  void configureForTesting({Future<void> Function()? signOutHandler}) {
    if (signOutHandler != null) _signOutHandler = signOutHandler;
  }

  @visibleForTesting
  void resetForTesting() {
    _signOutHandler = () => AuthService.instance.signOutOfflineSafe();
    _enforcing = false;
  }

  Future<void> enforce({
    required AccountRestrictedException restriction,
    required GlobalKey<NavigatorState> navigatorKey,
  }) async {
    if (_enforcing) return;
    _enforcing = true;
    try {
      await _signOutHandler();
      final nav = navigatorKey.currentState;
      if (nav != null) {
        nav.pushNamedAndRemoveUntil('/login', (route) => false);
        if (nav.mounted) {
          showAccountRestrictionOverlay(nav.context, restriction);
        }
      }
    } finally {
      _enforcing = false;
    }
  }
}

Future<void> showAccountRestrictionOverlay(
  BuildContext context,
  AccountRestrictedException restriction,
) {
  return showGameDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (_) => _RestrictionOverlayDialog(restriction: restriction),
  );
}

class _RestrictionOverlayDialog extends StatefulWidget {
  const _RestrictionOverlayDialog({required this.restriction});

  final AccountRestrictedException restriction;

  @override
  State<_RestrictionOverlayDialog> createState() =>
      _RestrictionOverlayDialogState();
}

class _RestrictionOverlayDialogState extends State<_RestrictionOverlayDialog> {
  Timer? _countdownTimer;
  Duration? _remaining;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    if (!widget.restriction.isBanned &&
        widget.restriction.suspendedUntilMs != null &&
        (_remaining ?? Duration.zero) > Duration.zero) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        _syncRemaining();
        if (_remaining == Duration.zero) {
          _countdownTimer?.cancel();
          _countdownTimer = null;
        }
        setState(() {});
      });
    }
  }

  void _syncRemaining() {
    final untilMs = widget.restriction.suspendedUntilMs;
    if (widget.restriction.isBanned || untilMs == null) {
      _remaining = null;
      return;
    }
    final diff = untilMs - DateTime.now().millisecondsSinceEpoch;
    _remaining = diff > 0 ? Duration(milliseconds: diff) : Duration.zero;
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final restriction = widget.restriction;
    final isBan = restriction.isBanned;
    final isExpired = !isBan && _remaining == Duration.zero;
    final accent = isExpired
        ? const Color(0xFF22C55E)
        : (isBan ? const Color(0xFFEF4444) : const Color(0xFFF3A833));
    final title = isExpired
        ? 'SUSPENSION ENDED'
        : (isBan ? 'ACCOUNT BANNED' : 'ACCOUNT SUSPENDED');

    String? untilLabel;
    if (!isBan && restriction.suspendedUntilMs != null) {
      final dt = DateTime.fromMillisecondsSinceEpoch(
        restriction.suspendedUntilMs!,
      ).toLocal();
      final mm = dt.month.toString().padLeft(2, '0');
      final dd = dt.day.toString().padLeft(2, '0');
      final hh = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      untilLabel = '${dt.year}-$mm-$dd $hh:$min';
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1526),
            border: Border.all(color: accent, width: 2),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isExpired
                          ? Icons.check_circle_outline
                          : (isBan ? Icons.block : Icons.gpp_bad_outlined),
                      color: accent,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  isExpired
                      ? 'Your suspension duration has ended. You can sign in again now.'
                      : 'You have been signed out of NetTrace.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!isExpired && _remaining != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A160B),
                      border: Border.all(color: const Color(0xFFF3A833)),
                    ),
                    child: Text(
                      'TIME REMAINING: ${formatSuspensionCountdown(_remaining!)}',
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: Color(0xFFF3A833),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (!isExpired && untilLabel != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Suspended until: $untilLabel',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF131D33),
                    border: Border.all(color: const Color(0xFF2B3B56)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'REASON',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF94A3B8),
                          fontSize: 9,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        restriction.reason,
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: GamePressable(
                    key: const Key('restriction_overlay_ok_btn'),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF152038),
                        border: Border.all(color: accent, width: 1.5),
                      ),
                      child: Text(
                        'OK',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
