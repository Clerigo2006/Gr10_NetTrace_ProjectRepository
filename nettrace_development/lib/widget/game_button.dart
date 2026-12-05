import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Universal interactive button with hover and press micro-animations,
/// crisp pixel-art rendering, and state-switching images.
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.defaultAsset,
    this.hoveredAsset,
    this.pressedAsset,
    this.onTap,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.filterQuality = FilterQuality.none,
    this.scaleOnHover = 1.02,
    this.scaleOnPress = 0.96,
    this.disabledOpacity = 0.45,
    this.semanticLabel,
    this.errorBuilder,
  });

  /// Default asset shown when idle.
  final String defaultAsset;

  /// Optional asset shown when hovered. If null, defaultAsset remains active.
  final String? hoveredAsset;

  /// Optional asset shown when pressed. If null, defaultAsset remains active.
  final String? pressedAsset;

  /// Click/tap callback. If null, button renders dimmed and disables interaction.
  final VoidCallback? onTap;

  /// Explicit width (optional).
  final double? width;

  /// Explicit height (optional).
  final double? height;

  /// Image fit.
  final BoxFit fit;

  /// Filter quality (`FilterQuality.none` keeps pixel art razor-sharp).
  final FilterQuality filterQuality;

  /// Scale factor applied when hovered.
  final double scaleOnHover;

  /// Scale factor applied when pressed.
  final double scaleOnPress;

  /// Opacity applied when [onTap] is null.
  final double disabledOpacity;

  /// Optional accessibility label.
  final String? semanticLabel;

  /// Optional error builder fallback for missing assets.
  final ImageErrorWidgetBuilder? errorBuilder;

  Widget _defaultErrorPlaceholder(String asset) {
    IconData fallbackIcon = Icons.smart_button;
    if (asset.contains('note')) {
      fallbackIcon = Icons.note_alt_outlined;
    } else if (asset.contains('profile')) {
      fallbackIcon = Icons.person_outline;
    } else if (asset.contains('setting')) {
      fallbackIcon = Icons.settings_outlined;
    }

    return Container(
      width: width,
      height: height ?? 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF141C2E).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF546082), width: 1.5),
      ),
      child: Icon(
        fallbackIcon,
        color: Colors.white,
        size: ((height ?? 38) * 0.65).clamp(16, 28),
      ),
    );
  }

  Widget _buildImage(String asset) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      filterQuality: filterQuality,
      gaplessPlayback: true,
      excludeFromSemantics: semanticLabel != null,
      errorBuilder: (context, error, stackTrace) {
        if (errorBuilder != null) {
          return errorBuilder!(context, error, stackTrace);
        }
        return _defaultErrorPlaceholder(asset);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: GamePressable.builder(
        onTap: onTap,
        hoverScale: scaleOnHover,
        pressScale: scaleOnPress,
        builder: (hovered, pressed) {
          final asset = switch ((hovered, pressed)) {
            (_, true) when pressedAsset != null => pressedAsset!,
            (true, _) when hoveredAsset != null => hoveredAsset!,
            _ => defaultAsset,
          };
          return Opacity(
            opacity: enabled ? 1 : disabledOpacity,
            child: _buildImage(asset),
          );
        },
      ),
    );
  }
}
