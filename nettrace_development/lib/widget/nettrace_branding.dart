import 'package:flutter/material.dart';

/// Reusable NetTrace branding component with both stacked (auth/setup)
/// and horizontal (menu bar) layout variants, rendered with crisp pixel edges.
class NetTraceBranding extends StatelessWidget {
  const NetTraceBranding.stacked({
    super.key,
    this.iconSize = 110,
    this.wordmarkWidth = 220,
    this.showTagline = true,
  }) : isHorizontal = false,
       iconHeight = null,
       wordmarkHeight = null;

  const NetTraceBranding.horizontal({
    super.key,
    this.iconSize = 46,
    this.wordmarkHeight = 26,
  }) : isHorizontal = true,
       wordmarkWidth = null,
       showTagline = false,
       iconHeight = iconSize;

  final bool isHorizontal;
  final double iconSize;
  final double? iconHeight;
  final double? wordmarkWidth;
  final double? wordmarkHeight;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final Widget icon = Image.asset(
      'assets/logo/nettrace_icon.png',
      width: iconSize,
      height: iconHeight ?? iconSize,
      filterQuality: FilterQuality.none,
    );

    final Widget wordmark = Image.asset(
      'assets/logo/nettrace_wordmark.png',
      width: wordmarkWidth,
      height: wordmarkHeight,
      filterQuality: FilterQuality.none,
    );

    if (isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 10),
          wordmark,
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(height: 12),
        wordmark,
        if (showTagline) ...[
          const SizedBox(height: 10),
          const Text(
            'YOUR CCNA PATH STARTS HERE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFE2E8F0),
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 1.0,
              shadows: [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
