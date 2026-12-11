import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettrace_development/account_setup.dart';
import 'package:nettrace_development/campaign/campaign_controller.dart';
import 'package:nettrace_development/campaign/campaign_modals.dart';
import 'package:nettrace_development/campaign/isometric_campus_screen.dart';
import 'package:nettrace_development/classroom/classroom_screen.dart';
import 'package:nettrace_development/load_assets_screen.dart';
import 'package:nettrace_development/login_page.dart';
import 'package:nettrace_development/main_menu.dart';
import 'package:nettrace_development/sandbox/device_inspector_modal.dart';
import 'package:nettrace_development/sandbox/network_engine.dart';
import 'package:nettrace_development/sandbox/sandbox_screen.dart';
import 'package:nettrace_development/state/app_state.dart';
import 'package:nettrace_development/widget/leaderboard_screen.dart';
import 'package:nettrace_development/widget/top_bar_modals.dart';

void main() {
  final sizes = <Size>[
    const Size(480, 280),
    const Size(568, 320),
    const Size(360, 640),
  ];

  Future<void> pumpAndCheck(
    WidgetTester tester,
    Size size,
    Widget child, {
    Future<void> Function(WidgetTester)? afterPump,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewPadding = const FakeViewPadding(left: 44, right: 20, bottom: 16);
    addTearDown(tester.view.reset);

    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };
    addTearDown(() {
      FlutterError.onError = previousOnError;
    });

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.2),
          ),
          child: widget!,
        ),
        home: child,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    if (afterPump != null) {
      await afterPump(tester);
      await tester.pump(const Duration(milliseconds: 300));
    }

    FlutterError.onError = previousOnError;
    final overflows = errors
        .where((e) => e.toString().contains('overflowed'))
        .map((e) => e.toString())
        .toList();
    expect(overflows, isEmpty, reason: 'Overflows at $size:\n${overflows.join('\n')}');
  }

  Future<void> pumpModalAndCheck(
    WidgetTester tester,
    Size size,
    Future<void> Function(BuildContext context) openModal, {
    Future<void> Function(WidgetTester)? afterOpen,
  }) async {
    await pumpAndCheck(
      tester,
      size,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => openModal(context),
              child: const Text('OPEN'),
            ),
          ),
        ),
      ),
      afterPump: (t) async {
        await t.tap(find.text('OPEN'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 350));
        if (afterOpen != null) {
          await afterOpen(t);
        }
      },
    );
  }

  for (final size in sizes) {
    testWidgets('LoadAssetsScreen has no overflow at $size', (tester) async {
      await pumpAndCheck(tester, size, const LoadAssetsScreen());
    });

    testWidgets('LoginPage has no overflow at $size', (tester) async {
      await pumpAndCheck(tester, size, const LoginPage());
    });

    testWidgets('AccountSetup has no overflow at $size', (tester) async {
      await pumpAndCheck(tester, size, const AccountSetup());
    });

    testWidgets('MainMenu has no overflow at $size', (tester) async {
      NetTraceAppState.instance.setProfile(
        fullName: 'Test Instructor',
        nickname: 'NETTRACER',
        accountRole: NetTraceAppState.roleInstructor,
        userAge: 25,
      );
      await pumpAndCheck(tester, size, const MainMenu());
    });

    testWidgets('IsometricCampusScreen has no overflow at $size', (tester) async {
      await pumpAndCheck(tester, size, const IsometricCampusScreen());
    });

    testWidgets('SandboxScreen & DeviceInspectorModal have no overflow at $size', (tester) async {
      final topo = SandboxTopology();
      addTearDown(topo.dispose);
      await pumpAndCheck(
        tester,
        size,
        SandboxScreen(topology: topo),
        afterPump: (t) async {
          await t.tap(find.text('Server0'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 300));
          for (final tab in ['CLI TERMINAL', 'SERVICES (DHCP/DNS)', 'DESKTOP', 'CONFIG']) {
            final finder = find.text(tab);
            if (finder.evaluate().isNotEmpty) {
              await t.tap(finder.first);
              await t.pump(const Duration(milliseconds: 150));
            }
          }
        },
      );
    });

    testWidgets('InstructorScreen has no overflow at $size', (tester) async {
      NetTraceAppState.instance.setProfile(
        fullName: 'Test Instructor',
        nickname: 'PROF',
        accountRole: NetTraceAppState.roleInstructor,
        userAge: 28,
      );
      await pumpAndCheck(tester, size, const InstructorScreen());
    });

    testWidgets('NoteModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showNoteModal);
    });

    testWidgets('ProfileModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showProfileModal);
    });

    testWidgets('LeaderboardScreen has no overflow at $size', (tester) async {
      await pumpAndCheck(tester, size, const LeaderboardScreen());
    });

    testWidgets('SettingsModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showSettingsModal);
    });

    testWidgets('TouchControlTestModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showTouchControlTestModal);
    });

    testWidgets('NotificationsModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showNotificationsModal);
    });

    testWidgets('BackupRestoreModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showBackupRestoreModal);
    });

    testWidgets('TermsAndConditionsModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(tester, size, showTermsAndConditionsModal);
    });

    testWidgets('SaveSlotsModal has no overflow at $size', (tester) async {
      final controller = OroquietaCampaignController();
      addTearDown(controller.dispose);
      controller.saveProgress(2);
      await pumpModalAndCheck(
        tester,
        size,
        (ctx) => showSaveSlotsModal(
          context: ctx,
          isSaveMode: true,
          activeController: controller,
        ),
      );
    });

    testWidgets('FieldGuideModal has no overflow at $size', (tester) async {
      final controller = OroquietaCampaignController();
      addTearDown(controller.dispose);
      await pumpModalAndCheck(
        tester,
        size,
        (ctx) => showRackWorkbenchModal(
          context: ctx,
          controller: controller,
        ),
        afterOpen: (t) async {
          for (final tab in ['FIELD LABS', 'GHOST CLUES', 'GLOSSARY']) {
            final finder = find.textContaining(tab);
            if (finder.evaluate().isNotEmpty) {
              await t.ensureVisible(finder.first);
              await t.tap(finder.first, warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 150));
            }
          }
        },
      );
    });

    testWidgets('CampaignRackWorkbench has no overflow at $size', (tester) async {
      final controller = OroquietaCampaignController()..chapterIndex = 1;
      addTearDown(controller.dispose);
      await pumpModalAndCheck(
        tester,
        size,
        (ctx) => showRackWorkbenchModal(
          context: ctx,
          controller: controller,
          rackId: 'rack_1',
        ),
      );
    });

    testWidgets('CampaignDialogueModal has no overflow at $size', (tester) async {
      await pumpModalAndCheck(
        tester,
        size,
        (ctx) => showCampaignDialogueModal(
          context: ctx,
          pages: const [
            DialoguePage(
              speakerName: 'Ma\'am Reyes',
              speakerRole: 'Network Instructor',
              portraitAsset: '',
              text: 'Welcome to Oroquieta Campus. Inspect the rack and configure the core switch.',
              exampleCard: DialogueExampleCard(
                badge: 'TOPOLOGY',
                title: 'Campus Core Switch Uplinks',
                rows: [
                  DialogueExampleRow(tag: 'G0/1', detail: 'Trunk to Building A Distribution'),
                  DialogueExampleRow(tag: 'VLAN 10', detail: 'Student Lab 192.168.10.0/24'),
                ],
                footer: 'Verify trunk encapsulation before enabling port.',
              ),
              choices: [
                DialogueChoice(label: 'Start inspection'),
                DialogueChoice(label: 'Ask for briefing', isQuestion: true),
              ],
            ),
          ],
        ),
      );
    });
  }

  testWidgets('DeviceInspectorModal CLI has no bottom overflow under Android landscape keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final topology = SandboxTopology();
    addTearDown(topology.dispose);
    final router = topology.addDevice(
      DeviceType.router2911,
      const Offset(200, 160),
    );
    router.lastInspectorTab = 1; // IOS CLI tab

    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);
    addTearDown(() => FlutterError.onError = prevOnError);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 360),
            viewInsets: EdgeInsets.only(bottom: 265),
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () => showDeviceInspectorModal(
                    context: ctx,
                    topology: topology,
                    device: router,
                  ),
                  child: const Text('OPEN'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    expect(errors, isEmpty);
  });

  testWidgets('Input modals and AccountSetup have no bottom overflow under Android landscape keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);
    addTearDown(() => FlutterError.onError = prevOnError);

    Future<void> checkModalUnderKeyboard(
      String label,
      void Function(BuildContext) opener,
    ) async {
      errors.clear();
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(label),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 360),
              viewInsets: EdgeInsets.only(bottom: 265),
            ),
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => opener(ctx),
                    child: const Text('OPEN'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(errors, isEmpty, reason: 'Overflow in $label under keyboard');
    }

    await checkModalUnderKeyboard('NoteModal', showNoteModal);
    await checkModalUnderKeyboard('ProfileModal', showProfileModal);
    await checkModalUnderKeyboard('PlayerReportModal', showPlayerReportModal);
    await checkModalUnderKeyboard('BackupRestoreModal', showBackupRestoreModal);

    errors.clear();
    await tester.pumpWidget(
      const MaterialApp(
        key: ValueKey('AccountSetupKeyboard'),
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(800, 360),
            viewInsets: EdgeInsets.only(bottom: 265),
          ),
          child: AccountSetup(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(errors, isEmpty, reason: 'Overflow in AccountSetup under keyboard');
  });
}
