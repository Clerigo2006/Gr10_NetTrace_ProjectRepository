import 'package:flutter/material.dart';

/// Reusable NetTrace branding component with both stacked (auth/setup)
/// and horizontal (menu bar) layout variants.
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
      filterQuality: FilterQuality.medium,
    );

    final Widget wordmark = Image.asset(
      'assets/logo/nettrace_wordmark.png',
      width: wordmarkWidth,
      height: wordmarkHeight,
      filterQuality: FilterQuality.medium,
    );

    if (isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 8),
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
            'Your CCNA path starts here',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ],
    );
  }
}

