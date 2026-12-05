part of 'classroom_screen.dart';

const _pixelTitle = TextStyle(
  fontFamily: 'Silkscreen',
  fontWeight: FontWeight.bold,
  fontSize: 18,
  height: 1.15,
  color: HudPalette.textPrimary,
);
const _paper = Color(0xFFFFF0CF);
const _ink = Color(0xFF203348);
const _paperBlue = Color(0xFF174F86);
const _labArt = 'assets/background_assets/NetTrace_lab_still.png';
const _boardArt = 'assets/images/cutscenes/corkboard_threads.png';

class _ClassroomTheme extends StatelessWidget {
  const _ClassroomTheme({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const scheme = ColorScheme.dark(
      primary: HudPalette.cyan,
      secondary: HudPalette.amber,
      surface: HudPalette.bgSlotMuted,
    );
    final theme = ThemeData.from(colorScheme: scheme, useMaterial3: true);
    const shape = BeveledRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    );
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: shape,
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: shape,
            side: const BorderSide(color: HudPalette.borderSlate),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: HudPalette.bgSlot,
          border: OutlineInputBorder(),
        ),
      ),
      child: DefaultTextStyle(style: theme.textTheme.bodyMedium!, child: child),
    );
  }
}

class _PanelHeading extends StatelessWidget {
  const _PanelHeading({
    required this.title,
    required this.icon,
    required this.action,
  });
  final String title;
  final PixelIconKind icon;
  final Widget action;

  @override
  Widget build(BuildContext context) => PixelHudPanel(
    fillColor: const Color(0xFF16283A),
    accentColor: HudPalette.amber,
    padding: const EdgeInsets.fromLTRB(14, 3, 4, 3),
    child: Row(
      children: [
        PixelHudIcon(kind: icon, color: HudPalette.amber, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _pixelTitle,
          ),
        ),
        action,
      ],
    ),
  );
}

// A fixed cork pattern keeps the board grain still as players scroll the notices.
class _CorkPainter extends CustomPainter {
  const _CorkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF845B3C),
    );
    final grain = Paint()..isAntiAlias = false;
    for (var y = 0; y < size.height; y += 8) {
      for (var x = 0; x < size.width; x += 12) {
        final hash = (x * 73 + y * 137) ^ (x * y);
        grain.color = (hash % 3 == 0)
            ? const Color(0x3061402F)
            : const Color(0x409C744C);
        canvas.drawRect(
          Rect.fromLTWH(
            x + (hash % 9).toDouble(),
            y + (hash % 7).toDouble(),
            3,
            1,
          ),
          grain,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CorkPainter oldDelegate) => false;
}

class _RoomBanner extends StatelessWidget {
  const _RoomBanner({required this.instructor, required this.child});
  final bool instructor;
  final Widget child;

  @override
  Widget build(BuildContext context) => PixelHudPanel(
    fillColor: const Color(0xFF17283B),
    accentColor: instructor ? HudPalette.cyan : HudPalette.amber,
    padding: const EdgeInsets.all(4),
    child: Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(instructor ? _labArt : _boardArt),
                fit: BoxFit.cover,
                alignment: instructor
                    ? Alignment.centerRight
                    : const Alignment(0, -.45),
              ),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF17283B),
                    Color(0xEC17283B),
                    Color(0x8917283B),
                  ],
                  stops: [0, .45, 1],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    ),
  );
}

class _BoardMessage extends StatelessWidget {
  const _BoardMessage({
    required this.instructor,
    required this.message,
    this.action,
  });
  final bool instructor;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: PixelHudPanel(
          fillColor: const Color(0xFF132337),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 82,
                width: double.infinity,
                child: Image.asset(
                  instructor ? _labArt : _boardArt,
                  fit: BoxFit.cover,
                  alignment: instructor
                      ? Alignment.center
                      : const Alignment(0, -0.35),
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[const SizedBox(height: 6), action!],
            ],
          ),
        ),
      ),
    ),
  );
}

class _TaskNotice extends StatelessWidget {
  const _TaskNotice({
    required this.task,
    required this.instructor,
    required this.onOpen,
  });
  final ClassroomTask task;
  final bool instructor;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final count = task.questions.length;
    final action = instructor ? 'View scores' : 'Open task';
    final accent = instructor ? HudPalette.blue : _paperBlue;
    return GamePressFeedback(
      child: Semantics(
        button: true,
        child: Material(
        elevation: 3,
        shadowColor: Colors.black87,
        color: instructor ? HudPalette.bgSlot : _paper,
        shape: BeveledRectangleBorder(
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(9),
            bottomLeft: Radius.circular(4),
          ),
          side: BorderSide(
            color: instructor
                ? HudPalette.borderSlate
                : const Color(0xFFBE9D69),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: instructor
                      ? const PixelHudIcon(
                          kind: PixelIconKind.notebook,
                          color: HudPalette.cyan,
                          size: 20,
                        )
                      : const Icon(Icons.push_pin, color: _paperBlue, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '$count ${count == 1 ? 'question' : 'questions'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: instructor ? HudPalette.textMuted : _ink,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                action,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: accent,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: accent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
