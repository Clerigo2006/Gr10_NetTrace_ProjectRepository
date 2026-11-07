import 'package:flutter/material.dart';

/// Universal interactive button with hover and press micro-animations,
/// and support for state-switching images (default, hovered, pressed).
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
    this.scaleOnHover = 1.02,
    this.scaleOnPress = 0.96,
    this.errorBuilder,
  });

  /// Default asset shown when idle.
  final String defaultAsset;

  /// Optional asset shown when hovered. If null, defaultAsset remains active.
  final String? hoveredAsset;

  /// Optional asset shown when pressed. If null, defaultAsset remains active.
  final String? pressedAsset;

  /// Click/tap callback. If null, button does not trigger animations or clicks.
  final VoidCallback? onTap;

  /// Explicit width (optional).
  final double? width;

  /// Explicit height (optional).
  final double? height;

  /// Image fit.
  final BoxFit fit;

  /// Scale factor applied when hovered.
  final double scaleOnHover;

  /// Scale factor applied when pressed.
  final double scaleOnPress;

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
        color: const Color(0xFF1F2937).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.5),
          width: 1,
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

    // Determine the active asset based on interaction state
    String currentAsset = widget.defaultAsset;
    if (_isPressed && widget.pressedAsset != null) {
      currentAsset = widget.pressedAsset!;
    } else if (_isHovered && widget.hoveredAsset != null) {
      currentAsset = widget.hoveredAsset!;
    }

    final double targetScale = isEnabled
        ? (_isPressed
            ? widget.scaleOnPress
            : (_isHovered ? widget.scaleOnHover : 1.0))
        : 1.0;

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: isEnabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: isEnabled
          ? (_) => setState(() {
                _isHovered = false;
                _isPressed = false;
              })
          : null,
      child: GestureDetector(
        onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel:
            isEnabled ? () => setState(() => _isPressed = false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: targetScale,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          child: _buildImage(currentAsset),
        ),
      ),
    );
  }
}
