import 'package:flutter/material.dart';

/// Universal interactive button with hover and press micro-animations,
/// crisp pixel-art rendering, and state-switching images.
class GameButton extends StatefulWidget {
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

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _isHovered = false;
  bool _isPressed = false;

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
      width: widget.width,
      height: widget.height ?? 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF141C2E).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: const Color(0xFF546082),
          width: 1.5,
        ),
      ),
      child: Icon(
        fallbackIcon,
        color: Colors.white,
        size: ((widget.height ?? 38) * 0.65).clamp(16, 28),
      ),
    );
  }

  Widget _buildImage(String asset) {
    return Image.asset(
      asset,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      filterQuality: widget.filterQuality,
      excludeFromSemantics: widget.semanticLabel != null,
      errorBuilder: (context, error, stackTrace) {
        if (widget.errorBuilder != null) {
          return widget.errorBuilder!(context, error, stackTrace);
        }
        return _defaultErrorPlaceholder(asset);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onTap != null;

    String currentAsset = widget.defaultAsset;
    if (isEnabled && _isPressed && widget.pressedAsset != null) {
      currentAsset = widget.pressedAsset!;
    } else if (isEnabled && _isHovered && widget.hoveredAsset != null) {
      currentAsset = widget.hoveredAsset!;
    }

    final double targetScale = isEnabled
        ? (_isPressed
            ? widget.scaleOnPress
            : (_isHovered ? widget.scaleOnHover : 1.0))
        : 1.0;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: isEnabled ? (_) => setState(() => _isHovered = true) : null,
        onExit: isEnabled
            ? (_) => setState(() {
                  _isHovered = false;
                  _isPressed = false;
                })
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
          onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
          onTapCancel:
              isEnabled ? () => setState(() => _isPressed = false) : null,
          onTap: widget.onTap,
          child: Opacity(
            opacity: isEnabled ? 1.0 : widget.disabledOpacity,
            child: AnimatedScale(
              scale: targetScale,
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOut,
              child: _buildImage(currentAsset),
            ),
          ),
        ),
      ),
    );
  }
}
