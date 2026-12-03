import 'package:flutter/material.dart';
import 'package:nettrace_development/widget/cyber_button.dart';

/// Stepped pixel-border text input matching NetTrace sprite colors.
class NetTraceInputField extends StatefulWidget {
  const NetTraceInputField({
    super.key,
    required this.controller,
    required this.hintText,
    this.height = 44,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.errorText,
    this.helperText,
    this.scrollPadding = const EdgeInsets.only(bottom: 72),
  });

  final TextEditingController controller;
  final String hintText;
  final double height;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? helperText;
  final EdgeInsets scrollPadding;

  @override
  State<NetTraceInputField> createState() => _NetTraceInputFieldState();
}

class _NetTraceInputFieldState extends State<NetTraceInputField> {
  late final FocusNode _focusNode;
  bool _isFocused = false;

  static const Color _navyBg = Color(0xFF141C2E);
  static const Color _idleBorder = Color(0xFF546082);
  static const Color _focusBorder = Color(0xFFF3A833);
  static const Color _errorBorder = Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()
      ..addListener(() {
        if (mounted) {
          setState(() => _isFocused = _focusNode.hasFocus);
        }
      });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasError =
        widget.errorText != null && widget.errorText!.isNotEmpty;
    final Color activeBorderColor = hasError
        ? _errorBorder
        : (_isFocused ? _focusBorder : _idleBorder);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CustomPaint(
          painter: PixelChamferPainter(
            fillColor: _navyBg,
            borderColor: activeBorderColor,
            notchSize: 4,
            borderWidth: 2,
          ),
          child: SizedBox(
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Text(
                    '>',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: hasError
                          ? _errorBorder
                          : (_isFocused
                              ? _focusBorder
                              : const Color(0xFF64748B)),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      obscureText: widget.obscureText,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      scrollPadding: widget.scrollPadding,
                      onSubmitted: widget.onSubmitted,
                      onChanged: widget.onChanged,
                      cursorColor: _focusBorder,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: widget.hintText,
                        hintStyle: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            widget.errorText!,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFFF87171),
              fontSize: 10,
            ),
          ),
        ] else if (widget.helperText != null) ...[
          const SizedBox(height: 5),
          Text(
            widget.helperText!,
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
        ],
      ],
    );
  }
}
