import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:nettrace_development/services/game_audio_service.dart';

import 'package:flutter/material.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campaign_rack_workbench.dart';
import 'package:nettrace_development/campaign/hud_pixel_widgets.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/cyber_button.dart';
import 'package:nettrace_development/widget/game_transitions.dart';
import 'package:nettrace_development/widget/game_pressable.dart';

/// Displays campaign dialogue over the world or a scene backdrop.
/// Returns the label of the final selected terminal choice, if any.
Future<String?> showCampaignDialogueModal({
  required BuildContext context,
  required List<DialoguePage> pages,
  Offset? Function(String? spriteId)? anchorForSpeaker,
  String? defaultSpeakerId,
  Iterable<String> instructionTargets = const [],
  bool requireChoice = false,
  String? sceneAsset,
}) {
  if (pages.isEmpty) return Future<String?>.value(null);
  return showGameOverlay<String?>(
    context: context,
    barrierLabel: 'Dialogue',
    builder: (_) {
      final dialogue = PopScope<String?>(
        canPop: !requireChoice,
        child: _CampaignDialogueBubbleOverlay(
          pages: pages,
          anchorForSpeaker: anchorForSpeaker,
          defaultSpeakerId: defaultSpeakerId,
          instructionTargets: instructionTargets,
          centered: sceneAsset != null,
        ),
      );
      if (sceneAsset == null) return dialogue;
      return Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: HudPalette.bgSlot,
            child: Image.asset(
              sceneAsset,
              key: const Key('dialogue_scene_backdrop'),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              color: const Color(0x400B1220),
              colorBlendMode: BlendMode.srcOver,
              excludeFromSemantics: true,
            ),
          ),
          dialogue,
        ],
      );
    },
  );
}

class _CampaignDialogueBubbleOverlay extends StatefulWidget {
  const _CampaignDialogueBubbleOverlay({
    required this.pages,
    this.anchorForSpeaker,
    this.defaultSpeakerId,
    required this.instructionTargets,
    required this.centered,
  });

  final List<DialoguePage> pages;
  final Offset? Function(String? spriteId)? anchorForSpeaker;
  final String? defaultSpeakerId;
  final Iterable<String> instructionTargets;
  final bool centered;

  @override
  State<_CampaignDialogueBubbleOverlay> createState() =>
      _CampaignDialogueBubbleOverlayState();
}

class _CampaignDialogueBubbleOverlayState
    extends State<_CampaignDialogueBubbleOverlay> {
  int _index = 0;
  int _dialogueVisit = 0;
  int _completedVisit = -1;
  List<DialoguePage>? _branchPages;
  int _branchIndex = 0;
  bool _returnToHubAfterBranch = false;
  final Set<String> _askedChoices = <String>{};
  final Map<DialoguePage, List<DialogueChoice>> _quizOrders = {};
  GlossaryEntry? _selectedGlossary;
  String? _lastAdvanceChoiceLabel;
  GlobalKey<_DialogueTypewriterState> _typewriterKey =
      GlobalKey<_DialogueTypewriterState>();

  void _beginDialogueVisit() {
    _dialogueVisit++;
    _typewriterKey = GlobalKey<_DialogueTypewriterState>();
  }

  void _markTextComplete(int visit) {
    if (!mounted || visit != _dialogueVisit || _completedVisit == visit) return;
    setState(() => _completedVisit = visit);
  }

  void _revealOrAdvance() {
    if (_completedVisit != _dialogueVisit) {
      final visit = _dialogueVisit;
      _typewriterKey.currentState?.finish();
      _markTextComplete(visit);
      return;
    }
    _next();
  }

  void _next() {
    if (_branchPages != null) {
      if (_branchIndex + 1 < _branchPages!.length) {
        setState(() {
          _branchIndex++;
          _beginDialogueVisit();
          _selectedGlossary = null;
        });
        return;
      }
      if (_returnToHubAfterBranch) {
        setState(() {
          _branchPages = null;
          _branchIndex = 0;
          _returnToHubAfterBranch = false;
          _beginDialogueVisit();
          _selectedGlossary = null;
        });
        return;
      }
      _branchPages = null;
      _branchIndex = 0;
      _returnToHubAfterBranch = false;
    }
    if (_index + 1 < widget.pages.length) {
      setState(() {
        _index++;
        _beginDialogueVisit();
        _selectedGlossary = null;
      });
    } else {
      Navigator.of(context).pop<String?>(_lastAdvanceChoiceLabel);
    }
  }

  void _selectChoice(DialoguePage page, DialogueChoice choice) {
    if (page.isQuiz) {
      (choice.advancesAfter ? GameSfx.correct : GameSfx.retry).play();
    }
    _selectedGlossary = null;
    if (page.isQuiz && !choice.advancesAfter) {
      setState(() {
        _branchPages = [
          DialoguePage(
            speakerName: page.speakerName,
            speakerRole: page.speakerRole,
            portraitAsset: page.portraitAsset,
            text: 'Try another answer.',
            isQuiz: true,
          ),
        ];
        _branchIndex = 0;
        _returnToHubAfterBranch = true;
        _beginDialogueVisit();
      });
      return;
    }
    if (choice.isQuestion) {
      _askedChoices.add(choice.label);
    } else if (choice.advancesAfter) {
      _lastAdvanceChoiceLabel = choice.label;
    }
    if (choice.responsePages.isNotEmpty) {
      setState(() {
        _branchPages = choice.responsePages;
        _branchIndex = 0;
        _returnToHubAfterBranch = !choice.advancesAfter;
        _beginDialogueVisit();
      });
      return;
    }
    if (choice.advancesAfter) {
      if (_index + 1 < widget.pages.length) {
        setState(() {
          _index++;
          _beginDialogueVisit();
        });
      } else {
        Navigator.of(context).pop<String?>(_lastAdvanceChoiceLabel);
      }
    }
  }

  List<GlossaryEntry> _matchingTerms(String text) {
    final lower = text.toLowerCase();
    final matches = <GlossaryEntry>[];
    for (final entry in CampaignStoryData.campaignGlossary) {
      if (lower.contains(entry.term.toLowerCase())) {
        matches.add(entry);
        if (matches.length >= 4) break;
      }
    }
    return matches;
  }

  String? _speakerIdForPage(DialoguePage page) {
    final file = page.portraitAsset.split('/').last;
    if (file.endsWith('.png')) {
      return file.substring(0, file.length - 4);
    }
    return widget.defaultSpeakerId;
  }

  Widget _buildChoiceStack(DialoguePage page) {
    final isQuiz = page.isQuiz;
    final choices = isQuiz
        ? _quizOrders.putIfAbsent(page, () => [...page.choices]..shuffle())
        : page.choices;
    const quizLetters = ['A', 'B', 'C', 'D'];
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(choices.length, (i) {
          final choice = choices[i];
          final asked = !isQuiz && _askedChoices.contains(choice.label);
          final Color accent = isQuiz
              ? HudPalette.borderSlate
              : (choice.isQuestion
                    ? (asked ? const Color(0xFF64748B) : HudPalette.cyan)
                    : HudPalette.amber);
          final String marker = isQuiz
              ? '${i < quizLetters.length ? quizLetters[i] : i + 1}.'
              : (asked ? '[OK]' : (choice.isQuestion ? '◇' : '◆'));
          return Padding(
            padding: EdgeInsets.only(bottom: i + 1 < choices.length ? 6 : 0),
            child: GameEntrance(
              key: ValueKey(choice.label),
              from: const Offset(0, 9),
              order: i,
              scale: 1,
              child: GamePressable(
                key: Key('dialogue_choice_$i'),
                onTap: () => _selectChoice(page, choice),
                child: Container(
                  decoration: BoxDecoration(
                    color: HudPalette.bgDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accent.withValues(alpha: asked ? 0.45 : 0.9),
                      width: 1.4,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: accent, width: 3.5),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Text(
                            marker,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: accent,
                              fontSize: asked ? 7.5 : 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isQuiz
                                  ? _plainQuizText(choice.label)
                                  : choice.label,
                              style: TextStyle(
                                color: asked
                                    ? const Color(0xFF94A3B8)
                                    : Colors.white,
                                fontSize: 11.5,
                                height: 1.25,
                                fontWeight: isQuiz || choice.isQuestion
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  String _plainQuizText(String text) =>
      text.replaceAll('`', '').replaceAll('**', '');

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final bool inBranch = _branchPages != null;
    final DialoguePage page = inBranch
        ? _branchPages![_branchIndex]
        : widget.pages[_index];
    final bool hasChoices = !inBranch && page.choices.isNotEmpty;
    final bool showingChoices = hasChoices && _completedVisit == _dialogueVisit;
    final bool isWide = screen.width >= 600.0 && !widget.centered;
    final bool sideChoiceDock = hasChoices && isWide;
    final example = page.isQuiz ? null : page.exampleCard;
    final bool showSideExample = example != null && !sideChoiceDock && isWide;
    final bool isLast = inBranch
        ? (!_returnToHubAfterBranch &&
              _branchIndex == _branchPages!.length - 1 &&
              _index == widget.pages.length - 1)
        : _index == widget.pages.length - 1;
    final glossaryMatches = page.isQuiz
        ? const <GlossaryEntry>[]
        : _matchingTerms(page.text);
    final choicePrompt = page.isQuiz
        ? 'CHOOSE AN ANSWER'
        : page.choices.any((choice) => choice.isQuestion)
        ? 'CHOOSE WHAT TO ASK'
        : 'CHOOSE AN OPTION';
    const dialogueStyle = TextStyle(
      color: Color(0xFF0F172A),
      fontSize: 12.5,
      height: 1.32,
      fontWeight: FontWeight.w500,
    );

    final speakerId = _speakerIdForPage(page);
    final rawAnchor = widget.centered
        ? null
        : widget.anchorForSpeaker?.call(speakerId) ??
              widget.anchorForSpeaker?.call(widget.defaultSpeakerId);
    final Offset? anchor = rawAnchor != null
        ? Offset(
            rawAnchor.dx + media.padding.left,
            rawAnchor.dy + media.padding.top,
          )
        : null;

    final double choiceW = math.min(screen.width * 0.40, 290.0);
    final double safeLeft = media.padding.left + 14.0;
    final double rightReserve = (sideChoiceDock || showSideExample)
        ? (choiceW + media.padding.right + 26.0)
        : (media.padding.right + 14.0);
    final double bubbleW = math.max(
      220.0,
      math.min(screen.width - safeLeft - rightReserve, 430.0),
    );
    final double maxLeft = math.max(
      safeLeft,
      screen.width - rightReserve - bubbleW,
    );

    final double safeTop = media.padding.top + 8.0;
    final double safeBottom = media.padding.bottom + 12.0;
    final bool hasAnchor = anchor != null;
    final bool placeBelow = anchor != null && anchor.dy < 178.0;
    final double? topPos = (hasAnchor && placeBelow)
        ? (anchor.dy + 72.0).clamp(
            safeTop,
            math.max(safeTop, screen.height - safeBottom - 190.0),
          )
        : null;
    final double? bottomPos = topPos == null
        ? (hasAnchor
              ? (screen.height - anchor.dy + 2.0).clamp(
                  safeBottom,
                  math.max(safeBottom, screen.height - safeTop - 160.0),
                )
              : (media.padding.bottom + 18.0))
        : null;
    final double maxBubbleBodyH = topPos != null
        ? math.max(68.0, screen.height - topPos - safeBottom - 96.0)
        : math.max(
            68.0,
            math.min(
              (screen.height * 0.44).clamp(115.0, 210.0),
              screen.height - safeTop - (bottomPos ?? safeBottom) - 96.0,
            ),
          );
    final double left = hasAnchor
        ? (anchor.dx - bubbleW * 0.5).clamp(safeLeft, maxLeft)
        : ((screen.width - rightReserve - safeLeft - bubbleW) * 0.5 + safeLeft)
              .clamp(safeLeft, maxLeft);
    final double tailX = hasAnchor
        ? (anchor.dx - left).clamp(28.0, bubbleW - 28.0)
        : bubbleW * 0.5;

    final Widget bubbleCard = GameEntrance(
      from: const Offset(0, 10),
      scale: 1,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasAnchor && placeBelow)
              SizedBox(
                height: 11,
                width: bubbleW,
                child: CustomPaint(
                  painter: _SpeechTailPainter(tailX: tailX, pointUp: true),
                ),
              ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Pearl rounded dialogue bubble (tap anywhere when not choosing to proceed)
                GestureDetector(
                  key: const Key('dialogue_bubble_tap_area'),
                  behavior: HitTestBehavior.opaque,
                  onTap: showingChoices ? null : _revealOrAdvance,
                  child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xF5F2F6FC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF1E293B),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: maxBubbleBodyH,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0F172A),
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: const Color(0xFF1E293B),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.asset(
                                          page.portraitAsset,
                                          fit: BoxFit.cover,
                                          filterQuality: FilterQuality.none,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            page.speakerRole,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: 'Silkscreen',
                                              color: Color(0xFF0284C7),
                                              fontSize: 7.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          GameContentTransition(
                                            selection: _dialogueVisit,
                                            child: _DialogueTypewriter(
                                              key: _typewriterKey,
                                              visit: _dialogueVisit,
                                              text: page.isQuiz
                                                  ? _plainQuizText(page.text)
                                                  : page.text,
                                              isQuiz: page.isQuiz,
                                              style: dialogueStyle,
                                              targets:
                                                  widget.instructionTargets,
                                              onComplete: _markTextComplete,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (glossaryMatches.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 5,
                                    runSpacing: 4,
                                    children: glossaryMatches.map((entry) {
                                      final selected =
                                          _selectedGlossary?.term == entry.term;
                                      return GamePressable(
                                        onTap: () => setState(() {
                                          _selectedGlossary = selected
                                              ? null
                                              : entry;
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? const Color(0xFF0F172A)
                                                : const Color(0xFFE2E8F0),
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? HudPalette.amber
                                                  : const Color(0xFF0284C7),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            '? ${entry.term.toUpperCase()}',
                                            style: TextStyle(
                                              fontFamily: 'Silkscreen',
                                              color: selected
                                                  ? HudPalette.amber
                                                  : const Color(0xFF0F172A),
                                              fontSize: 7,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                                if (_selectedGlossary != null) ...[
                                  const SizedBox(height: 7),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F172A),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: HudPalette.cyan,
                                        width: 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_selectedGlossary!.term.toUpperCase()} (${_selectedGlossary!.actTag})',
                                          style: const TextStyle(
                                            fontFamily: 'Silkscreen',
                                            color: HudPalette.cyan,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Campus picture: ${_selectedGlossary!.analogy}',
                                          style: const TextStyle(
                                            color: HudPalette.amber,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _selectedGlossary!.definition,
                                          style: const TextStyle(
                                            color: Color(0xFFCBD5E1),
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              showingChoices
                                  ? choicePrompt
                                  : (inBranch
                                        ? '${_branchIndex + 1}/${_branchPages!.length}'
                                        : '${_index + 1}/${widget.pages.length}'),
                              style: const TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Color(0xFF475569),
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!hasChoices)
                                  _BubbleActionButton(
                                    label: _completedVisit != _dialogueVisit
                                        ? 'SHOW ALL'
                                        : (inBranch &&
                                                _returnToHubAfterBranch &&
                                                _branchIndex ==
                                                    _branchPages!.length - 1)
                                            ? 'BACK TO CHOICES'
                                            : (isLast ? 'CONTINUE' : 'NEXT'),
                                    isPrimary: true,
                                    onTap: _revealOrAdvance,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Perched top-left speaker name tab
                Positioned(
                  top: 0,
                  left: 12,
                  right: 12,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: const Color(0xFF1E293B),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        page.speakerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFFF3A833),
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (hasAnchor && !placeBelow)
              SizedBox(
                height: 11,
                width: bubbleW,
                child: CustomPaint(
                  painter: _SpeechTailPainter(tailX: tailX, pointUp: false),
                ),
              ),
          ],
        ),
      ),
    );

    final Widget dockedContent =
        ((showingChoices && !sideChoiceDock) ||
            (example != null && !showSideExample))
        ? ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max(
                180.0,
                screen.height - media.padding.top - media.padding.bottom - 24.0,
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (example != null && !showSideExample) ...[
                    _VisualExampleCard(card: example),
                    const SizedBox(height: 8),
                  ],
                  bubbleCard,
                  if (showingChoices && !sideChoiceDock) ...[
                    const SizedBox(height: 8),
                    _buildChoiceStack(page),
                  ],
                ],
              ),
            ),
          )
        : bubbleCard;

    if (widget.centered) {
      return SafeArea(
        minimum: const EdgeInsets.all(14),
        child: Center(
          child: SizedBox(width: bubbleW, child: dockedContent),
        ),
      );
    }

    return Stack(
      children: [
        if (topPos != null)
          Positioned(
            left: left,
            top: topPos,
            width: bubbleW,
            child: dockedContent,
          )
        else
          Positioned(
            left: left,
            bottom: bottomPos!,
            width: bubbleW,
            child: dockedContent,
          ),
        if (showSideExample)
          Positioned(
            right: media.padding.right + 16.0,
            bottom: media.padding.bottom + 18.0,
            width: choiceW,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  160.0,
                  screen.height -
                      media.padding.top -
                      media.padding.bottom -
                      36.0,
                ),
              ),
              child: SingleChildScrollView(
                child: _VisualExampleCard(card: example),
              ),
            ),
          ),
        if (showingChoices && sideChoiceDock)
          Positioned(
            right: media.padding.right + 16.0,
            bottom: media.padding.bottom + 18.0,
            width: choiceW,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(
                  140.0,
                  screen.height -
                      media.padding.top -
                      media.padding.bottom -
                      32.0,
                ),
              ),
              child: SingleChildScrollView(child: _buildChoiceStack(page)),
            ),
          ),
      ],
    );
  }
}

class _DialogueTypewriter extends StatefulWidget {
  const _DialogueTypewriter({
    super.key,
    required this.visit,
    required this.text,
    required this.isQuiz,
    required this.style,
    required this.targets,
    required this.onComplete,
  });

  final int visit;
  final String text;
  final bool isQuiz;
  final TextStyle style;
  final Iterable<String> targets;
  final ValueChanged<int> onComplete;

  @override
  State<_DialogueTypewriter> createState() => _DialogueTypewriterState();
}

class _DialogueTypewriterState extends State<_DialogueTypewriter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<int> _characters;
  bool _started = false;
  bool _notifiedComplete = false;

  @override
  void initState() {
    super.initState();
    _characters = widget.text.runes.toList();
    _controller = AnimationController(vsync: this)
      ..addStatusListener(_handleStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = reduceMotion
        ? Duration.zero
        : Duration(milliseconds: math.max(1, _characters.length * 30));
    _controller.forward();
  }

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _notifiedComplete) return;
    _notifiedComplete = true;
    widget.onComplete(widget.visit);
  }

  void finish() {
    if (_controller.status == AnimationStatus.completed) return;
    _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final visibleCount = (_controller.value * _characters.length)
                .floor();
            final visibleText = String.fromCharCodes(
              _characters.take(visibleCount),
            );
            if (widget.isQuiz) {
              return Text(visibleText, style: widget.style);
            }
            return CampaignInstructionText(
              visibleText,
              style: widget.style,
              targets: widget.targets,
              accent: const Color(0xFF1D4ED8),
            );
          },
        ),
      ),
    );
  }
}

class _BubbleActionButton extends StatelessWidget {
  const _BubbleActionButton({
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        height: 26,
        padding: EdgeInsets.symmetric(horizontal: isPrimary ? 12 : 9),
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isPrimary ? HudPalette.amber : const Color(0xFF64748B),
            width: 1.2,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: isPrimary ? HudPalette.amber : const Color(0xFF1E293B),
              fontSize: 8,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter({required this.tailX, required this.pointUp});

  final double tailX;
  final bool pointUp;

  @override
  void paint(Canvas canvas, Size size) {
    final Path fillPath = Path();
    final Path strokePath = Path();
    if (pointUp) {
      fillPath
        ..moveTo(tailX - 9, size.height + 1)
        ..lineTo(tailX, 0)
        ..lineTo(tailX + 9, size.height + 1)
        ..close();
      strokePath
        ..moveTo(tailX - 9, size.height)
        ..lineTo(tailX, 0)
        ..lineTo(tailX + 9, size.height);
    } else {
      fillPath
        ..moveTo(tailX - 9, -1)
        ..lineTo(tailX, size.height)
        ..lineTo(tailX + 9, -1)
        ..close();
      strokePath
        ..moveTo(tailX - 9, 0)
        ..lineTo(tailX, size.height)
        ..lineTo(tailX + 9, 0);
    }
    canvas.drawPath(fillPath, Paint()..color = const Color(0xF5F2F6FC));
    canvas.drawPath(
      strokePath,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechTailPainter oldDelegate) =>
      oldDelegate.tailX != tailX || oldDelegate.pointUp != pointUp;
}

/// Opens the Cisco Packet Tracer Rack Workbench (`rackId != null`) or Field Guide (`rackId == null`).
Future<List<DialoguePage>?> showRackWorkbenchModal({
  required BuildContext context,
  required OroquietaCampaignController controller,
  String? rackId,
}) {
  if (rackId != null) {
    return Navigator.of(context).push<List<DialoguePage>?>(
      MaterialPageRoute<List<DialoguePage>?>(
        builder: (_) =>
            CampaignRackWorkbenchScreen(controller: controller, rackId: rackId),
      ),
    );
  }
  return showGameDialog<List<DialoguePage>?>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (_) => _FieldGuideDialog(controller: controller),
  );
}

enum _GuideTab { checklist, fieldLabs, ghostClues, glossary }

class _FieldGuideDialog extends StatefulWidget {
  const _FieldGuideDialog({required this.controller});

  final OroquietaCampaignController controller;

  @override
  State<_FieldGuideDialog> createState() => _FieldGuideDialogState();
}

class _FieldGuideDialogState extends State<_FieldGuideDialog> {
  _GuideTab _activeTab = _GuideTab.checklist;
  int _hintTier = 0; // 0=OFF, 1=Concept, 2=Target, 3=CLI syntax
  String? _actionFeedback;

  void _cycleHintTier() {
    setState(() => _hintTier = (_hintTier + 1) % 4);
  }

  String get _hintLabel {
    switch (_hintTier) {
      case 1:
        return 'PING HINT: CONCEPT (1/3)';
      case 2:
        return 'PING HINT: TARGET (2/3)';
      case 3:
        return 'PING HINT: CLI (3/3)';
      default:
        return 'ASK PING (HINTS)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.of(context).size;
    final c = widget.controller;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: (screen.height - 20).clamp(260.0, 470.0),
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([c, c.topology]),
          builder: (context, _) {
            final steps = c.currentChapterSteps();
            final cluesFound = c.discoveredGhostClues.length;

            return CustomPaint(
              painter: const PixelChamferPainter(
                fillColor: HudPalette.bgDark,
                borderColor: HudPalette.borderSlate,
                notchSize: 5,
                borderWidth: 1.5,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Title + Tab Bar + Close
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'FIELD GUIDE & EVIDENCE LOG',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Color(0xFFF3A833),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        GamePressable(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: HudPalette.bgSlot,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: HudPalette.borderSlate,
                                width: 1.3,
                              ),
                            ),
                            child: const Text(
                              'X',
                              style: TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _GuideTabChip(
                            label: 'CHECKLIST',
                            active: _activeTab == _GuideTab.checklist,
                            onTap: () => setState(
                              () => _activeTab = _GuideTab.checklist,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _GuideTabChip(
                            label:
                                'FIELD LABS (${c.completedFieldLabs.length}/${BeginnerFieldLabSpec.allLabs.length})',
                            active: _activeTab == _GuideTab.fieldLabs,
                            onTap: () => setState(
                              () => _activeTab = _GuideTab.fieldLabs,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _GuideTabChip(
                            label: 'GHOST CLUES ($cluesFound/5)',
                            active: _activeTab == _GuideTab.ghostClues,
                            onTap: () => setState(
                              () => _activeTab = _GuideTab.ghostClues,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _GuideTabChip(
                            label: 'GLOSSARY',
                            active: _activeTab == _GuideTab.glossary,
                            onTap: () =>
                                setState(() => _activeTab = _GuideTab.glossary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(height: 2, color: const Color(0xFF2B3550)),
                    const SizedBox(height: 10),

                    Expanded(
                      child: GameContentTransition(
                        selection: _activeTab,
                        child: switch (_activeTab) {
                          _GuideTab.checklist => _buildChecklistBody(c, steps),
                          _GuideTab.fieldLabs => _buildFieldLabsBody(c),
                          _GuideTab.ghostClues => _buildGhostCluesBody(c),
                          _GuideTab.glossary => _buildGlossaryBody(),
                        },
                      ),
                    ),

                    if (_actionFeedback != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _actionFeedback!,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF38E8FF),
                          fontSize: 9,
                        ),
                      ),
                    ],
                    if (_activeTab == _GuideTab.checklist &&
                        !c.isCampaignCompleted) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          CyberButton(
                            label: 'VERIFY TASK',
                            width: 170,
                            height: 36,
                            variant: PixelButtonVariant.primary,
                            onTap: () {
                              if (c.enforceNpcQuestLoop) {
                                if (c.questPhase ==
                                    ChapterQuestPhase.awaitingAccept) {
                                  GameSfx.locked.play();
                                  setState(() {
                                    _actionFeedback =
                                        'Talk to ${c.currentChapterMentorName} first to accept this mission.';
                                  });
                                  return;
                                }
                                final wasInProgress = c.questPhase == ChapterQuestPhase.inProgress;
                                final msg = c.verifyCurrentChapterTask();
                                if (msg != null) {
                                  if (wasInProgress) GameSfx.task.play();
                                  Navigator.of(context)
                                      .pop(const <DialoguePage>[]);
                                } else {
                                  GameSfx.retry.play();
                                  setState(() {
                                    _actionFeedback =
                                        'Checklist still has incomplete steps.';
                                  });
                                }
                                return;
                              }
                              final donePages = c.tryCompleteCurrentChapter();
                              if (donePages != null) {
                                GameSfx.task.play();
                                Navigator.of(context).pop(donePages);
                              } else {
                                GameSfx.retry.play();
                                setState(() {
                                  _actionFeedback =
                                      'Checklist still has incomplete steps.';
                                });
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildChecklistBody(
    OroquietaCampaignController c,
    List<ChapterStepCheck> steps,
  ) {
    final targets = c.instructionTargets;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CAMPUS NETWORK BADGES (${c.earnedBadges.length}/${CampaignStoryData.campusBadges.length})',
            style: const TextStyle(
              fontFamily: 'Silkscreen',
              color: HudPalette.amber,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: CampaignStoryData.campusBadges.map((b) {
              final earned = c.earnedBadges.contains(b.id);
              final accent = Color(b.colorValue);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: earned
                      ? const Color(0xFF17253D)
                      : HudPalette.bgSlotMuted,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: earned ? accent : HudPalette.borderDim,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      color: earned ? accent : const Color(0xFF283548),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      earned
                          ? b.name.toUpperCase()
                          : 'CH ${b.chapterNumber} LOCKED',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: earned ? Colors.white : HudPalette.textMuted,
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          if (!c.isCampaignCompleted) ...[
            Text(
              c.currentChapter.courseTag,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFF38E8FF),
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'CH.${c.currentChapter.number}: ${c.currentChapter.title}',
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: HudPalette.bgSlot,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                c.currentChapter.conceptSummary,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'STEP CHECKLIST',
                  style: TextStyle(
                    fontFamily: 'Silkscreen',
                    color: Color(0xFFF3A833),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                GamePressable(
                  onTap: _cycleHintTier,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/portraits/ping.png',
                        width: 20,
                        height: 20,
                        filterQuality: FilterQuality.none,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _hintLabel,
                        style: const TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF38E8FF),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...steps.map((s) {
              final String? shownHint = switch (_hintTier) {
                1 => s.conceptHint ?? s.targetHint ?? s.cliHint,
                2 => s.targetHint ?? s.cliHint ?? s.conceptHint,
                3 => s.cliHint ?? s.targetHint ?? s.conceptHint,
                _ => null,
              };
              return Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF141C2E),
                  border: Border.all(
                    color: s.completed
                        ? const Color(0xFF22C55E)
                        : HudPalette.blue,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.completed ? '[OK]' : '[  ]',
                          style: TextStyle(
                            fontFamily: 'Silkscreen',
                            color: s.completed
                                ? const Color(0xFF22C55E)
                                : const Color(0xFF94A3B8),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CampaignInstructionText(
                            s.description,
                            targets: targets,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (shownHint != null) ...[
                      const SizedBox(height: 4),
                      CampaignInstructionText(
                        'Hint (Tier $_hintTier): $shownHint',
                        targets: targets,
                        style: TextStyle(
                          fontFamily: _hintTier == 3 ? 'monospace' : null,
                          color: const Color(0xFFF3A833),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ] else
            const Text(
              'ALL SIX OROQUIETA CAMPUS CHAPTERS COMPLETE!\n\nExplore all 48 rooms and inspect racks across campus.',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: Color(0xFF22C55E),
                fontSize: 11,
                height: 1.5,
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'CAMPUS ROOM QUICK JUMP',
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: Color(0xFF38E8FF),
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: OroquietaCampaignController.keyLocations.map((loc) {
              final unlocked = c.isFolderUnlockedForEntry(loc.$2);
              return GamePressable(
                onTap: unlocked
                    ? () {
                        if (loc.$2 == WhiteRoomStep.folder) {
                          c.enterWhiteRoomTutorial();
                        } else {
                          c.transitionToMap(
                            targetFolder: loc.$2,
                            spawnGx: loc.$3,
                            spawnGy: loc.$4,
                          );
                        }
                        Navigator.of(context).pop();
                      }
                    : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: unlocked
                        ? HudPalette.bgSlot
                        : HudPalette.bgSlotMuted,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: unlocked
                          ? HudPalette.blue
                          : HudPalette.borderDim,
                      width: 1.3,
                    ),
                  ),
                  child: Text(
                    unlocked ? loc.$1 : '${loc.$1} [LOCKED]',
                    style: TextStyle(
                      fontFamily: 'Silkscreen',
                      color: unlocked
                          ? HudPalette.blue
                          : const Color(0xFF64748B),
                      fontSize: 8.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabsBody(OroquietaCampaignController c) {
    final labs = BeginnerFieldLabSpec.allLabs;
    return ListView.builder(
      itemCount: labs.length,
      itemBuilder: (context, idx) {
        final lab = labs[idx];
        final done = c.completedFieldLabs.contains(lab.id);
        return Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: HudPalette.bgSlot,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: done ? HudPalette.green : HudPalette.borderDim,
              width: 1.3,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          color: done
                              ? const Color(0xFF102A22)
                              : const Color(0xFF1B2840),
                          child: Text(
                            done ? 'DONE' : lab.buildingLabel.toUpperCase(),
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: done
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFFF3A833),
                              fontSize: 7.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            lab.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lab.subtitle,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${lab.roomHint}  •  Reward: ${lab.rewardLabel}',
                      style: const TextStyle(
                        color: Color(0xFF38E8FF),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GamePressable(
                key: Key('guide_play_${lab.id}'),
                onTap: () async {
                  final before = c.completedFieldLabs.length;
                  final ok = await showBeginnerFieldLabModal(
                    context: context,
                    controller: c,
                    lab: lab,
                  );
                  if (ok == true && mounted) {
                    setState(() {
                      _actionFeedback = c.completedFieldLabs.length > before
                          ? 'LAB COMPLETE: ${lab.rewardLabel.toUpperCase()}'
                          : '${lab.title} PRACTICE COMPLETE.';
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17253D),
                    border: Border.all(
                      color: done
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF3A833),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    done ? 'REPLAY' : 'PLAY LAB',
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGhostCluesBody(OroquietaCampaignController c) {
    return ListView.builder(
      itemCount: CampaignStoryData.ghostClues.length,
      itemBuilder: (context, idx) {
        final clue = CampaignStoryData.ghostClues[idx];
        final found = c.discoveredGhostClues.contains(clue.id);
        return Container(
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: HudPalette.bgSlot,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: found ? HudPalette.amber : HudPalette.borderDim,
              width: 1.3,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    color: const Color(0xFF1B2840),
                    child: Text(
                      found ? clue.layerTag : 'LOCKED',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: found ? HudPalette.cyan : HudPalette.textMuted,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'CLUE #${clue.number}: ${found ? clue.title.toUpperCase() : 'UNRESOLVED LOG (${clue.location})'}',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: found ? HudPalette.amber : HudPalette.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (found) ...[
                const SizedBox(height: 5),
                Text(
                  clue.evidence,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5),
                ),
                const SizedBox(height: 3),
                Text(
                  clue.plainNote,
                  style: const TextStyle(
                    color: HudPalette.cyan,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildGlossaryBody() {
    return ListView.builder(
      itemCount: CampaignStoryData.campaignGlossary.length,
      itemBuilder: (context, idx) {
        final g = CampaignStoryData.campaignGlossary[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: HudPalette.bgSlot,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: HudPalette.borderDim, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    g.term.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: HudPalette.cyan,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    g.actTag,
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: HudPalette.textMuted,
                      fontSize: 7.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Campus picture: ${g.analogy}',
                style: const TextStyle(
                  color: HudPalette.amber,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                g.definition,
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VisualExampleCard extends StatelessWidget {
  const _VisualExampleCard({required this.card});

  final DialogueExampleCard card;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('dialogue_example_card'),
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: HudPalette.bgDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: HudPalette.cyan, width: 1.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x2638BDF8),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: HudPalette.cyan, width: 1),
                  ),
                  child: Text(
                    card.badge,
                    style: const TextStyle(
                      fontFamily: 'Silkscreen',
                      color: HudPalette.cyan,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              card.title,
              style: const TextStyle(
                fontFamily: 'Silkscreen',
                color: HudPalette.amber,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            _RealisticVisualDiagram(card: card),
            const SizedBox(height: 7),
            ...card.rows.map((row) {
              final accent = Color(row.accentHex);
              return Container(
                margin: const EdgeInsets.only(bottom: 5),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: HudPalette.bgSlot,
                  borderRadius: BorderRadius.circular(7),
                  border: Border(left: BorderSide(color: accent, width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.tag,
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: accent,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.detail,
                      style: const TextStyle(
                        color: HudPalette.textPrimary,
                        fontSize: 11,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (card.footer != null) ...[
              const SizedBox(height: 3),
              Text(
                card.footer!,
                style: const TextStyle(
                  color: HudPalette.textMuted,
                  fontSize: 10.5,
                  height: 1.25,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RealisticVisualDiagram extends StatelessWidget {
  const _RealisticVisualDiagram({required this.card});

  final DialogueExampleCard card;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('dialogue_realistic_visual'),
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF070D18),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: HudPalette.borderSlate, width: 1),
      ),
      child: switch (card.visualKind) {
        DialogueVisualKind.topology => _buildTopologyDiagram(),
        DialogueVisualKind.cabling => _buildCablingDiagram(),
        DialogueVisualKind.rj45Pinout => _buildRj45PinoutDiagram(),
        DialogueVisualKind.binaryBits => _buildBinaryLedDiagram(),
        DialogueVisualKind.iosTerminal => _buildIosTerminalDiagram(),
        DialogueVisualKind.osiStack => _buildOsiStackDiagram(),
        DialogueVisualKind.wifiSpectrum => _buildWifiSpectrumDiagram(),
        DialogueVisualKind.vlanTrunk => _buildVlanTrunkDiagram(),
      },
    );
  }

  Widget _hwNode(String asset, String label, {Color led = HudPalette.green}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Image.asset(
              asset,
              width: 30,
              height: 30,
              filterQuality: FilterQuality.none,
            ),
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: led,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: led.withValues(alpha: 0.7), blurRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Silkscreen',
            color: HudPalette.textPrimary,
            fontSize: 6.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _wireLink(Color color, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Silkscreen',
              color: color,
              fontSize: 6,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: HudPalette.green,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(child: Container(height: 2, color: color)),
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: HudPalette.green,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopologyDiagram() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _hwNode('assets/sandbox/pc_desktop.png', 'HOST PC'),
        _wireLink(HudPalette.green, 'UTP'),
        _hwNode('assets/sandbox/switch_2960.png', 'SWITCH'),
        _wireLink(HudPalette.cyan, 'Gi0/0'),
        _hwNode(
          'assets/sandbox/router_2911.png',
          'ROUTER',
          led: HudPalette.amber,
        ),
      ],
    );
  }

  Widget _buildCablingDiagram() {
    Widget item(String asset, String tag, String pair) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
          decoration: BoxDecoration(
            color: HudPalette.bgSlot,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                asset,
                width: 24,
                height: 24,
                filterQuality: FilterQuality.none,
              ),
              const SizedBox(height: 2),
              Text(
                tag,
                style: const TextStyle(
                  fontFamily: 'Silkscreen',
                  color: HudPalette.cyan,
                  fontSize: 6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                pair,
                style: const TextStyle(
                  color: HudPalette.textMuted,
                  fontSize: 8.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        item('assets/sandbox/cable_straight.png', 'STRAIGHT', 'PC - SW'),
        item('assets/sandbox/cable_cross.png', 'CROSS', 'SW - SW'),
        item('assets/sandbox/cable_console.png', 'CONSOLE', 'PC - CLI'),
      ],
    );
  }

  Widget _buildRj45PinoutDiagram() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 54,
          width: double.infinity,
          child: CustomPaint(painter: _Rj45PlugPainter()),
        ),
        const SizedBox(height: 3),
        const Text(
          '1:WO  2:O  3:WG  4:B  5:WB  6:G  7:WBr  8:Br',
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: HudPalette.textMuted,
            fontSize: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildBinaryLedDiagram() {
    const weights = [128, 64, 32, 16, 8, 4, 2, 1];
    const bits = [1, 1, 0, 0, 0, 0, 0, 0];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(8, (i) {
            final on = bits[i] == 1;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: on ? const Color(0xFF0E3A2F) : HudPalette.bgSlot,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: on ? HudPalette.green : HudPalette.borderDim,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${weights[i]}',
                      style: const TextStyle(
                        color: HudPalette.textMuted,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${bits[i]}',
                      style: TextStyle(
                        fontFamily: 'Silkscreen',
                        color: on ? HudPalette.green : HudPalette.textMuted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        const Text(
          '128 + 64 = 192  (11000000)',
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: HudPalette.green,
            fontSize: 7,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildIosTerminalDiagram() {
    final preview = card.rows
        .take(2)
        .map((r) => 'Router(config)# ${r.tag}')
        .join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Color(0xFFF87171),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: HudPalette.amber,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: HudPalette.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'CISCO IOS TERMINAL',
              style: TextStyle(
                fontFamily: 'Silkscreen',
                color: HudPalette.textMuted,
                fontSize: 6.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          preview,
          style: const TextStyle(
            fontFamily: 'monospace',
            color: HudPalette.green,
            fontSize: 9.5,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildOsiStackDiagram() {
    Widget box(String label, Color color) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: color,
            fontSize: 6.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        box('DATA', const Color(0xFFA855F7)),
        const Text(
          '>',
          style: TextStyle(color: HudPalette.textMuted, fontSize: 10),
        ),
        box('SEG', HudPalette.cyan),
        const Text(
          '>',
          style: TextStyle(color: HudPalette.textMuted, fontSize: 10),
        ),
        box('PKT', HudPalette.green),
        const Text(
          '>',
          style: TextStyle(color: HudPalette.textMuted, fontSize: 10),
        ),
        box('FRM', HudPalette.amber),
        const Text(
          '>',
          style: TextStyle(color: HudPalette.textMuted, fontSize: 10),
        ),
        box('BITS', const Color(0xFFF87171)),
      ],
    );
  }

  Widget _buildWifiSpectrumDiagram() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 52,
          width: double.infinity,
          child: CustomPaint(painter: _WifiSpectrumPainter()),
        ),
        const SizedBox(height: 2),
        const Text(
          'CLEAN: CH 1, 6, 11   |   COLLISION: CH 3',
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: HudPalette.textMuted,
            fontSize: 6,
          ),
        ),
      ],
    );
  }

  Widget _buildVlanTrunkDiagram() {
    Widget tag(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Silkscreen',
          color: color,
          fontSize: 6,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _hwNode('assets/sandbox/switch_2960.png', 'SW-A'),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  tag('V10', HudPalette.green),
                  const SizedBox(width: 3),
                  tag('V20', HudPalette.cyan),
                  const SizedBox(width: 3),
                  tag('V30', HudPalette.amber),
                ],
              ),
              const SizedBox(height: 4),
              Container(height: 2.5, color: HudPalette.amber),
              const SizedBox(height: 2),
              const Text(
                '802.1Q TRUNK',
                style: TextStyle(
                  fontFamily: 'Silkscreen',
                  color: HudPalette.amber,
                  fontSize: 6,
                ),
              ),
            ],
          ),
        ),
        _hwNode('assets/sandbox/switch_2960.png', 'SW-B'),
      ],
    );
  }
}

class _Rj45PlugPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final plugRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.14, 4, size.width * 0.72, size.height - 8),
      const Radius.circular(6),
    );
    canvas.drawRRect(plugRect, Paint()..color = const Color(0xFF17243B));
    canvas.drawRRect(
      plugRect,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    const wireColors = [
      Color(0xFFFED7AA), // 1 W/O
      Color(0xFFF97316), // 2 O
      Color(0xFFBBF7D0), // 3 W/G
      Color(0xFF3B82F6), // 4 Bl
      Color(0xFFBFDBFE), // 5 W/Bl
      Color(0xFF22C55E), // 6 G
      Color(0xFFD6D3D1), // 7 W/Br
      Color(0xFF92400E), // 8 Br
    ];
    final double startX = size.width * 0.20;
    final double spacing = (size.width * 0.60) / 7;
    for (int i = 0; i < 8; i++) {
      final double x = startX + i * spacing;
      // Copper wire
      canvas.drawLine(
        Offset(x, size.height - 6),
        Offset(x, 12),
        Paint()
          ..color = wireColors[i]
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
      // Gold pin at top
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 2, 6, 4, 8),
          const Radius.circular(1),
        ),
        Paint()..color = const Color(0xFFFBBF24),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WifiSpectrumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double baseY = size.height - 6;
    canvas.drawLine(
      Offset(8, baseY),
      Offset(size.width - 8, baseY),
      Paint()
        ..color = HudPalette.borderSlate
        ..strokeWidth = 1,
    );

    void drawBell(double centerFrac, Color color) {
      final cx = size.width * centerFrac;
      final w = size.width * 0.22;
      final path = Path()
        ..moveTo(cx - w, baseY)
        ..quadraticBezierTo(cx, 4, cx + w, baseY);
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.18)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    drawBell(0.22, HudPalette.green); // Ch 1
    drawBell(0.36, const Color(0xFFF87171)); // Ch 3 overlap
    drawBell(0.50, HudPalette.cyan); // Ch 6
    drawBell(0.78, HudPalette.amber); // Ch 11
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GuideTabChip extends StatelessWidget {
  const _GuideTabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF17253D) : HudPalette.bgSlotMuted,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? HudPalette.amber : HudPalette.borderSlate,
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Silkscreen',
            color: active ? HudPalette.amber : HudPalette.textMuted,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Save / Load 3-Slot Manager Modal used from Main Menu (`LOAD GAME`) or Campaign (`SAVE`).
Future<CampaignSaveSlot?> showSaveSlotsModal({
  required BuildContext context,
  required bool isSaveMode,
  OroquietaCampaignController? activeController,
}) {
  return showGameDialog<CampaignSaveSlot?>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.78),
    builder: (_) => _SaveSlotsDialog(
      isSaveMode: isSaveMode,
      activeController: activeController,
    ),
  );
}

class _SaveSlotsDialog extends StatelessWidget {
  const _SaveSlotsDialog({required this.isSaveMode, this.activeController});

  final bool isSaveMode;
  final OroquietaCampaignController? activeController;

  Future<bool> _confirmSlotChange(BuildContext context, int slotId) async {
    final action = isSaveMode ? 'Replace' : 'Delete';
    final label = slotId == CampaignSaveSlot.autoSaveSlotId
        ? 'Auto Save (Slot 1)'
        : 'Slot $slotId';
    return await showGameDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('$action save in $label?'),
            actions: [
              GamePressFeedback(
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
              ),
              GamePressFeedback(
                child: FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(action),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final appState = NetTraceAppState.instance;
    final screen = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 660,
          maxHeight: (screen.height - 28).clamp(260.0, 460.0),
        ),
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D1526),
                border: Border.all(color: const Color(0xFF3B4D6B), width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: const BoxDecoration(
                      color: Color(0xFF13203A),
                      border: Border(
                        bottom: BorderSide(color: Color(0xFF2B3B56), width: 2),
                      ),
                    ),
                    child: Row(
                      children: [
                        GamePressable(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 32,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0B1220),
                              border: Border.all(
                                color: const Color(0xFF3B4D6B),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.chevron_left,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              isSaveMode ? 'SAVE CAMPAIGN' : 'LOAD CAMPAIGN',
                              style: const TextStyle(
                                fontFamily: 'Silkscreen',
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 32),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int slotId = 1; slotId <= 3; slotId++) ...[
                            _buildSlotCard(context, appState, slotId),
                            if (slotId < 3) const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSlotThumbnail(CampaignSaveSlot? slot) {
    Uint8List? bytes;
    final encoded = slot?.previewImageBase64;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        bytes = base64Decode(encoded);
      } catch (_) {
        bytes = null;
      }
    }
    final fallbackAsset = slot == null
        ? null
        : slot.mapFolder == 'campus'
        ? 'assets/images/cutscenes/campus_online.png'
        : 'assets/background_assets/NetTrace_lab_still.png';

    return Container(
      width: 112,
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF090E1A),
        border: Border.all(color: const Color(0xFF3B4D6B), width: 1.5),
      ),
      child: bytes != null
          ? Image.memory(
              bytes,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              gaplessPlayback: true,
            )
          : fallbackAsset != null
          ? Image.asset(
              fallbackAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              excludeFromSemantics: true,
            )
          : const Center(
              child: Icon(
                Icons.landscape_outlined,
                color: Color(0xFF475569),
                size: 24,
              ),
            ),
    );
  }

  Widget _buildSlotCard(
    BuildContext context,
    NetTraceAppState appState,
    int slotId,
  ) {
    final slot = appState.saveSlots[slotId];
    final isAutoSlot = slotId == CampaignSaveSlot.autoSaveSlotId;
    final slotLabel = isAutoSlot ? 'AUTO SAVE' : 'SLOT $slotId';

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111C30),
        border: Border.all(
          color: isAutoSlot && slot != null
              ? const Color(0xFF22C55E)
              : const Color(0xFF2B3B56),
          width: 1.5,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: _buildSlotThumbnail(slot),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isAutoSlot
                                ? const Color(0xFF1A4D2E)
                                : const Color(0xFF16283A),
                            border: Border.all(
                              color: isAutoSlot
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFF38BDF8),
                            ),
                          ),
                          child: Text(
                            slotLabel,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: isAutoSlot
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF38BDF8),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            slot != null ? slot.chapterTitle : 'Empty slot',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: slot != null
                                  ? Colors.white
                                  : const Color(0xFF64748B),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (slot != null)
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            color: const Color(0xFF0B1220),
                            child: Text(
                              slot.buildingName,
                              style: const TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            slot.savedAtLabel,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              color: Color(0xFF94A3B8),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        isAutoSlot
                            ? 'Reserved for auto-save'
                            : 'Select SAVE to store manual progress',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              width: 112,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF0E1729),
                border: Border(
                  left: BorderSide(color: Color(0xFF2B3B56), width: 1.5),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSaveMode && isAutoSlot)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF13203A),
                        border: Border.all(
                          color: const Color(0xFF3B4D6B),
                          width: 1.2,
                        ),
                      ),
                      child: const Text(
                        'AUTO ONLY',
                        style: TextStyle(
                          fontFamily: 'Silkscreen',
                          color: Color(0xFF94A3B8),
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else ...[
                    CyberButton(
                      label: isSaveMode ? 'SAVE' : 'LOAD',
                      width: 96,
                      height: 30,
                      variant: PixelButtonVariant.primary,
                      showChevron: false,
                      onTap: isSaveMode
                          ? () async {
                              if (slot != null &&
                                  !await _confirmSlotChange(context, slotId)) {
                                return;
                              }
                              if (!context.mounted ||
                                  !identical(appState.saveSlots[slotId], slot)) {
                                return;
                              }
                              activeController?.saveProgress(slotId);
                              Navigator.of(context).pop(
                                appState.saveSlots[slotId],
                              );
                            }
                          : (slot != null
                                ? () {
                                    appState.setActiveSlot(slotId);
                                    Navigator.of(context).pop(slot);
                                  }
                                : null),
                    ),
                    if (slot != null && !isSaveMode) ...[
                      const SizedBox(height: 4),
                      GamePressable(
                        onTap: () async {
                          if (await _confirmSlotChange(context, slotId) &&
                              context.mounted &&
                              identical(appState.saveSlots[slotId], slot)) {
                            appState.deleteSaveSlot(slotId);
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Text(
                            'DEL',
                            style: TextStyle(
                              fontFamily: 'Silkscreen',
                              color: Color(0xFFF87171),
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive concept check modal for campus NPC side-requests.
Future<bool> showSideQuestModal({
  required BuildContext context,
  required SideQuestSpec quest,
}) async {
  final result = await showGameOverlay<bool>(
    context: context,
    barrierLabel: 'Side Quest',
    builder: (_) => _SideQuestBubbleDialog(quest: quest),
  );
  return result ?? false;
}

class _SideQuestBubbleDialog extends StatefulWidget {
  const _SideQuestBubbleDialog({required this.quest});

  final SideQuestSpec quest;

  @override
  State<_SideQuestBubbleDialog> createState() => _SideQuestBubbleDialogState();
}

class _SideQuestBubbleDialogState extends State<_SideQuestBubbleDialog> {
  late final List<int> _optionOrder = List.generate(
    widget.quest.options.length,
    (index) => index,
  )..shuffle();
  bool _tryAgain = false;

  void _pick(int idx) {
    (idx == widget.quest.correctIndex ? GameSfx.correct : GameSfx.retry).play();
    if (idx == widget.quest.correctIndex) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _tryAgain = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final bubbleW = math.min(screen.width - 28.0, 440.0);

    return Stack(
      children: [
        Positioned(
          left: (screen.width - bubbleW) * 0.5,
          bottom: 18,
          width: bubbleW,
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xF5F2F6FC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF1E293B),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 14,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.quest.question,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 12,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(_optionOrder.length, (i) {
                        final optionIndex = _optionOrder[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: GamePressable(
                            onTap: () => _pick(optionIndex),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: const Color(0xFF475569),
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                '${String.fromCharCode(65 + i)}. ${widget.quest.options[optionIndex]}',
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (_tryAgain) ...[
                        const SizedBox(height: 3),
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: HudPalette.amber),
                          ),
                          child: const Text(
                            'Try another answer.',
                            style: TextStyle(
                              color: HudPalette.amber,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _BubbleActionButton(
                          label: 'LATER',
                          isPrimary: false,
                          onTap: () => Navigator.of(context).pop(false),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: const Color(0xFF1E293B),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      widget.quest.title.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Silkscreen',
                        color: HudPalette.cyan,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
