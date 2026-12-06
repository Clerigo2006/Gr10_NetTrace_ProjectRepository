import 'package:nettrace_development/campaign/white_room_tutorial.dart';

/// Branching dialogue choice shown in Wuthering Waves style next to a bubble.
class DialogueChoice {
  const DialogueChoice({
    required this.label,
    this.responsePages = const [],
    this.advancesAfter = true,
    this.isQuestion = false,
  });

  final String label;
  final List<DialoguePage> responsePages;
  final bool advancesAfter;
  final bool isQuestion;
}

enum DialogueVisualKind {
  topology,
  cabling,
  rj45Pinout,
  binaryBits,
  iosTerminal,
  osiStack,
  wifiSpectrum,
  vlanTrunk,
}

class DialogueExampleRow {
  const DialogueExampleRow({
    required this.tag,
    required this.detail,
    this.accentHex = 0xFF38BDF8,
  });

  final String tag;
  final String detail;
  final int accentHex;
}

class DialogueExampleCard {
  const DialogueExampleCard({
    required this.badge,
    required this.title,
    required this.rows,
    this.footer,
    this.visualKind = DialogueVisualKind.topology,
  });

  final String badge;
  final String title;
  final List<DialogueExampleRow> rows;
  final String? footer;
  final DialogueVisualKind visualKind;
}

/// Shared dialogue card model used by cutscenes, NPCs, and chapter briefings.
class DialoguePage {
  const DialoguePage({
    required this.speakerName,
    required this.speakerRole,
    required this.portraitAsset,
    required this.text,
    this.choices = const [],
    this.isQuiz = false,
    this.exampleCard,
  });

  final String speakerName;
  final String speakerRole;
  final String portraitAsset;
  final String text;
  final List<DialogueChoice> choices;
  final bool isQuiz;
  final DialogueExampleCard? exampleCard;
}

class CutsceneFrame {
  const CutsceneFrame({
    required this.title,
    required this.sceneKey,
    required this.speakerName,
    required this.portraitAsset,
    required this.caption,
  });

  final String title;
  final String sceneKey;
  final String speakerName;
  final String portraitAsset;
  final String caption;
}

class CutsceneSpec {
  const CutsceneSpec({
    required this.id,
    required this.header,
    required this.frames,
  });

  final String id;
  final String header;
  final List<CutsceneFrame> frames;
}

class GlossaryEntry {
  const GlossaryEntry({
    required this.term,
    required this.analogy,
    required this.definition,
    required this.actTag,
  });

  final String term;
  final String analogy;
  final String definition;
  final String actTag;
}

class GhostClueSpec {
  const GhostClueSpec({
    required this.id,
    required this.number,
    required this.layerTag,
    required this.location,
    required this.title,
    required this.evidence,
    required this.plainNote,
  });

  final String id;
  final int number;
  final String layerTag;
  final String location;
  final String title;
  final String evidence;
  final String plainNote;
}

class RoomStoryEntry {
  const RoomStoryEntry({
    required this.roomId,
    required this.title,
    required this.npcId,
    required this.lessonTopic,
    required this.studySummary,
    required this.dialoguePages,
    this.ghostClueId,
    this.linkedFieldLabId,
  });

  final String roomId;
  final String title;
  final String npcId;
  final String lessonTopic;
  final String studySummary;
  final List<DialoguePage> dialoguePages;
  final String? ghostClueId;
  final String? linkedFieldLabId;
}

class NetworkBadgeSpec {
  const NetworkBadgeSpec({
    required this.id,
    required this.chapterNumber,
    required this.name,
    required this.topic,
    required this.mentorName,
    required this.colorValue,
  });

  final String id;
  final int chapterNumber;
  final String name;
  final String topic;
  final String mentorName;
  final int colorValue;
}

class SideQuestSpec {
  const SideQuestSpec({
    required this.id,
    required this.npcId,
    required this.title,
    required this.introPages,
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.successPages,
    required this.rewardLabel,
    this.rewardStraight = 0,
    this.rewardCross = 0,
    this.ghostClueId,
  });

  final String id;
  final String npcId;
  final String title;
  final List<DialoguePage> introPages;
  final String question;
  final List<String> options;
  final int correctIndex;
  final List<DialoguePage> successPages;
  final String rewardLabel;
  final int rewardStraight;
  final int rewardCross;
  final String? ghostClueId;
}

/// All NetTrace cutscenes, prologue scripts, beginner glossary, Ghost Clues, badges, side-quests, and 36-room dialogues.
class CampaignStoryData {
  const CampaignStoryData._();

  static const List<NetworkBadgeSpec> campusBadges = [
    NetworkBadgeSpec(
      id: 'ch1_it_lan',
      chapterNumber: 1,
      name: 'First Light Badge',
      topic: 'LAN Topologies & IPv4 Setup',
      mentorName: 'Engr. Marco',
      colorValue: 0xFF38E8FF,
    ),
    NetworkBadgeSpec(
      id: 'ch2_it_ios',
      chapterNumber: 2,
      name: 'IOS Console Badge',
      topic: 'OSI, Default Gateways & Cisco IOS',
      mentorName: 'Kuya Dodong',
      colorValue: 0xFF0EA5E9,
    ),
    NetworkBadgeSpec(
      id: 'ch3_bfpt_l1',
      chapterNumber: 3,
      name: 'Cold Chain Uplink Badge',
      topic: 'Physical Media, UTP & /26 Subnet',
      mentorName: 'Mang Tonyo',
      colorValue: 0xFFF59E0B,
    ),
    NetworkBadgeSpec(
      id: 'ch4_bfpt_l2',
      chapterNumber: 4,
      name: 'Data Link Repair Badge',
      topic: 'Ethernet, ARP & L1/L2 Diagnostics',
      mentorName: 'Prof. Liza',
      colorValue: 0xFFD97706,
    ),
    NetworkBadgeSpec(
      id: 'ch5_btled_routing',
      chapterNumber: 5,
      name: 'Dual-Stack Router Badge',
      topic: 'Subnetting, /30 Routing & IPv6',
      mentorName: 'Sir Benjie',
      colorValue: 0xFFF97316,
    ),
    NetworkBadgeSpec(
      id: 'ch6_btled_services',
      chapterNumber: 6,
      name: 'Act I Clear Badge',
      topic: 'Transport, DNS, SSH & Security',
      mentorName: 'Ma\'am Rowena',
      colorValue: 0xFFFB7185,
    ),
    NetworkBadgeSpec(
      id: 'ch7_reg_vlan',
      chapterNumber: 7,
      name: 'VLAN Guard Badge',
      topic: 'Port Security, VLANs & 802.1Q Trunks',
      mentorName: 'Ate Cora',
      colorValue: 0xFF22C55E,
    ),
    NetworkBadgeSpec(
      id: 'ch8_reg_stp',
      chapterNumber: 8,
      name: 'Core Redundancy Badge',
      topic: 'Inter-VLAN, Rapid PVST+ & LACP',
      mentorName: 'Mr. Vic',
      colorValue: 0xFF10B981,
    ),
    NetworkBadgeSpec(
      id: 'ch9_admin_services',
      chapterNumber: 9,
      name: 'Campus Wireless & DHCP Badge',
      topic: 'DHCPv4, WPA2 WLAN & Static Edge',
      mentorName: 'Dr. Alfonso',
      colorValue: 0xFFA855F7,
    ),
    NetworkBadgeSpec(
      id: 'ch10_admin_ospf',
      chapterNumber: 10,
      name: 'OSPF & NAT Shield Badge',
      topic: 'OSPF Area 0, ACLs & NAT/PAT',
      mentorName: 'Ms. Grace',
      colorValue: 0xFF8B5CF6,
    ),
    NetworkBadgeSpec(
      id: 'ch11_instr_tickets',
      chapterNumber: 11,
      name: 'Ticket Triage Badge',
      topic: 'N1 Cable, Mask/GW & DNS Faults',
      mentorName: 'Prof. Elena',
      colorValue: 0xFF3B82F6,
    ),
    NetworkBadgeSpec(
      id: 'ch12_instr_defense',
      chapterNumber: 12,
      name: 'Campus Architect Badge',
      topic: 'Design, Rogue Ops & Final Defense',
      mentorName: 'Prof. Isidro',
      colorValue: 0xFFF3A833,
    ),
  ];

  static const List<SideQuestSpec> sideQuests = [
    SideQuestSpec(
      id: 'sq_bea_cables',
      npcId: 'bea',
      title: 'Help-Desk Cable Check',
      introPages: [
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'IT HELP DESK · SIDE FAVOR',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Before you run more drops across campus, quick check! Answer right and I will hand you two spare patch cords from Help Desk stock.',
        ),
      ],
      question:
          'A student workstation (PC) needs to plug into a Cisco 2960 Switch access port. Which copper UTP cable belongs between them?',
      options: [
        'Copper Straight-Through (MDI to MDI-X)',
        'Copper Cross-Over (Switch to Switch)',
        'Rollover Console Cable (RS232 CLI)',
      ],
      correctIndex: 0,
      successPages: [
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'HELP DESK RESTOCK',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Spot on! Unlike devices use Straight-Through UTP. Take these two extra Straight-Through cords for your Field Kit.',
        ),
      ],
      rewardLabel: '+2 Straight-Through Cables',
      rewardStraight: 2,
    ),
    SideQuestSpec(
      id: 'sq_lito_dns',
      npcId: 'lito',
      title: 'Registrar Lookup Favor',
      introPages: [
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'STUDENT ASSISTANT · REG RECORDS',
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Can you check one concept question on our records ticket? Get it right and I will share our stray MAC log plus extra patch cables.',
        ),
      ],
      question:
          'A browser types enroll.oroquieta.edu.ph instead of 192.168.10.2. Which network service translates that domain name into an IPv4 address?',
      options: [
        'STP (Spanning Tree Protocol)',
        'DNS (Domain Name System)',
        'PAT (Port Address Translation)',
      ],
      correctIndex: 1,
      successPages: [
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'RECORDS TICKET LOGGED',
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Correct! DNS converts hostnames into IPs. Here are two spare cords plus a suspect MAC note from our Registrar Closet.',
        ),
      ],
      rewardLabel: '+2 Straight-Through Cables & Clue #1',
      rewardStraight: 2,
      ghostClueId: 'clue_1',
    ),
    SideQuestSpec(
      id: 'sq_jay_subnet',
      npcId: 'jay',
      title: 'Math Lab /26 Check',
      introPages: [
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'BTLED STUDENT · MATH LAB',
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              'Ma\'am Rowena left a subnetting warm-up on the board! Solve it and take the spare Cross-Over trunks plus the DHCP capture note on my desk.',
        ),
      ],
      question:
          'How many usable host IP addresses fit inside one /26 subnet (255.255.255.192)?',
      options: [
        '30 usable hosts',
        '62 usable hosts',
        '254 usable hosts',
      ],
      correctIndex: 1,
      successPages: [
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'MATH LAB SOLVED',
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              '62 usable hosts per /26 block! Take these two Cross-Over cords and check Clue #2 from the BFPT capture log.',
        ),
      ],
      rewardLabel: '+2 Cross-Over Cables & Clue #2',
      rewardCross: 2,
      ghostClueId: 'clue_2',
    ),
    SideQuestSpec(
      id: 'sq_jessa_dhcp',
      npcId: 'jessa',
      title: 'Cold-Chain Telemetry Check',
      introPages: [
        DialoguePage(
          speakerName: 'JESSA',
          speakerRole: 'STUDENT TECH · BFPT SENSOR',
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'Help verify why our chiller sensor monitors pull automatic IPs! Answer right for extra cables and an unauthorized beacon capture.',
        ),
      ],
      question:
          'Which protocol leases an automatic IPv4 address, mask, gateway, and DNS server to a host using Discover, Offer, Request, and Acknowledge?',
      options: [
        'DHCP',
        'ICMP',
        'CDP',
      ],
      correctIndex: 0,
      successPages: [
        DialoguePage(
          speakerName: 'JESSA',
          speakerRole: 'SENSOR LAB CHECKED',
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'DHCP handles DORA leases! Grab these cables and inspect the stray SSID beacon log.',
        ),
      ],
      rewardLabel: '+2 Straight, +1 Cross-Over & Clue #3',
      rewardStraight: 2,
      rewardCross: 1,
      ghostClueId: 'clue_3',
    ),
  ];

  static const whiteRoomScene = 'white_room_boot';

  static const CutsceneSpec cutsceneOpening = CutsceneSpec(
    id: 'opening',
    header: 'DAWN AFTER THE SQUALL',
    frames: [
      CutsceneFrame(
        title: '5:45 AM OVER ILIGAN BAY',
        sceneKey: 'storm_bay',
        speakerName: 'OROQUIETA WEATHER LOG',
        portraitAsset: 'assets/images/portraits/marco.png',
        caption:
            'Before sunrise over Iligan Bay, a fierce squall tore across Oroquieta City Campus and flooded the underground fiber ducts.',
      ),
      CutsceneFrame(
        title: 'THE PHANTOM SIGNAL',
        sceneKey: 'dark_racks',
        speakerName: 'NOC STATUS MONITOR',
        portraitAsset: 'assets/images/portraits/ping.png',
        caption:
            'When backup power kicked in, an unknown MAC address (000c.2999.bad1) spiked across the core, plunging all six buildings into silence.',
      ),
      CutsceneFrame(
        title: '6:05 AM CALL TO ACTION',
        sceneKey: 'morning_shuttle',
        speakerName: 'ENGR. MARCO DELA CRUZ',
        portraitAsset: 'assets/images/portraits/marco.png',
        caption:
            'Two hours left before Enrollment Week! You are our newest IT Intern. Earn all six department wing badges, track that phantom signal, and bring the campus back online.',
      ),
      CutsceneFrame(
        title: 'WHITE ROOM PRACTICE',
        sceneKey: whiteRoomScene,
        speakerName: 'PING (CAMPUS CAT)',
        portraitAsset: 'assets/images/portraits/ping.png',
        caption:
            'You can practice movement and set up a network with me in the White Room.',
      ),
    ],
  );

  static const skipWhiteRoomChoice = 'Skip Tutorial';

  static const whiteRoomOffer = [
    DialoguePage(
      speakerName: 'PING (CAMPUS CAT)',
      speakerRole: 'WHITE ROOM TUTORIAL',
      portraitAsset: 'assets/images/portraits/ping.png',
      text: 'Practice with me in the White Room or head to the Main Gate to meet Kuya Gil.',
      choices: [
        DialogueChoice(label: 'Enter Tutorial'),
        DialogueChoice(label: skipWhiteRoomChoice),
      ],
    ),
  ];

  static const CutsceneSpec cutsceneAct1Clear = CutsceneSpec(
    id: 'act1_clear',
    header: 'COLD-CHAIN ALARM',
    frames: [
      CutsceneFrame(
        title: 'FIRST LIGHT RESTORED',
        sceneKey: 'dark_racks',
        speakerName: 'ENGR. MARCO DELA CRUZ',
        portraitAsset: 'assets/images/portraits/marco.png',
        caption:
            'BSIT-Server answers at 192.168.10.2! Wait, what is that red alert flashing across the plaza from BFPT?',
      ),
      CutsceneFrame(
        title: 'COLD STORAGE COUNTDOWN',
        sceneKey: 'bfpt_alarm',
        speakerName: 'PROF. LIZA MAGSAYSAY',
        portraitAsset: 'assets/images/portraits/liza.png',
        caption:
            'The storm drowned our riser uplink and someone shut down our sensor port! Rush west to BFPT with Mang Tonyo before chiller samples spoil!',
      ),
    ],
  );

  static const CutsceneSpec cutsceneAct3Clear = CutsceneSpec(
    id: 'act3_clear',
    header: 'HALFWAY SUNRISE',
    frames: [
      CutsceneFrame(
        title: 'NETWORKING 1 CONQUERED',
        sceneKey: 'gate_crowd',
        speakerName: 'MA\'AM ROWENA PASCUAL',
        portraitAsset: 'assets/images/portraits/rowena.png',
        caption:
            'You crushed the rogue DHCP offer, raised BTLED-R2 from burnt metal, and secured Day 3 with SSH! Half the campus shines bright.',
      ),
      CutsceneFrame(
        title: 'THE ENROLLMENT SURGE',
        sceneKey: 'gate_crowd',
        speakerName: 'ATE CORA VILLANUEVA',
        portraitAsset: 'assets/images/portraits/cora.png',
        caption:
            'Hundreds of students just flooded the Registrar doors! Something bridged their kiosks into staff records. Hurry east before queues collapse!',
      ),
    ],
  );

  static const CutsceneSpec cutsceneAct5Clear = CutsceneSpec(
    id: 'act5_clear',
    header: 'SHADOWS ON THE CORKBOARD',
    frames: [
      CutsceneFrame(
        title: 'EDGE FIREWALL HELD',
        sceneKey: 'corkboard_threads',
        speakerName: 'DR. ALFONSO REYES',
        portraitAsset: 'assets/images/portraits/alfonso.png',
        caption:
            'OSPF converged, ACL 1 blocked the hijack, and Admin NAT routes to the ISP! Now look at the red strings Kuya Gil pinned to the board.',
      ),
      CutsceneFrame(
        title: 'THE TRAIL ENDS IN FACULTY',
        sceneKey: 'corkboard_threads',
        speakerName: 'KUYA GIL',
        portraitAsset: 'assets/images/portraits/gil.png',
        caption:
            'Every ghost MAC flap, fake DHCP offer, open Wi-Fi beacon, and poisoned route shares OUI 000c.29. The source hides inside Instructor Security Ops!',
      ),
    ],
  );

  static const CutsceneSpec cutsceneEnding = CutsceneSpec(
    id: 'ending',
    header: 'OROQUIETA CAMPUS ONLINE',
    frames: [
      CutsceneFrame(
        title: 'PHANTOM SIGNAL SILENCED',
        sceneKey: 'corkboard_threads',
        speakerName: 'PROF. ISIDRO NAVARRO',
        portraitAsset: 'assets/images/portraits/isidro.png',
        caption:
            'You tracked down the rogue Capstone test rig in Security Ops, pulled Fa0/8 offline, and locked Faculty-SW1 with sticky port security!',
      ),
      CutsceneFrame(
        title: 'CHAMPION OF THE CAMPUS',
        sceneKey: 'campus_online',
        speakerName: 'ENGR. MARCO DELA CRUZ',
        portraitAsset: 'assets/images/portraits/marco.png',
        caption:
            'Six wings, twelve badges, zero dropped packets! Enrollment Week opens on schedule because you built every layer from raw copper to OSPF and NAT.',
      ),
      CutsceneFrame(
        title: 'NETTRACE CAMPUS ENGINEER',
        sceneKey: 'campus_online',
        speakerName: 'PING (CAMPUS CAT)',
        portraitAsset: 'assets/images/portraits/ping.png',
        caption:
            'Mrrrow! From total blackout to Grand Campus Engineer! Keep roaming all 48 rooms, finish every Field Lab, or test wild topologies in Sandbox Mode!',
      ),
    ],
  );

  static List<DialoguePage> whiteRoomPingDialogue(WhiteRoomStep step) {
    final text = switch (step) {
      WhiteRoomStep.move || WhiteRoomStep.meet => step.prompt,
      WhiteRoomStep.supplies =>
        'I’ll come with you. Follow the marker to the Supply Cabinet and `pick up two straight-through cables`. You can check your stock in the Field Kit.',
      WhiteRoomStep.link =>
        '`Turn on the server` at the Practice Rack. `Connect Computer to Switch`, then use the checklist to verify.',
      WhiteRoomStep.address =>
        'The computer link is up. `Set its IPv4 address and subnet mask` from the checklist so it can reach the server.',
      WhiteRoomStep.test =>
        '`Send a PDU ping` from Computer to Server. If it fails, check power, link lights, and IP settings.',
      WhiteRoomStep.exit =>
        'The server replied. Head to the Main Gate and meet Kuya Gil. On campus, check the Field Guide, verify repairs at the rack, and report back to your mentor.',
    };
    return [
      DialoguePage(
        speakerName: 'PING (CAMPUS CAT)',
        speakerRole: step.title,
        portraitAsset: 'assets/images/portraits/ping.png',
        text: text,
      ),
    ];
  }

  static List<DialoguePage> buildMainGateGilDialogue(String playerName) {
    final cleanName =
        playerName.trim().isEmpty ? 'BSIT Intern' : playerName.trim();
    final upperName = cleanName.toUpperCase();
    return [
      DialoguePage(
        speakerName: 'KUYA GIL',
        speakerRole: 'CAMPUS SECURITY · OROQUIETA MAIN GATE',
        portraitAsset: 'assets/images/portraits/gil.png',
        text:
            'Hold on! Who are you? Last night\'s storm knocked out our campus network, and zero computers can talk to each other.',
        choices: [
          DialogueChoice(
            label: 'What happened to the campus?',
            isQuestion: true,
            advancesAfter: false,
            responsePages: [
              DialoguePage(
                speakerName: upperName,
                speakerRole: 'BSIT INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text: 'What happened to the campus during the storm?',
              ),
              const DialoguePage(
                speakerName: 'KUYA GIL',
                speakerRole: 'CAMPUS SECURITY · STORM REPORT',
                portraitAsset: 'assets/images/portraits/gil.png',
                text:
                    'Typhoon gusts off Iligan Bay tripped power breakers and flooded cable pipes across all six campus buildings!',
              ),
            ],
          ),
          DialogueChoice(
            label: 'I am $cleanName, the new BSIT Intern.',
            isQuestion: false,
            advancesAfter: true,
            responsePages: [
              DialoguePage(
                speakerName: upperName,
                speakerRole: 'BSIT INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text:
                    'I am $cleanName, the new BSIT Intern. Engr. Marco called me in to help restore the campus network!',
              ),
              const DialoguePage(
                speakerName: 'KUYA GIL',
                speakerRole: 'CAMPUS SECURITY · GATE LOG',
                portraitAsset: 'assets/images/portraits/gil.png',
                text:
                    'Your name is on my gate log! No stress if networking is new to you. A campus network works like city roads, room numbers, and mail carriers. Head north past the plaza to meet Engr. Marco outside the BSIT Building.',
              ),
            ],
          ),
        ],
      ),
      DialoguePage(
        speakerName: 'KUYA GIL',
        speakerRole: 'CAMPUS WAYFINDING',
        portraitAsset: 'assets/images/portraits/gil.png',
        text:
            'Ping will show you the campus and guide you to Engr. Marco. Follow the blue arrows along the main walkway. You can hide the guided route in Settings.',
        choices: [
          DialogueChoice(
            label: 'Who is Ping?',
            isQuestion: true,
            advancesAfter: false,
            responsePages: [
              DialoguePage(
                speakerName: upperName,
                speakerRole: 'BSIT INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text: 'Wait, a cat can help with campus networking?',
              ),
              const DialoguePage(
                speakerName: 'KUYA GIL',
                speakerRole: 'CAMPUS WAYFINDING · PING',
                portraitAsset: 'assets/images/portraits/gil.png',
                text:
                    'Yep! Ping patrols the main outdoor walkway north of the gate. Walk over and ask Ping where to go next or what any networking term means in plain words.',
              ),
            ],
          ),
          DialogueChoice(
            label: 'Got it! Heading to the BSIT Building now.',
            isQuestion: false,
            advancesAfter: true,
            responsePages: [
              DialoguePage(
                speakerName: upperName,
                speakerRole: 'BSIT INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text:
                    'Got it, Kuya Gil! Heading north to the BSIT Building now.',
              ),
            ],
          ),
        ],
      ),
    ];
  }

  static final List<DialoguePage> mainGateGilDialogue =
      buildMainGateGilDialogue('BSIT Intern');

  static const List<GlossaryEntry> campaignGlossary = [
    GlossaryEntry(
      term: 'Straight-Through',
      analogy: 'A standard driveway joining a house (PC) to the main street (Switch).',
      definition:
          'Copper UTP cable linking unlike device types: PC/Server/Router (MDI) to a Switch (MDI-X).',
      actTag: 'White Room & Act 1',
    ),
    GlossaryEntry(
      term: 'Cross-Over',
      analogy: 'A bridge linking two twin buildings side by side.',
      definition:
          'Copper UTP cable linking like device types: Switch-to-Switch or Router-to-Router/PC.',
      actTag: 'Act 1 & Act 4',
    ),
    GlossaryEntry(
      term: 'Switch',
      analogy: 'A hallway mailroom sorter reading name tags inside one building.',
      definition:
          'Layer 2 device connecting hosts on the same subnet by learning MAC addresses per port.',
      actTag: 'White Room & Act 2',
    ),
    GlossaryEntry(
      term: 'IPv4',
      analogy: 'Your campus building plus exact room number (for example 192.168.10.2).',
      definition:
          '32-bit Layer 3 network address written as four octets identifying a host and its subnet.',
      actTag: 'White Room & Act 1',
    ),
    GlossaryEntry(
      term: 'Subnet Mask',
      analogy: 'Marks which digits identify the building and which name your desk.',
      definition:
          '32-bit mask (such as 255.255.255.0 or /26) separating network bits from host bits.',
      actTag: 'White Room & Act 3',
    ),
    GlossaryEntry(
      term: 'Ping',
      analogy: 'Knocking on a door and waiting to hear "I am here!"',
      definition:
          'ICMP Echo Request and Echo Reply test verifying end-to-end Layer 3 reachability.',
      actTag: 'White Room & Act 1',
    ),
    GlossaryEntry(
      term: 'ARP',
      analogy: 'Calling a classmate\'s name in a room so they raise their hand.',
      definition:
          'Address Resolution Protocol mapping an IPv4 address to a physical 48-bit MAC address.',
      actTag: 'Act 2 (BFPT)',
    ),
    GlossaryEntry(
      term: 'Router',
      analogy: 'The gate desk holding campus maps between separate buildings.',
      definition:
          'Layer 3 device forwarding packets between distinct subnets using routing tables.',
      actTag: 'Act 3 (BTLED)',
    ),
    GlossaryEntry(
      term: 'Default Gateway',
      analogy: 'The front door you walk through whenever visiting another building.',
      definition:
          'Local router interface IP where hosts send packets bound for off-subnet networks.',
      actTag: 'Act 3 (BTLED)',
    ),
    GlossaryEntry(
      term: 'DNS',
      analogy: 'Campus phonebook turning a person\'s name into a phone number.',
      definition:
          'Domain Name System translating names like enroll.oroquieta.edu.ph into IPv4 addresses.',
      actTag: 'Act 3 (BTLED)',
    ),
    GlossaryEntry(
      term: 'DHCP',
      analogy: 'Front-desk receptionist assigning free room numbers as guests arrive.',
      definition:
          'Dynamic Host Configuration Protocol automating IP, mask, gateway, and DNS leases (DORA).',
      actTag: 'Act 3 & Act 5',
    ),
    GlossaryEntry(
      term: 'VLAN',
      analogy: 'Colored lanyards keeping Staff, Students, and Printers in separate lanes.',
      definition:
          'Virtual LAN partitioning one physical switch into isolated Layer 2 broadcast domains.',
      actTag: 'Act 4 (Registrar)',
    ),
    GlossaryEntry(
      term: 'Trunk',
      analogy: 'An express shuttle carrying multiple colored-lanyard groups across one bridge.',
      definition:
          '802.1Q tagged link carrying traffic for multiple VLANs between switches or routers.',
      actTag: 'Act 4 (Registrar)',
    ),
    GlossaryEntry(
      term: 'STP',
      analogy: 'Traffic officer closing one loop lane so cars never gridlock a roundabout.',
      definition:
          'Spanning Tree Protocol blocking redundant switch paths to stop broadcast storms.',
      actTag: 'Act 4 (Registrar)',
    ),
    GlossaryEntry(
      term: 'OSPF',
      analogy: 'Campus guards sharing live road maps over radio whenever paths change.',
      definition:
          'Link-State dynamic routing protocol discovering neighbors and computing shortest paths.',
      actTag: 'Act 5 (Admin)',
    ),
    GlossaryEntry(
      term: 'ACL',
      analogy: 'Security guard checking ID rules at a room doorway.',
      definition:
          'Access Control List permitting or denying packet flows by IP, subnet, or protocol.',
      actTag: 'Act 5 (Admin)',
    ),
    GlossaryEntry(
      term: 'NAT',
      analogy: 'One shared campus switchboard placing outside calls for all dorm rooms.',
      definition:
          'Network Address Translation (and PAT overload) mapping private IPs to a public WAN IP.',
      actTag: 'Act 5 (Admin)',
    ),
  ];

  static const List<GhostClueSpec> ghostClues = [
    GhostClueSpec(
      id: 'clue_1_mac',
      number: 1,
      layerTag: 'L2 · SWITCH',
      location: 'BSIT Server Room (Fa0/8)',
      title: 'Phantom MAC Flapping',
      evidence:
          'Unknown MAC `000c.2999.bad1` hijacked port Fa0/8 twice during boot before vanishing into the dark.',
      plainNote:
          'Vendor OUI prefix `000c.29` stamps every transmission from this rogue device.',
    ),
    GhostClueSpec(
      id: 'clue_2_dhcp',
      number: 2,
      layerTag: 'L3/APP · DHCP',
      location: 'BTLED Teaching Lab (BTLED-PC1)',
      title: 'Rogue Gateway Lease Offer',
      evidence:
          'A hidden DHCP server intercepted BTLED-PC1 and handed out trap gateway `192.168.99.254`.',
      plainNote:
          'Someone left an active rogue server listening on the campus trunk.',
    ),
    GhostClueSpec(
      id: 'clue_3_portsec',
      number: 3,
      layerTag: 'L2 · SECURITY',
      location: 'Registrar Front Counter',
      title: 'Port Security MAC Violation',
      evidence:
          'Sticky Port Security caught `000c.2999.bad1` trying to spoof a staff kiosk wall jack!',
      plainNote:
          'Same phantom MAC as BSIT. It is probing every wing one by one.',
    ),
    GhostClueSpec(
      id: 'clue_4_ssid',
      number: 4,
      layerTag: 'L1/L2 · WIRELESS',
      location: 'Admin Conference Room',
      title: 'Hidden Open SSID Beacon',
      evidence:
          'An unapproved open Wi-Fi named `FREE_OROQUIETA_TEST` pulses with matching OUI `000c.29`.',
      plainNote:
          'Signal triangulation points west toward the Instructor Building.',
    ),
    GhostClueSpec(
      id: 'clue_5_route',
      number: 5,
      layerTag: 'L3 · ROUTING',
      location: 'Admin Mailroom (WAN Edge)',
      title: 'Poisoned Default Next-Hop',
      evidence:
          'A stray `0.0.0.0/0` route tried to siphon campus web traffic into `192.168.99.0/24`!',
      plainNote:
          'Subnet `192.168.99.0/24` matches an old Capstone rig hidden in Instructor Security Ops.',
    ),
  ];

  static const Map<String, RoomStoryEntry> roomStoryMap = {
    // ── ACT 1: BSIT BUILDING (CH.1 SEMI-BOSS + CH.2 FINAL BOSS) ──
    'it_help_desk': RoomStoryEntry(
      roomId: 'it_help_desk',
      title: 'HELP DESK LOBBY',
      npcId: 'bea',
      lessonTopic: 'Network Fundamentals & Outage Triage',
      studySummary: 'Hosts send and receive traffic; switches connect LAN ports; routers link separate subnets.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'IT HELP-DESK · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Morning! Our campus network went dark after last night\'s storm, and every building is calling my desk. Let\'s start from zero: a computer network is just devices sharing data over cables or Wi-Fi.',
        ),
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'THEORY · 3 BASIC DEVICES',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Every network uses 3 main roles. A Host (PC or Server) is the person writing or reading a letter. A Switch is the classroom mail sorter connecting everyone in the same room (LAN). A Router is the post office sending mail between different buildings (WAN/subnets).',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · DEVICE ROLES',
            title: 'HOW CAMPUS DEVICES WORK TOGETHER',
            rows: [
              DialogueExampleRow(tag: 'HOST (PC/SERVER)', detail: 'Starts or answers requests (like a student PC or web server)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'SWITCH (L2)', detail: 'Connects devices inside ONE room/LAN using hardware IDs (MAC)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'ROUTER (L3)', detail: 'Connects DIFFERENT networks together using IP addresses', accentHex: 0xFFFBBF24),
            ],
            footer: 'Grab spare cables from supply cabinets inside BSIT rooms.',
          ),
        ),
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Before you head to Computer Lab 1: which device connects multiple PCs and a Server inside the same local room (LAN)?',
          choices: [
            DialogueChoice(
              label: 'A Router, because every PC needs a WAN port.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE BEA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/bea.png',
                  text:
                      'Not quite! Routers separate different networks and only have a few ports. Inside one local room (LAN), we plug everyone into a multi-port Switch so they can talk directly.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'A Switch, because it links local LAN ports via MAC.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE BEA',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/bea.png',
                  text:
                      'Exactly right! Next door in Computer Lab 1 (Lesson 2/3), Kuya Dodong will show you how to physically wire those devices.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'A Web Server, because it broadcasts Wi-Fi.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE BEA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/bea.png',
                  text:
                      'Nope! A Server is just an End Host that stores websites or files. It does not connect other PCs together—it plugs into a Switch just like a PC does.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'it_computer_lab1': RoomStoryEntry(
      roomId: 'it_computer_lab1',
      title: 'COMPUTER LAB 1',
      npcId: 'dodong',
      lessonTopic: 'NICs, Link Lights & Straight-Through Cabling',
      studySummary: 'Unlike devices (PC/Server to Switch) use Copper Straight-Through cables.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'KUYA DODONG',
          speakerRole: 'IT LAB TECH · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Good thing Ate Bea sent you! Half our lab PCs are unplugged after the storm. Every PC has a Network Interface Card (NIC)—that is the port where you plug the cable in, with a tiny green LED light.',
        ),
        DialoguePage(
          speakerName: 'KUYA DODONG',
          speakerRole: 'THEORY · WHY CABLE TYPES MATTER',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Inside an Ethernet cable are separate "talking" wires (Transmit) and "listening" wires (Receive). A PC and a Switch are different types of devices, so their talking and listening pins already line up! That means you use a Straight-Through cable. Two identical devices (like Switch-to-Switch) both talk on the same pins, so they need a Cross-Over cable to swap the wires.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · COPPER CABLING',
            title: 'PICKING THE RIGHT PATCH CORD',
            visualKind: DialogueVisualKind.cabling,
            rows: [
              DialogueExampleRow(tag: 'STRAIGHT-THROUGH', detail: 'Different devices: PC or Server  <--->  Switch', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'CROSS-OVER', detail: 'Same devices: Switch <---> Switch  or  Router <---> Router', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'CONSOLE CORD', detail: 'Cyan flat cord for typing commands into a Switch/Router', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'KUYA DODONG',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'If you want to connect a student PC (`BSIT-LabPC`) to a Switch (`BSIT-SW1`), which cable do you pick?',
          choices: [
            DialogueChoice(
              label: 'Copper Straight-Through (different device types)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA DODONG',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/dodong.png',
                  text:
                      'Nice! Since a PC and a Switch are different device types, Straight-Through lines up their transmit and receive pins. Head to the Server Room for Lesson 3/3!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Rollover Console cable (cyan flat cord)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA DODONG',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/dodong.png',
                  text:
                      'Not that one! A Console cable only lets an engineer type setup commands into a router or switch. It cannot carry normal internet or LAN traffic.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Cross-Over cable (for two identical devices)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA DODONG',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/dodong.png',
                  text:
                      'Cross-Over swaps the wires, which we only need when two identical devices (like Switch-to-Switch) talk on the same pins. A PC and a Switch are different, so they need Straight-Through!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'it_server_room': RoomStoryEntry(
      roomId: 'it_server_room',
      title: 'SERVER ROOM',
      npcId: 'marco',
      lessonTopic: 'Server Racks, Console Rollover & Static IPv4',
      studySummary: 'Servers use static IPv4 (`192.168.10.2/24`) so campus clients reach predictable addresses.',
      ghostClueId: 'clue_1_mac',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'IT DEPARTMENT HEAD · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Here is the heart of BSIT: our Server Room. Even after you plug in a cable, computers still need a numerical street address—called an IPv4 Address—so packets know where to go.',
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'THEORY · STATIC IP & SUBNET MASK',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'An IPv4 address has 4 numbers separated by dots, like `192.168.10.2`. The Subnet Mask (`255.255.255.0`) tells the PC which part is the "street name" (`192.168.10`) and which part is the "house number" (`.2`). Servers use a Static (fixed) IP so everyone on campus always finds them at the exact same address! Also, I spotted a creepy unknown device (`000c.2999.bad1`) on port Fa0/8 before it vanished—logging Ghost Clue #1.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · STATIC IPV4',
            title: 'BSIT-SERVER ADDRESSING',
            rows: [
              DialogueExampleRow(tag: 'IP ADDRESS', detail: '192.168.10.2  (Street = 192.168.10, House = .2)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'SUBNET MASK', detail: '255.255.255.0  (255 locks the street name part)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'GHOST CLUE #1', detail: 'Unknown MAC 000c.2999.bad1 flapped on Fa0/8', accentHex: 0xFFF87171),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Before I unlock the Chapter 1 Semi-Boss Rack: why do we give `BSIT-Server` a Static (fixed) IPv4 address?',
          choices: [
            DialogueChoice(
              label: 'So students and services always reach it at one predictable IP.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'CH.1 SEMI-BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Spot on! You cleared all 3 lessons. Step up to the Server Room Rack Workbench now and beat the Chapter 1 Semi-Boss!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because Static IPs make the Ethernet cable twice as fast.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'An IP address is just a logical mailing address—it never changes the physical speed of the copper wire!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because Switches cannot forward any traffic without a Static IP.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Switches forward frames using hardware MAC addresses, not IPs. We give Servers a Static IP so student PCs never lose track of where the server lives.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'it_model_room': RoomStoryEntry(
      roomId: 'it_model_room',
      title: 'MODEL ROOM',
      npcId: 'elena',
      lessonTopic: 'OSI 7-Layer & TCP/IP Encapsulation',
      studySummary: 'Encapsulation wraps application Data into Transport Segments, Network Packets, Data-Link Frames, and Bits.',
      linkedFieldLabId: 'lab_osi_stack',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'NETWORKING 1 LECTURER · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Great job restoring the BSIT Server! Now for Chapter 2, let\'s look inside a cable to understand *how* a message actually travels from your browser to another computer.',
        ),
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'THEORY · OSI ENCAPSULATION',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Think of sending a gift by mail: first you write the letter (Data), put it in a box with a room label (Segment + Port), put that inside a shipping box with street addresses (Packet + IP), slap on a local delivery tag (Frame + MAC), and put it on the truck (Bits on wire). Wrapping layer after layer going down is called Encapsulation!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · ENCAPSULATION',
            title: 'DATA MOVING DOWN THE STACK',
            visualKind: DialogueVisualKind.osiStack,
            rows: [
              DialogueExampleRow(tag: 'L7-L5 APP', detail: 'Data (Your web message or file)', accentHex: 0xFFA855F7),
              DialogueExampleRow(tag: 'L4 TRANSPORT', detail: 'Segment (Adds Port # so the right app receives it)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'L3 NETWORK', detail: 'Packet (Adds Source & Dest IP addresses)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'L2-L1 LINK', detail: 'Frame (Adds MAC)  ->  Bits (1s and 0s on cable)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'As a message travels DOWN from your web browser onto the Ethernet cable, which order is right?',
          choices: [
            DialogueChoice(
              label: 'Packet -> Segment -> Frame -> Bits',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'Those middle two are swapped! Layer 4 (Transport Segment) always wraps the Data BEFORE Layer 3 (Network Packet) adds the IP addresses.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Data -> Segment -> Packet -> Frame -> Bits',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'OSI LAB NEXT',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'Exact match! Try building the stack yourself in the OSI Layer Builder mini-game, then head to the Console Room.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Frame -> Packet -> Segment -> Data',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'That is backwards (unwrapping the box on the receiving computer). When SENDING down the stack, you start with Data and end with Bits!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'it_console_room': RoomStoryEntry(
      roomId: 'it_console_room',
      title: 'CONSOLE ROOM',
      npcId: 'marco',
      lessonTopic: 'IOS & Host CLI Basics (`ipconfig`, `ping`, `show`)',
      studySummary: 'Command-line inspection proves IP setup (`ipconfig`), reachability (`ping`), and port states (`show ip int brief`).',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'CONSOLE LAB · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Now that BSIT-Server is up, we need to program our Switches and Routers. Real Cisco gear does not have a mouse-click settings app—we configure it by typing text commands in the Command Line Interface (CLI).',
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'THEORY · IOS MODES & NO SHUTDOWN',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Think of Cisco IOS like entering a locked office: `enable` unlocks the door (`#`), `configure terminal` opens the settings desk (`(config)#`), and `interface gi0/0` picks one specific port. Crucial beginner rule: router ports start turned OFF for safety, so you MUST type `no shutdown` to turn a port ON!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · CISCO IOS CLI',
            title: 'TURNING ON A ROUTER PORT',
            visualKind: DialogueVisualKind.iosTerminal,
            rows: [
              DialogueExampleRow(tag: 'enable -> conf t', detail: 'Unlock admin mode, then enter global settings', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'interface gi0/0', detail: 'Pick port Gi0/0 to configure', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'no shutdown', detail: 'Turns the physical port ON (green link)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'You gave a router port its IP address, but the link stays red/down. Which command turns that Cisco port ON?',
          choices: [
            DialogueChoice(
              label: 'no shutdown',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Right! In Cisco IOS, "no" reverses a setting—so `no shutdown` means "stop shutting it down, turn it ON." Next stop: NOC Office (Lesson 3/3)!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'ipconfig /renew',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      '`ipconfig` is a Windows PC command for checking a PC\'s IP—it does not work on a Cisco router.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'exit',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      '`exit` only backs out of the menu without turning the port on. Router ports stay down until you type `no shutdown`!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'it_noc_office': RoomStoryEntry(
      roomId: 'it_noc_office',
      title: 'NOC OFFICE',
      npcId: 'marco',
      lessonTopic: 'Day 1 Checkpoint: IT Building Online',
      studySummary: 'Day 1 validates physical LAN cabling, server static IP `192.168.10.2/24`, IOS banner motd, and Core-R1 Gi0/0 gateway.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'NOC OPERATIONS · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'One last concept before the IT Final Boss: right now BSIT-Server can talk inside the IT Building, but it cannot reach BFPT or any other building yet because it doesn\'t know where the "exit door" is!',
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'THEORY · WHAT IS A DEFAULT GATEWAY?',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'A Default Gateway is simply the IP address of the Router port connected to your local room. Whenever a PC wants to send data OUTSIDE its own subnet, it hands the packet to the Default Gateway (`Core-R1 Gi0/0` = `192.168.10.1`) so the router can carry it to other buildings.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · DEFAULT GATEWAY',
            title: 'IT BUILDING EXIT DOOR',
            rows: [
              DialogueExampleRow(tag: 'CORE-R1 Gi0/0', detail: '192.168.10.1 /24 (The Router port for BSIT)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'BSIT-SERVER GW', detail: '192.168.10.1 (Points to Core-R1 Gi0/0)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'BANNER MOTD', detail: 'banner motd #IT Dept Only# (Login warning)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'If `Core-R1 Gi0/0` has IP `192.168.10.1`, what Default Gateway must `BSIT-Server` (`192.168.10.2`) use to reach other buildings?',
          choices: [
            DialogueChoice(
              label: '192.168.10.2 (its own IP address)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'If the server sets its exit door to *itself*, packets loop right back instead of going to the router!',
                ),
              ],
            ),
            DialogueChoice(
              label: '192.168.10.1 (Core-R1 Gi0/0)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'CH.2 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      'Clean! Head back to the Console Room Rack Workbench to beat the Day 1 Final Boss and unlock BFPT Building!',
                ),
              ],
            ),
            DialogueChoice(
              label: '255.255.255.0 (the subnet mask)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. MARCO DELA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marco.png',
                  text:
                      '`255.255.255.0` is a Subnet Mask (the street boundary rule), not a router IP address!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // ── ACT 2: BFPT BUILDING (CH.3 SEMI-BOSS + CH.4 FINAL BOSS) ──
    'bfpt_cold_entrance': RoomStoryEntry(
      roomId: 'bfpt_cold_entrance',
      title: 'COLD STORAGE ENTRANCE',
      npcId: 'liza',
      lessonTopic: 'Physical Layer: Bandwidth, Throughput & Attenuation',
      studySummary: 'Keep copper UTP under 100 m; thick steel walls block Wi-Fi, while motors inject EMI noise.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'BFPT LAB HEAD · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Thank goodness BSIT is back online! Here in BFPT Cold Storage, our freezer temperature alarms keep disconnecting. Why? Because network signals are real physical waves—and steel walls + heavy motors hurt them!',
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'THEORY · BANDWIDTH VS THROUGHPUT',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Bandwidth is like the speed limit on a highway (1000 Mbps max). Throughput is how fast cars *actually* move when there is fog or traffic! Electrical noise from freezer motors (EMI) and signal fading over long cables (Attenuation, max 100 meters for copper) slow real throughput way down.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · LAYER 1 LIMITS',
            title: 'BANDWIDTH VS THROUGHPUT',
            rows: [
              DialogueExampleRow(tag: 'BANDWIDTH', detail: 'Max theoretical cable speed (e.g. 1000 Mbps)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'THROUGHPUT', detail: 'Actual data delivered after noise & resends', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'UTP MAX RUN', detail: '100 meters max before signal weakens (Attenuation)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Why is actual Throughput lower than a 1000 Mbps cable\'s Bandwidth near freezer motors?',
          choices: [
            DialogueChoice(
              label: 'Electrical noise (EMI) and signal fading corrupt data so it must be resent.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Exactly! Next, visit Mang Tonyo in the Packaging Lab (Lesson 2/3) to see how twisted wires fight that noise.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because cold freezer air freezes software ports.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Software ports are just numbers in memory—temperature does not freeze them! The real culprit is electromagnetic noise (EMI) from motors.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because copper UTP cables work up to 10 kilometers.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Copper UTP only reaches 100 meters before fading! (Only Fiber Optic reaches kilometers.)',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'bfpt_packaging_lab': RoomStoryEntry(
      roomId: 'bfpt_packaging_lab',
      title: 'PACKAGING LAB',
      npcId: 'tonyo',
      lessonTopic: 'UTP Cabling, RJ-45 Pinouts & T568A/B Crimping',
      studySummary: 'T568A/B pin standards avoid crosstalk; Straight-Through keeps identical ends while Cross-Over swaps TX/RX pairs.',
      linkedFieldLabId: 'lab_t568b',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'CABLING TECH · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Ever wonder why an Ethernet cable is called UTP (Unshielded Twisted Pair)? Inside the plastic jacket are 8 tiny colored copper wires twisted into 4 pairs!',
        ),
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'THEORY · TWISTS & T568B PINOUT',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Twisting each pair cancels out electrical interference (Crosstalk) from neighboring wires. When we snap an RJ-45 plug onto the end, everyone follows a strict color map called T568B so both sides agree which pins send and receive.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · T568B PINOUT',
            title: 'PINS 1 TO 8 WIRE ORDER',
            visualKind: DialogueVisualKind.rj45Pinout,
            rows: [
              DialogueExampleRow(tag: 'PINS 1 - 2', detail: 'White/Orange, Orange (Transmit pair)', accentHex: 0xFFF97316),
              DialogueExampleRow(tag: 'PINS 3 & 6', detail: 'White/Green (3), Green (6) (Receive pair)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'PINS 4-5 & 7-8', detail: 'Blue pair (4-5) & Brown pair (7-8)', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'In the T568B wiring standard, which pins carry the Green pair?',
          choices: [
            DialogueChoice(
              label: 'Pins 1 and 2',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'In T568B, pins 1 and 2 are the Orange pair! (Green on 1-2 is the older T568A pattern.)',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Pins 3 and 6 (wrapping around Blue pins 4-5)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'CRIMPER LAB NEXT',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Nailed it! Now crimp a real RJ-45 plug in the T568B mini-game, then head to the Processing Floor.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Pins 7 and 8',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Pins 7 and 8 belong to the Brown pair! Green sits on 3 and 6.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'bfpt_processing_floor': RoomStoryEntry(
      roomId: 'bfpt_processing_floor',
      title: 'PROCESSING FLOOR',
      npcId: 'liza',
      lessonTopic: 'Data Link Layer: Frames, MAC & Duplex',
      studySummary: '48-bit MAC addresses guide Layer 2 frames; half vs full duplex mismatch triggers late collisions.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'BFPT PROCESSING FLOOR · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Our sorting sensor has a good cable now, yet it still drops readings! That brings us to Layer 2 (Data Link): every network card has a permanent factory-burned hardware ID called a MAC Address.',
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'THEORY · HALF VS FULL DUPLEX',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Layer 2 also controls *who can talk at once*. Half Duplex is a walkie-talkie (only one side speaks at a time). Full Duplex is a phone call (both sides speak and listen together). If the sensor runs Half Duplex while the switch runs Full Duplex, frames crash into each other (Collisions)!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · LAYER 2 DUPLEX',
            title: 'HALF VS FULL DUPLEX',
            rows: [
              DialogueExampleRow(tag: 'FULL DUPLEX', detail: 'Send & receive at the same time (0 collisions)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'HALF DUPLEX', detail: 'One-way at a time (walkie-talkie mode)', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'MAC ADDRESS', detail: 'Permanent 48-bit hardware ID on every NIC', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'What happens when a sensor is set to Half Duplex while the switch port is Full Duplex?',
          choices: [
            DialogueChoice(
              label: 'A duplex mismatch causes collisions and dropped data frames.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'CH.3 SEMI-BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Spot on! All 3 lessons are done. Head to the BFPT Repair Workshop Rack to beat the Chapter 3 Semi-Boss!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'The copper cable turns into fiber optic.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'A software setting never changes physical copper into glass fiber! Instead, mismatched timing causes frame collisions.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'The switch invents a new IPv6 address.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Duplex is a Layer 2 link-timing rule, completely separate from Layer 3 IPv6.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'bfpt_sensor_control': RoomStoryEntry(
      roomId: 'bfpt_sensor_control',
      title: 'SENSOR CONTROL ROOM',
      npcId: 'jessa',
      lessonTopic: 'Switch MAC Learning, Flooding & ARP',
      studySummary: 'ARP broadcasts resolve IPv4 to MAC; switches record source MACs per ingress port.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'JESSA',
          speakerRole: 'STUDENT TECH · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'Chapter 4 time! Ever wondered how a Switch knows which port a PC is plugged into without you telling it? Or how a PC learns another PC\'s MAC address when it only knows its IP?',
        ),
        DialoguePage(
          speakerName: 'JESSA',
          speakerRole: 'THEORY · ARP & MAC TABLE',
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'First, the PC shouts to everyone in the room: "Hey, who has IP 192.168.30.10? Tell me your MAC!"—that shout is called ARP. Second, whenever ANY frame enters a Switch, the Switch writes down the sender\'s MAC address and port in its MAC Table. If the Switch does not know the destination yet, it floods the frame out all other ports so the real owner can reply!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · ARP & MAC TABLE',
            title: 'HOW FRAMES FIND THE RIGHT PORT',
            rows: [
              DialogueExampleRow(tag: '1. ARP REQUEST', detail: 'Broadcast shout: "Who owns 192.168.30.10?"', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: '2. ARP REPLY', detail: 'Direct answer: "Me! My MAC is AA:BB:CC..."', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: '3. MAC TABLE', detail: 'Switch learns Source MAC -> Port automatically', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'JESSA',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'If a Switch receives a frame for a Destination MAC it has NEVER seen before, what does it do?',
          choices: [
            DialogueChoice(
              label: 'Deletes the frame immediately.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'JESSA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jessa.png',
                  text:
                      'If it deleted it, no new PC could ever talk! Instead, the switch floods it out all other ports so the target PC can hear it and answer.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Floods it out every other port so the owner can reply.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'JESSA',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/jessa.png',
                  text:
                      'Exactly! Once the owner replies, the Switch remembers its port forever. Head to the Repair Workshop (Lesson 2/3)!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Changes the IP address to 0.0.0.0.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'JESSA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jessa.png',
                  text:
                      'Switches only read Layer 2 MAC addresses—they never touch or rewrite IP addresses!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'bfpt_repair_workshop': RoomStoryEntry(
      roomId: 'bfpt_repair_workshop',
      title: 'REPAIR WORKSHOP',
      npcId: 'tonyo',
      lessonTopic: 'Bottom-Up Layer 1/2 Troubleshooting',
      studySummary: 'Check cables, power, and link status lights before hunting software or routing faults.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'MAINTENANCE BENCH · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'When a network breaks, beginners often panic and erase router configs first. Never do that! Always troubleshoot Bottom-Up: start at the physical wire and work upward.',
        ),
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'THEORY · BOTTOM-UP METHOD',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Why Bottom-Up? Because if a cable is unplugged or water-damaged (Layer 1), NO software fix at Layer 3 or Layer 7 will ever work! Check power and green link lights first, then Layer 2 port settings, and only then check Layer 3 IP addresses.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · BOTTOM-UP FLOW',
            title: 'LAYER 1 -> LAYER 2 -> LAYER 3',
            rows: [
              DialogueExampleRow(tag: 'STEP 1 (L1)', detail: 'Power ON? Green link LED? Right cable type?', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'STEP 2 (L2)', detail: 'Port enabled? Duplex & MAC table clean?', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'STEP 3 (L3)', detail: 'Correct IP, Subnet Mask, and Gateway?', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Where do you always start in Bottom-Up troubleshooting?',
          choices: [
            DialogueChoice(
              label: 'Layer 1 Physical (power, cable type, green link lights).',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Smart! Always check power and cables first. Head to the Quality Control Lab for Lesson 3/3.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Layer 7 Application (reinstall the web browser).',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Layer 7 is the *top* of the stack! Bottom-Up always starts at Layer 1 Physical.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Wipe all router configurations immediately.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MANG TONYO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tonyo.png',
                  text:
                      'Never erase configs before checking if the cable is even plugged in!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'bfpt_qc_lab': RoomStoryEntry(
      roomId: 'bfpt_qc_lab',
      title: 'QUALITY CONTROL LAB',
      npcId: 'liza',
      lessonTopic: 'Day 2 Checkpoint: BFPT Cold Chain Online',
      studySummary: 'BFPT telemetry runs over a `/26` subnet (`255.255.255.192`) once the physical uplink and Layer 1/2 sensor link recover.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'QUALITY CONTROL LAB · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Last lesson before the BFPT Final Boss! BFPT only has around 30 chiller sensors, so giving it a giant 254-IP `/24` network wastes addresses. Instead, we slice a smaller `/26` subnet.',
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'THEORY · WHAT /26 MEANS',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'An IPv4 address has 32 bits total (4 groups of 8). `/26` means the first 26 bits are locked as the network name, leaving 6 bits for hosts (`2^6 - 2 = 62` usable devices). Those 2 extra bits in the last octet (`128 + 64`) give a Subnet Mask of `255.255.255.192`.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · /26 SUBNET',
            title: '192.168.30.0/26 RANGE',
            visualKind: DialogueVisualKind.binaryBits,
            rows: [
              DialogueExampleRow(tag: 'SUBNET MASK', detail: '255.255.255.192  (128 + 64 = 192 -> 62 usable IPs)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'CORE-R1 Gi0/2', detail: '192.168.30.1  (Gateway for BFPT)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'BFPT HOSTS', detail: 'BFPT-PC1 (.10) & BFPT-Sensor (.20)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Which Subnet Mask matches a `/26` network?',
          choices: [
            DialogueChoice(
              label: '255.255.255.0',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      '`255.255.255.0` is `/24` (24 locked bits = 254 hosts). `/26` locks 2 more bits (`128 + 64 = 192`).',
                ),
              ],
            ),
            DialogueChoice(
              label: '255.255.255.192',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'CH.4 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      'Spot on! Return to the BFPT Repair Workshop Rack to beat the Day 2 Final Boss and unlock BTLED!',
                ),
              ],
            ),
            DialogueChoice(
              label: '255.255.255.252',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. LIZA MAGSAYSAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/liza.png',
                  text:
                      '`255.255.255.252` is `/30`, which only holds 2 usable IPs (used between two routers).',
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // ── ACT 3: BTLED BUILDING (CH.5 SEMI-BOSS + CH.6 FINAL BOSS) ──
    'btled_math_lab': RoomStoryEntry(
      roomId: 'btled_math_lab',
      title: 'MATH LAB',
      npcId: 'jay',
      lessonTopic: 'Binary, Decimal & Hexadecimal Number Systems',
      studySummary: 'IPv4 octets use 8 binary bits (`128..1`); MAC and IPv6 segments encode 4-bit hex nibbles (`0..F`).',
      linkedFieldLabId: 'lab_binary_subnet',
      dialoguePages: [
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'BTLED STUDENT · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              'Welcome to BTLED! Computers do not actually understand decimal numbers like `192`. Under the hood, every IP number is just 8 tiny ON/OFF switches called Binary Bits!',
        ),
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'THEORY · 8-BIT WEIGHTS',
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              'Each switch has a fixed value starting from the left: `128, 64, 32, 16, 8, 4, 2, 1`. To build a number, just flip ON (`1`) the switches you want and add them up! For example, turning ON `128` and `64` gives `128 + 64 = 192` (`11000000`).',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · 8-BIT BINARY',
            title: 'CONVERTING 192 TO BINARY',
            visualKind: DialogueVisualKind.binaryBits,
            rows: [
              DialogueExampleRow(tag: 'BIT WEIGHTS', detail: '128 | 64 | 32 | 16 | 8 | 4 | 2 | 1', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: '192 = 128 + 64', detail: '1     1    0    0   0   0   0   0  -> 11000000', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'HEX 0xFF', detail: '1111 1111 = 255 (short-hand for MAC & IPv6)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              'Using the 8 bit weights (`128, 64, 32, 16, 8, 4, 2, 1`), what decimal number does `11000000` equal?',
          choices: [
            DialogueChoice(
              label: '192 (128 + 64)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'JAY',
                  speakerRole: 'BINARY LAB NEXT',
                  portraitAsset: 'assets/images/portraits/jay.png',
                  text:
                      'Nailed it! Try flipping the switches yourself in the 8-Bit Binary Decoder mini-game, then visit Ma\'am Rowena in the Teaching Lab.',
                ),
              ],
            ),
            DialogueChoice(
              label: '255 (all 8 bits ON)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'JAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jay.png',
                  text:
                      '255 means all 8 switches are ON (`11111111`). Here only the first two (`128` and `64`) are `1`!',
                ),
              ],
            ),
            DialogueChoice(
              label: '128 (only first bit ON)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'JAY',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jay.png',
                  text:
                      '128 is `10000000`. Notice the second digit is also `1`, so add `64` to get `192`!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'btled_teaching_lab': RoomStoryEntry(
      roomId: 'btled_teaching_lab',
      title: 'TEACHING LAB',
      npcId: 'rowena',
      lessonTopic: 'IPv4 Subnetting (`/26`, `/24`, `/30`) & FLSM/VLSM',
      studySummary: 'A `/26` mask (`255.255.255.192`) yields 62 host IPs; a `/30` (`255.255.255.252`) fits 2 router link IPs.',
      ghostClueId: 'clue_2_dhcp',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'SUBNETTING INSTRUCTOR · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Good, you know binary! Now here is why we use it: Variable Length Subnet Masking (VLSM) lets us cut custom-sized networks so no IP addresses go to waste. Also, check `BTLED-PC1`—a mysterious fake server offered it `192.168.99.254` (Ghost Clue #2!).',
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'THEORY · 2^h - 2 FORMULA',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Why subtract 2 in `2^h - 2`? Because every subnet reserves 2 special addresses: the very first IP (the Network ID) and the very last IP (the Broadcast address). So a `/30` leaves 2 host bits: `2^2 - 2 = 2` usable IPs—perfect for a wire between 2 routers!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · VLSM SIZING',
            title: 'MATCHING MASK TO HOST COUNT',
            visualKind: DialogueVisualKind.binaryBits,
            rows: [
              DialogueExampleRow(tag: '/24 (.0)', detail: '8 host bits -> 254 usable hosts (Large Lab)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: '/26 (.192)', detail: '6 host bits -> 62 usable hosts (BFPT Wing)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: '/30 (.252)', detail: '2 host bits -> 2 usable hosts (Router-to-Router)', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Why do we use a `/30` mask (`255.255.255.252`) on the link between `Core-R1` and `BTLED-R2`?',
          choices: [
            DialogueChoice(
              label: 'It gives 254 IP addresses for student PCs.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      '254 IPs is a `/24` network. A `/30` leaves only 2 host bits (`2^2 - 2 = 2` usable IPs).',
                ),
              ],
            ),
            DialogueChoice(
              label: 'A link between two routers only needs 2 usable IPs.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Precisely! Zero wasted addresses. Head to Sir Benjie in the Router Workshop (Lesson 3/3).',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because routers refuse `/24` masks.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Routers handle `/24` fine, but putting a `/24` on a 2-router link wastes 252 IP addresses!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'btled_router_workshop': RoomStoryEntry(
      roomId: 'btled_router_workshop',
      title: 'ROUTER WORKSHOP',
      npcId: 'benjie',
      lessonTopic: 'Routers, Default Gateways, ICMP & IPv6 Basics',
      studySummary: 'Routers join separate IP subnets; point-to-point router uplinks use Cross-Over cables and `/30` masks.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'ROUTER TECH · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'Lightning charred our workshop router, cutting BTLED off from the rest of campus! When we install spare `BTLED-R2`, we also test reachability using ICMP (`ping`) and prepare for IPv6.',
        ),
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'THEORY · ICMP PING & IPV6',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              '`ping` uses a protocol called ICMP to send a tiny "Are you alive?" Echo Request and wait for an Echo Reply. And because the world is running out of 32-bit IPv4 addresses, IPv6 uses 128-bit hexadecimal addresses (like `2001:db8::1/64`) so billions of devices never run out!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · ROUTER UPLINK & IPV6',
            title: 'CONNECTING TWO ROUTERS',
            rows: [
              DialogueExampleRow(tag: 'CABLE TYPE', detail: 'Router <-> Router = Cross-Over (same devices)', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'ICMP PING', detail: 'Echo Request -> Echo Reply tests Layer 3 path', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'IPV6 CLI', detail: 'ipv6 unicast-routing + ipv6 address 2001:db8::1/64', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'SIR BENJIE ALCANTARA',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'Which cable connects `Core-R1 Gi0/3` directly to `BTLED-R2 Gi0/0`?',
          choices: [
            DialogueChoice(
              label: 'Copper Cross-Over (two identical router devices)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR BENJIE ALCANTARA',
                  speakerRole: 'CH.5 SEMI-BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/benjie.png',
                  text:
                      'Right! All 3 lessons complete. Open the Router Workshop Rack to take on the Chapter 5 Semi-Boss!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Straight-Through UTP',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR BENJIE ALCANTARA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/benjie.png',
                  text:
                      'Straight-Through is for *unlike* devices (PC-to-Switch or Router-to-Switch). Two routers wired directly together are identical devices!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Console Rollover',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR BENJIE ALCANTARA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/benjie.png',
                  text:
                      'Console is only for typing setup commands from a PC, not carrying routed network traffic.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'btled_transport_room': RoomStoryEntry(
      roomId: 'btled_transport_room',
      title: 'TRANSPORT ROOM',
      npcId: 'aileen',
      lessonTopic: 'Transport Layer: TCP, UDP & Well-Known Ports',
      studySummary: 'TCP provides ordered delivery via 3-way handshakes (`80`, `443`, `22`); UDP keeps latency low (`53`, `67/68`).',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MA\'AM AILEEN DIZON',
          speakerRole: 'TRANSPORT COORDINATOR · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/aileen.png',
          text:
              'Chapter 6! When one server runs a website, a file transfer, AND a login shell at once, how does it keep them separate? By using Port Numbers at Layer 4 (Transport)!',
        ),
        DialoguePage(
          speakerName: 'MA\'AM AILEEN DIZON',
          speakerRole: 'THEORY · TCP VS UDP',
          portraitAsset: 'assets/images/portraits/aileen.png',
          text:
              'Layer 4 has two delivery trucks: TCP is registered mail—it shakes hands (`SYN, SYN-ACK, ACK`) and resends any lost piece so web pages and SSH commands arrive 100% intact. UDP is a live radio broadcast—no handshake, zero waiting, ideal for quick DNS lookups or live voice.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · TCP VS UDP',
            title: 'PICKING THE RIGHT TRANSPORT',
            visualKind: DialogueVisualKind.osiStack,
            rows: [
              DialogueExampleRow(tag: 'TCP (RELIABLE)', detail: 'HTTP (80), HTTPS (443), SSH (22), FTP (21)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'UDP (FAST)', detail: 'DNS lookups (53), DHCP (67/68), Live Voice', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MA\'AM AILEEN DIZON',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/aileen.png',
          text:
              'Why does remote CLI management (SSH, Port 22) use TCP instead of UDP?',
          choices: [
            DialogueChoice(
              label: 'Because typed commands need guaranteed, in-order delivery.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM AILEEN DIZON',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/aileen.png',
                  text:
                      'Exactly! Losing or scrambling even one letter in a router command would break everything. Head to Services Lab (Lesson 2/3)!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because UDP cannot carry numbers.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM AILEEN DIZON',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/aileen.png',
                  text:
                      'UDP can carry any data, it just does not check if packets arrived in order or got lost.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because TCP skips IP addresses.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM AILEEN DIZON',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/aileen.png',
                  text:
                      'TCP still rides inside Layer 3 IP packets—it just adds reliability and Port numbers at Layer 4!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'btled_services_lab': RoomStoryEntry(
      roomId: 'btled_services_lab',
      title: 'SERVICES LAB',
      npcId: 'cesar',
      lessonTopic: 'Application Layer: HTTP, DNS, DHCP, FTP & Email',
      studySummary: 'DNS turns `enroll.oroquieta.edu.ph` into `192.168.10.2`; DHCP automates IPv4 leases via DORA.',
      linkedFieldLabId: 'lab_port_matcher',
      dialoguePages: [
        DialoguePage(
          speakerName: 'SIR CESAR',
          speakerRole: 'WEB ADMIN · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/cesar.png',
          text:
              'Students are trying to open `enroll.oroquieta.edu.ph` for enrollment, and it says "Site Cannot Be Reached"—even though `ping 192.168.10.2` works! Why?',
        ),
        DialoguePage(
          speakerName: 'SIR CESAR',
          speakerRole: 'THEORY · DNS & DHCP',
          portraitAsset: 'assets/images/portraits/cesar.png',
          text:
              'Computers only connect to IP numbers, never English words! DNS (Port 53) is the internet\'s phonebook: it translates `enroll.oroquieta.edu.ph` into `192.168.10.2`. Meanwhile, DHCP (Ports 67/68) automatically hands out IP addresses to student PCs using 4 steps: Discover, Offer, Request, Ack (DORA).',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · L7 SERVICES',
            title: 'CORE CAMPUS SERVERS',
            visualKind: DialogueVisualKind.osiStack,
            rows: [
              DialogueExampleRow(tag: 'DNS (PORT 53)', detail: 'Phonebook: enroll.oroquieta.edu.ph -> 192.168.10.2', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'DHCP (67/68)', detail: 'Auto-IP: Discover -> Offer -> Request -> Ack', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'HTTP/S (80/443)', detail: 'Delivers campus web portal pages', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'SIR CESAR',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/cesar.png',
          text:
              'If `ping 192.168.10.2` works, but typing `enroll.oroquieta.edu.ph` fails, which service is broken?',
          choices: [
            DialogueChoice(
              label: 'DNS (Domain Name-to-IP lookup)',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR CESAR',
                  speakerRole: 'PORT MATCHER LAB NEXT',
                  portraitAsset: 'assets/images/portraits/cesar.png',
                  text:
                      'Bingo! Complete the Port & Service Matcher mini-game, then visit Ma\'am Rowena in the Security Lab.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Ethernet Layer 1 cable',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR CESAR',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cesar.png',
                  text:
                      'If `ping 192.168.10.2` already worked, the cable and IP path are healthy—only the name-to-IP lookup failed!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'FTP (File Transfer)',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'SIR CESAR',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cesar.png',
                  text:
                      'FTP only transfers files on ports 20/21. Translating domain names into IPs is the job of DNS (Port 53).',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'btled_security_lab': RoomStoryEntry(
      roomId: 'btled_security_lab',
      title: 'SECURITY LAB',
      npcId: 'rowena',
      lessonTopic: 'Day 3 Checkpoint: Device Hardening & Act I Clear',
      studySummary: 'Lock routers with `enable secret`, SSHv2 (`crypto key generate rsa`), and UDP DNS before entering Act II.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'SECURITY LAB · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Final lesson of Networking 1! Right now, anyone who connects to our routers can see or change settings—and old Telnet sends passwords as readable plaintext across the wire!',
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'THEORY · HARDENING & SSHV2',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'We lock routers in two steps: first, `enable secret` scrambles (hashes) the admin password. Second, we replace plaintext Telnet (Port 23) with SSHv2 (Port 22), which encrypts every keystroke so eavesdroppers only see unreadable gibberish.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · DEVICE HARDENING',
            title: 'SECURING CISCO IOS',
            visualKind: DialogueVisualKind.iosTerminal,
            rows: [
              DialogueExampleRow(tag: 'enable secret', detail: 'Hashes privileged EXEC admin password', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'ip ssh version 2', detail: 'Encrypts remote CLI (replaces Telnet)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'transport input ssh', detail: 'Blocks insecure Telnet logins', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Why do network engineers replace Telnet (Port 23) with SSHv2 (Port 22)?',
          choices: [
            DialogueChoice(
              label: 'Telnet sends passwords in plaintext; SSHv2 encrypts the session.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'CH.6 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Well done! Head to the Services Lab Rack to defeat the Act I Final Boss (Chapter 6) and unlock Registrar Building!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because Telnet only works on wireless networks.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'Telnet works on wired cables too, but anyone sniffing traffic can read your password word-for-word!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because SSH disables subnet masks.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MA\'AM ROWENA PASCUAL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/rowena.png',
                  text:
                      'SSH only secures remote login sessions; it never changes IP subnetting.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // ── ACT 4: REGISTRAR BUILDING (CH.7 SEMI-BOSS + CH.8 FINAL BOSS) ──
    'reg_records_room': RoomStoryEntry(
      roomId: 'reg_records_room',
      title: 'RECORDS ROOM',
      npcId: 'lito',
      lessonTopic: 'VLANs: Isolating Staff, Students & Printers',
      studySummary: 'VLANs split one physical switch into separate broadcast domains so kiosk traffic never sees staff grades.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'STUDENT ASSISTANT · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Welcome to Act II: Make It Scale! Right now in Registrar, public student kiosks are plugged into the exact same switch network (VLAN 1) as private Staff grade computers—meaning anyone at a kiosk could spy on staff traffic!',
        ),
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'THEORY · WHAT IS A VLAN?',
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Instead of buying three separate switches, a VLAN (Virtual LAN) puts invisible walls *inside* one physical switch! Ports in VLAN 10 (Staff) can only talk to VLAN 10, while VLAN 20 (Students) and VLAN 30 (Printers) stay completely separated.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · VLAN SEGMENTATION',
            title: 'REGISTRAR VLAN PLAN',
            visualKind: DialogueVisualKind.vlanTrunk,
            rows: [
              DialogueExampleRow(tag: 'VLAN 10 (STAFF)', detail: '192.168.10.x / Private Grade Records', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'VLAN 20 (STUDENT)', detail: '192.168.20.x / Public Lobby Kiosks', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'VLAN 30 (PRINTER)', detail: '192.168.30.x / Receipt Printers', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Why do we put Staff PCs in VLAN 10 and Student Kiosks in VLAN 20 on the same switch?',
          choices: [
            DialogueChoice(
              label: 'To isolate broadcasts and protect sensitive staff data.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'LITO',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/lito.png',
                  text:
                      'Exactly! Next, head to the Wiring Closet (Lesson 2/3) to see how multiple VLANs cross one uplink cable.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because switches only allow 1 MAC address per VLAN.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'LITO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/lito.png',
                  text:
                      'A single VLAN can hold hundreds of MAC addresses! We separate VLANs to isolate traffic and keep staff data safe from public kiosks.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'To stretch copper cables past 100 meters.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'LITO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/lito.png',
                  text:
                      'VLANs are a software grouping rule inside switches; they never change physical cable distance limits.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'reg_wiring_closet': RoomStoryEntry(
      roomId: 'reg_wiring_closet',
      title: 'WIRING CLOSET',
      npcId: 'vic',
      lessonTopic: 'IEEE 802.1Q Trunking & Native VLANs',
      studySummary: '802.1Q trunks carry multiple tagged VLANs across switches; shift native VLAN off VLAN 1 for safety.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'REGISTRAR IT OFFICER · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Now that we have 3 VLANs, do we have to run 3 separate cables between every switch in the building? Thankfully, no! That is why 802.1Q Trunking exists.',
        ),
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'THEORY · ACCESS VS TRUNK PORTS',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'An Access Port belongs to 1 VLAN (for a PC or Printer). A Trunk Port (`switchport mode trunk`) is a multi-lane highway between switches: it stamps a tiny 802.1Q color-tag ("VLAN 10" or "VLAN 20") onto each frame so all VLANs share one cable without mixing! We also move the default Native VLAN off VLAN 1 (to VLAN 99) for safety.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · 802.1Q TRUNK',
            title: 'TRUNK PORT COMMANDS',
            visualKind: DialogueVisualKind.vlanTrunk,
            rows: [
              DialogueExampleRow(tag: 'switchport mode trunk', detail: 'Stamps 802.1Q VLAN tags on shared uplinks', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'native vlan 99', detail: 'Moves untagged traffic off default VLAN 1', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'show interfaces trunk', detail: 'Verifies which VLANs are riding the trunk', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'What does `switchport mode trunk` let a switch port carry?',
          choices: [
            DialogueChoice(
              label: 'Only VLAN 1 untagged frames.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      'A single-VLAN port is an *Access* port. A *Trunk* port carries multiple 802.1Q-tagged VLANs over one link!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Multiple 802.1Q-tagged VLANs across one shared cable.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      'Clean! Now head to the Front Counter (Lesson 3/3) to lock down switch ports against rogue laptops.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Only OSPF routing updates.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      '802.1Q trunking is Layer 2 VLAN tagging between switches, not Layer 3 OSPF routing.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'reg_front_counter': RoomStoryEntry(
      roomId: 'reg_front_counter',
      title: 'FRONT COUNTER',
      npcId: 'cora',
      lessonTopic: 'Switch Port Security & Sticky MAC Limits',
      studySummary: 'Port Security restricts learned MAC counts per port (`maximum 1`, `sticky`, `violation restrict`).',
      ghostClueId: 'clue_3_portsec',
      linkedFieldLabId: 'lab_vlan_mac_sorter',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'CAMPUS REGISTRAR · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Good timing! Someone unplugged our lobby kiosk and plugged in a strange laptop (`000c.2999.bad1`)—that same Ghost MAC from BSIT! Logging Ghost Clue #3. How do we stop strangers from hijacking wall jacks?',
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'THEORY · PORT SECURITY',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'With Switch Port Security! Think of it like a bouncer checking IDs at a door: `maximum 1` says only 1 hardware MAC address is allowed on that port, and `mac-address sticky` memorizes our legitimate PC\'s MAC. If an unknown device plugs in, the switch blocks it immediately!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · PORT SECURITY',
            title: 'LOCKING DOWN ACCESS PORTS',
            visualKind: DialogueVisualKind.iosTerminal,
            rows: [
              DialogueExampleRow(tag: 'switchport port-security', detail: 'Turns on MAC-address checking on that port', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'maximum 1', detail: 'Allows only 1 trusted device MAC', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'mac-address sticky', detail: 'Memorizes the real kiosk MAC automatically', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'If a port has `switchport port-security maximum 1` and a stranger plugs in a second unknown laptop, what happens?',
          choices: [
            DialogueChoice(
              label: 'Port Security triggers a violation and blocks the unauthorized MAC.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'VLAN LAB NEXT -> CH.7 SEMI-BOSS',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Right! Complete the VLAN & Rogue Port Sorter mini-game, then challenge the Wiring Closet Rack (Ch.7 Semi-Boss)!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'The switch deletes all VLANs.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Port Security only blocks the violating port—it never erases your VLAN setup.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'It raises the maximum MAC limit to 2 automatically.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'That would defeat security! `maximum 1` is a strict limit that triggers a security block when exceeded.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'reg_server_room': RoomStoryEntry(
      roomId: 'reg_server_room',
      title: 'REGISTRAR SERVER ROOM',
      npcId: 'vic',
      lessonTopic: 'Inter-VLAN Routing (Router-on-a-Stick)',
      studySummary: 'Router subinterfaces (`Gi0/1.10`, `encapsulation dot1Q 10`) route packets between VLANs over one link.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'REGISTRAR SERVER ROOM · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Chapter 8 begins! Our VLAN walls worked *too* well: Staff in VLAN 10 now cannot print to the Printers in VLAN 30! Remember: devices in different VLANs live on different subnets, so they need a Layer 3 Router to cross between them.',
        ),
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'THEORY · ROUTER-ON-A-STICK',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Instead of plugging 3 separate cables into the router, Router-on-a-Stick splits ONE physical router port (`Gi0/1`) into virtual subinterfaces (`Gi0/1.10`, `Gi0/1.20`, `Gi0/1.30`). Each subinterface uses `encapsulation dot1Q <vlan>` so it acts as the Default Gateway for that VLAN!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · ROUTER-ON-A-STICK',
            title: 'SUBINTERFACES PER VLAN',
            visualKind: DialogueVisualKind.vlanTrunk,
            rows: [
              DialogueExampleRow(tag: 'int gi0/1.10', detail: 'encapsulation dot1Q 10 -> 192.168.10.1', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'int gi0/1.20', detail: 'encapsulation dot1Q 20 -> 192.168.20.1', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'PARENT Gi0/1', detail: 'Must have "no shutdown" on main port', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MR. VIC RAMOS',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'Which command tells router subinterface `Gi0/1.20` to handle frames tagged for VLAN 20?',
          choices: [
            DialogueChoice(
              label: 'switchport access vlan 20',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      '`switchport` commands only work on Layer 2 Switches! On a Router subinterface, you must use `encapsulation dot1Q`.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'encapsulation dot1Q 20',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      'Spot on! Head to the Archive Room (Lesson 2/3) to learn how we prevent infinite loops when adding backup cables.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'ip route 20.0.0.0',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. VIC RAMOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/vic.png',
                  text:
                      '`ip route` adds a Layer 3 routing entry; it does not read 802.1Q VLAN tags on a subinterface.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'reg_archive_room': RoomStoryEntry(
      roomId: 'reg_archive_room',
      title: 'ARCHIVE ROOM',
      npcId: 'cora',
      lessonTopic: 'Spanning Tree Protocol (RSTP) & EtherChannel',
      studySummary: 'Rapid PVST+ stops broadcast loops across redundant switch cables; LACP bundles links into one channel.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'ARCHIVE ROOM · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'During enrollment rush, we plugged a second backup cable between two switches so a cut wire wouldn\'t crash Registrar—and the whole switch froze! Why? Because Layer 2 frames have no timer, so broadcasts spun in a circle forever (a Broadcast Storm)!',
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'THEORY · RSTP & ETHERCHANNEL',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'We solve loops in two ways. First, Spanning Tree (`spanning-tree mode rapid-pvst`) automatically puts one redundant link on standby (Blocking) until the main cable fails. Second, LACP EtherChannel (`channel-group 1 mode active`) bundles two cables together so switches treat them as ONE super-fast cable with zero loop!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · RSTP & LACP',
            title: 'REDUNDANCY WITHOUT LOOPS',
            visualKind: DialogueVisualKind.vlanTrunk,
            rows: [
              DialogueExampleRow(tag: 'Rapid PVST+', detail: 'Blocks 1 backup link to stop broadcast storms', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'LACP BUNDLE', detail: 'Combines 2 cables into 1 faster logical link', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'What problem does Spanning Tree Protocol (`rapid-pvst`) prevent when switches have backup cables?',
          choices: [
            DialogueChoice(
              label: 'Infinite Layer 2 broadcast storms and switching loops.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Exactly! Head to the Enrollment Hall for Lesson 3/3 before the Registrar Final Boss.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Weak 2.4 GHz Wi-Fi signal.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'STP runs on wired Ethernet switches to prevent cable loops, not wireless radio.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Forgotten router enable passwords.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Passwords are login security; STP prevents Layer 2 switching loops.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'reg_enrollment_hall': RoomStoryEntry(
      roomId: 'reg_enrollment_hall',
      title: 'ENROLLMENT HALL',
      npcId: 'cora',
      lessonTopic: 'Day 4 Checkpoint: Enrollment Queues Active',
      studySummary: 'Registrar hosts reach `enroll.oroquieta.edu.ph` with sticky port security, VLAN separation, Rapid PVST+, and LACP EtherChannel.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'ENROLLMENT HALL · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Hundreds of students are queuing for enrollment right now. Before the Registrar Final Boss, let\'s check how we verify all our Layer 2 protections in Cisco IOS.',
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'THEORY · VERIFYING SWITCHING',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Always verify your work with `show` commands: `show vlan brief` confirms VLANs 10/20/30, `show spanning-tree` confirms Rapid PVST+ loop protection, and `show port-security` proves unauthorized laptops are blocked.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · VERIFYING L2 CORE',
            title: 'REGISTRAR CHECKPOINT COMMANDS',
            visualKind: DialogueVisualKind.vlanTrunk,
            rows: [
              DialogueExampleRow(tag: 'show vlan brief', detail: 'Confirms VLAN 10, 20, 30 exist', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'show spanning-tree', detail: 'Confirms Rapid PVST+ loop guard active', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'show port-security', detail: 'Confirms sticky MAC protection', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Why is LACP EtherChannel useful between two busy core switches?',
          choices: [
            DialogueChoice(
              label: 'It bundles multiple cables into one high-bandwidth link without loops.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'CH.8 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'Clean! Open the Registrar Server Room Rack to beat the Day 4 Final Boss and unlock Admin Building!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'It shuts down all switch ports during enrollment.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'EtherChannel keeps all bundled links active so traffic shares the extra speed!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'It replaces DNS domain names.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ATE CORA VILLANUEVA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/cora.png',
                  text:
                      'LACP combines physical switch links at Layer 2; DNS handles domain names at Layer 7.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // ── ACT 5: ADMIN BUILDING (CH.9 SEMI-BOSS + CH.10 FINAL BOSS) ──
    'admin_server_closet': RoomStoryEntry(
      roomId: 'admin_server_closet',
      title: 'SERVER CLOSET',
      npcId: 'grace',
      lessonTopic: 'DHCPv4 Relay (`ip helper-address`) & IPv6 SLAAC',
      studySummary: '`ip helper-address` forwards DHCPv4 Discover broadcasts across subnets to a central DHCP server.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'ACCOUNTING HEAD · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Welcome to Admin Building! We have 50 office laptops that need automatic IP addresses via DHCP—but our DHCP server sits way back in the BSIT Building!',
        ),
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'THEORY · DHCP RELAY & SLAAC',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'When a laptop asks for an IP, it shouts a Broadcast ("Anyone have an IP?"). Routers normally block broadcasts so they do not flood the whole campus! Adding `ip helper-address 192.168.10.2` tells `Admin-R3` to forward that request straight to BSIT-Server. Also, we use `ip dhcp excluded-address` so DHCP never hands out IPs already reserved for printers or routers! (For IPv6, devices can auto-configure themselves using SLAAC.)',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · DHCPV4 & SLAAC',
            title: 'AUTOMATIC IP ASSIGNMENT',
            rows: [
              DialogueExampleRow(tag: 'ip dhcp excluded-address', detail: 'Protects static Server/Router IPs from conflicts', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'ip helper-address 192.168.10.2', detail: 'Forwards DHCP requests across subnets to BSIT', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'IPv6 SLAAC', detail: 'IPv6 hosts auto-build IPs from Router Ads', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Why do we configure `ip dhcp excluded-address` before turning on a DHCPv4 pool?',
          choices: [
            DialogueChoice(
              label: 'So DHCP never hands out static IPs already used by routers or servers.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'Exactly! Avoiding duplicate-IP conflicts saves the whole office. Head to the Conference Room (Lesson 2/3) for Wireless LANs.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'To erase the router\'s routing table.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'Excluded addresses only tell DHCP which IPs to skip when handing out leases to PCs.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because DHCPv4 only works on IPv6.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'DHCPv4 is for IPv4 addresses; IPv6 uses SLAAC or DHCPv6.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'admin_conference_room': RoomStoryEntry(
      roomId: 'admin_conference_room',
      title: 'CONFERENCE ROOM',
      npcId: 'jo',
      lessonTopic: 'Wireless LANs: Channels 1/6/11, WPA2 & Rogue APs',
      studySummary: 'Separate 2.4 GHz APs onto channels 1, 6, 11, bind SSIDs to VLANs with WPA2-AES, and flag rogue BSSIDs.',
      ghostClueId: 'clue_4_ssid',
      linkedFieldLabId: 'lab_wifi_acl',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ENGR. JO',
          speakerRole: 'WIRELESS CONTRACTOR · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/jo.png',
          text:
              'Admin video calls keep stuttering! Worse, my scanner caught a fake open Wi-Fi named `FREE_OROQUIETA_TEST` using that same Ghost hardware `000c.29` (Ghost Clue #4!). Let\'s fix our wireless airwaves.',
        ),
        DialoguePage(
          speakerName: 'ENGR. JO',
          speakerRole: 'THEORY · WI-FI CHANNELS & WPA2',
          portraitAsset: 'assets/images/portraits/jo.png',
          text:
              '2.4 GHz Wi-Fi channels overlap like wide radio stations—if two nearby Access Points use Channel 1 and Channel 3, they talk over each other! Only Channels 1, 6, and 11 sit completely apart. And always lock Wi-Fi with WPA2-AES encryption rather than Open Wi-Fi.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · 2.4 GHZ WI-FI',
            title: 'CLEAN CHANNELS & SECURITY',
            visualKind: DialogueVisualKind.wifiSpectrum,
            rows: [
              DialogueExampleRow(tag: 'CHANNELS 1, 6, 11', detail: 'Only 3 non-overlapping 2.4 GHz channels', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'WPA2-AES', detail: 'Strong encryption (never leave Admin Wi-Fi Open)', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'ROGUE AP', detail: 'Fake SSID broadcasting with OUI 000c.29', accentHex: 0xFFF87171),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'ENGR. JO',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/jo.png',
          text:
              'Which three 2.4 GHz Wi-Fi channels NEVER overlap with each other?',
          choices: [
            DialogueChoice(
              label: 'Channels 1, 2, and 3',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. JO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jo.png',
                  text:
                      'Each channel spills into its neighbors, so 1, 2, and 3 collide heavily!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Channels 1, 6, and 11',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. JO',
                  speakerRole: 'WI-FI LAB NEXT',
                  portraitAsset: 'assets/images/portraits/jo.png',
                  text:
                      'Clean! Complete the Wi-Fi & Traffic Inspector mini-game, then visit Mr. Tomas in the Mailroom.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Channels 4, 8, and 12',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'ENGR. JO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/jo.png',
                  text:
                      '4 and 8 still overlap slightly, and 12 is not a standard non-overlapping trio. The clean trio is always 1, 6, and 11!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'admin_mailroom': RoomStoryEntry(
      roomId: 'admin_mailroom',
      title: 'MAILROOM',
      npcId: 'tomas',
      lessonTopic: 'Static, Default & Floating Static Routes',
      studySummary: 'Install bidirectional static routes plus a `0.0.0.0/0` default gateway (`AD 1`) and backup floating route (`AD 5`).',
      ghostClueId: 'clue_5_route',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MR. TOMAS DELA PENA',
          speakerRole: 'ISP TECHNICIAN · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/tomas.png',
          text:
              'All campus internet traffic hits my ISP edge here—and right now it is falling into a black hole! Someone injected a fake Default Route pointing to `192.168.99.254` (Ghost Clue #5!).',
        ),
        DialoguePage(
          speakerName: 'MR. TOMAS DELA PENA',
          speakerRole: 'THEORY · DEFAULT & FLOATING ROUTES',
          portraitAsset: 'assets/images/portraits/tomas.png',
          text:
              'A Default Route (`0.0.0.0 0.0.0.0`) is the "catch-all" exit for any unknown internet IP. Every route has a trust score called Administrative Distance (AD)—lower wins! A normal static route has `AD 1`. A Floating Static backup route uses a higher AD (like `5`) so it stays asleep until the main ISP line drops!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · STATIC & FLOATING ROUTES',
            title: 'ADMIN-R3 EDGE ROUTING',
            rows: [
              DialogueExampleRow(tag: 'DEFAULT ROUTE', detail: 'ip route 0.0.0.0 0.0.0.0 203.177.12.1 (AD 1)', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'FLOATING BACKUP', detail: 'ip route 0.0.0.0 0.0.0.0 <backup> 5 (AD 5)', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'ROGUE ROUTE', detail: 'Delete 192.168.99.254 black hole!', accentHex: 0xFFF87171),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MR. TOMAS DELA PENA',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/tomas.png',
          text:
              'Why does a Floating Static backup route use a higher Administrative Distance (like `5`) instead of `1`?',
          choices: [
            DialogueChoice(
              label: 'So it stays in reserve and only activates if the primary AD 1 route fails.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. TOMAS DELA PENA',
                  speakerRole: 'CH.9 SEMI-BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/tomas.png',
                  text:
                      'Spot on! Head to the Admin Conference Room Rack now to beat the Chapter 9 Semi-Boss!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Higher AD means higher priority over primary routes.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. TOMAS DELA PENA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tomas.png',
                  text:
                      'Opposite! In routing, LOWER Administrative Distance always wins (AD 1 beats AD 5). Higher AD waits as backup.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'To encrypt packets with WPA2.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MR. TOMAS DELA PENA',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/tomas.png',
                  text:
                      'AD only picks which route is preferred; it does not encrypt traffic.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'admin_accounting_office': RoomStoryEntry(
      roomId: 'admin_accounting_office',
      title: 'ACCOUNTING OFFICE',
      npcId: 'grace',
      lessonTopic: 'Single-Area OSPFv2 Neighbors & Passive Interfaces',
      studySummary: '`router ospf 1` forms `FULL` neighbor links inside Area 0 while `passive-interface` quiets host LAN ports.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'ACCOUNTING OFFICE · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Chapter 10! Typing manual static routes on every router gets exhausting as a campus grows. Dynamic routing with OSPFv2 lets routers introduce themselves and share maps automatically!',
        ),
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'THEORY · OSPF AREA 0 & PASSIVE PORTS',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'When `router ospf 1` runs in backbone Area 0, routers send "Hello" packets to find neighbor routers (`FULL/DR`). However, we set `passive-interface` on PC-facing ports so the router does not spam Hello packets at student PCs.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · OSPFV2 AREA 0',
            title: 'FORMING OSPF NEIGHBORS',
            rows: [
              DialogueExampleRow(tag: 'router ospf 1', detail: 'Starts dynamic OSPF routing', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'network ... area 0', detail: 'Shares subnet map in Area 0', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'passive-interface', detail: 'Stops OSPF Hello spam toward PCs', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Why do we mark user LAN ports as `passive-interface` in OSPF?',
          choices: [
            DialogueChoice(
              label: 'To stop unnecessary OSPF Hello packets toward PCs.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'Right! PCs are not routers. Head to the Security Office (Lesson 2/3) for ACLs and NAT/PAT.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'To shut down the user LAN completely.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'User PCs still work normally and their subnet is still advertised—only OSPF Hello chatter is paused on that port.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because OSPF only works on Layer 2 switches.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'MS. GRACE SANTOS',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/grace.png',
                  text:
                      'OSPF is a Layer 3 routing protocol built for routers!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'admin_security_office': RoomStoryEntry(
      roomId: 'admin_security_office',
      title: 'SECURITY OFFICE',
      npcId: 'gil',
      lessonTopic: 'Standard/Extended ACLs & PAT Overload',
      studySummary: 'Place Extended ACLs near the source and enable `ip nat inside source list ... overload` for WAN access.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'CAMPUS SECURITY · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'Two big security tools protect Admin: Access Control Lists (ACLs) act like a security checklist at the router gate, and PAT Overload lets all private campus IPs (`192.168.x.x`) share one public ISP address!',
        ),
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'THEORY · IMPLICIT DENY & PAT',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'Watch out for the #1 beginner ACL trap: every Cisco ACL has an invisible `deny any` at the very bottom! If you only add a `deny` rule for one bad host and forget `permit ip any any` below it, you accidentally block the whole campus!',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · ACL & PAT OVERLOAD',
            title: 'FILTERING & TRANSLATING TRAFFIC',
            visualKind: DialogueVisualKind.iosTerminal,
            rows: [
              DialogueExampleRow(tag: 'ACL DENY + PERMIT', detail: 'deny ip 192.168.22.99 ... -> permit ip any any', accentHex: 0xFFF87171),
              DialogueExampleRow(tag: 'PAT OVERLOAD', detail: 'ip nat inside source list 1 interface ... overload', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'What happens if you create an ACL with ONLY a `deny` rule and forget `permit any`?',
          choices: [
            DialogueChoice(
              label: 'The invisible "deny any" at the end blocks ALL other traffic too.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'Sharp! Always remember that invisible deny. Visit Dr. Reyes\' Office for Lesson 3/3.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Everything else is permitted automatically.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'Watch out! Cisco ACLs end with an invisible `deny any`, NOT permit any.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'PAT translates MAC addresses instead.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'PAT translates private IPv4 addresses into a public IPv4 address; an ACL without a permit rule drops all packets!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'admin_reyes_office': RoomStoryEntry(
      roomId: 'admin_reyes_office',
      title: 'DR. REYES\' OFFICE',
      npcId: 'alfonso',
      lessonTopic: 'Day 5 Checkpoint: Edge Routing & NAT Shield Online',
      studySummary: 'DHCPv4, WPA2 Wi-Fi, OSPF Area 0, ACL 1, and PAT overload run green across Admin Building.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'DR. ALFONSO REYES',
          speakerRole: 'VP FOR ADMINISTRATION · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'All five Ghost Clues point straight to the Instructor Building! Before you face the Admin Final Boss, make sure you know which side of the router faces `inside` (campus LAN) vs `outside` (public ISP).',
        ),
        DialoguePage(
          speakerName: 'DR. ALFONSO REYES',
          speakerRole: 'THEORY · NAT INSIDE VS OUTSIDE',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'NAT/PAT needs to know which port holds private campus addresses (`ip nat inside`) and which port connects to the public internet ISP (`ip nat outside`) so it knows which direction to translate.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · NAT INTERFACES',
            title: 'INSIDE LAN VS OUTSIDE WAN',
            rows: [
              DialogueExampleRow(tag: 'ip nat inside', detail: 'Applied on private campus LAN ports', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'ip nat outside', detail: 'Applied on the public ISP WAN port', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'DR. ALFONSO REYES',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'Which command goes on the router port plugged directly into the public ISP?',
          choices: [
            DialogueChoice(
              label: 'ip nat outside',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'DR. ALFONSO REYES',
                  speakerRole: 'CH.10 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/alfonso.png',
                  text:
                      'Excellent! Head to the Admin Server Closet Rack to defeat the Day 5 Final Boss and unlock the Instructor Building!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'ip nat inside',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'DR. ALFONSO REYES',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/alfonso.png',
                  text:
                      '`ip nat inside` is for our private campus LAN side, not the public ISP side.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'switchport mode trunk',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'DR. ALFONSO REYES',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/alfonso.png',
                  text:
                      '`switchport mode trunk` is for Layer 2 switch VLANs, not edge NAT!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // ── ACT 6: FACULTY BUILDING (CH.11 SEMI-BOSS + CH.12 FINAL BOSS) ──
    'instr_case_lab_a': RoomStoryEntry(
      roomId: 'instr_case_lab_a',
      title: 'CASE LAB A',
      npcId: 'elena',
      lessonTopic: 'Ticket 1: Layer 1 Wrong Cable Troubleshooting',
      studySummary: 'Replace the faulty Cross-Over cord on `CaseA-PC(Fa0)` -> `Faculty-SW1(Fa0/3)` with Copper Straight-Through.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'CASE LAB A · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Final day—the Instructor Building! Before we confront the Rogue-Rig behind all these glitches, prove your troubleshooting skills on three real Trouble Tickets. In Ticket 1, `CaseA-PC` has no link light at all.',
        ),
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'THEORY · SPOTTING A L1 FAULT',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'When a PC\'s link LED is dark, always check Layer 1 first! Someone plugged a Cross-Over cord between `CaseA-PC` and `Faculty-SW1`—since a PC and Switch are different device types, they need Copper Straight-Through.',
          exampleCard: DialogueExampleCard(
            badge: 'TICKET 1 · LAYER 1 FAULT',
            title: 'DIAGNOSING CASEA-PC',
            rows: [
              DialogueExampleRow(tag: 'SYMPTOM', detail: 'Link LED dark / line protocol down', accentHex: 0xFFF87171),
              DialogueExampleRow(tag: 'ROOT CAUSE', detail: 'Cross-Over used between PC and Switch', accentHex: 0xFFFBBF24),
              DialogueExampleRow(tag: 'FIX', detail: 'Swap to Copper Straight-Through', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'What fixes Ticket 1 on `CaseA-PC` -> `Faculty-SW1`?',
          choices: [
            DialogueChoice(
              label: 'Replace the Cross-Over cord with Straight-Through UTP.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'Correct! Move to Case Lab B (Lesson 2/3) to inspect Ticket 2.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Change the DNS server to 8.8.8.8.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'DNS cannot work when the physical Layer 1 cable link is down!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Add a second OSPF area.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ELENA CRUZ',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/elena.png',
                  text:
                      'OSPF is Layer 3 routing; it cannot fix a wrong physical cable.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'instr_case_lab_b': RoomStoryEntry(
      roomId: 'instr_case_lab_b',
      title: 'CASE LAB B',
      npcId: 'marissa',
      lessonTopic: 'Ticket 2: Subnet Mask & Default Gateway Fault',
      studySummary: 'Restore `Faculty-PC1` (`192.168.22.10`) subnet mask to `255.255.255.0` and default gateway to `192.168.22.1`.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'CASE LAB B · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'In Ticket 2, `Faculty-PC1` (`192.168.22.10`) has a green cable LED, yet it cannot reach any other building! Look closely at its IPv4 settings.',
        ),
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'THEORY · MASK & GATEWAY MISMATCH',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'Someone saved a tiny `/30` mask (`255.255.255.252`) and a bogus gateway (`192.168.99.1`)! Remember: a PC\'s Default Gateway MUST sit inside the PC\'s own local subnet (`192.168.22.1`), and the mask must match the `/24` LAN (`255.255.255.0`).',
          exampleCard: DialogueExampleCard(
            badge: 'TICKET 2 · LAYER 3 FAULT',
            title: 'FACULTY-PC1 IPCONFIG',
            rows: [
              DialogueExampleRow(tag: 'BAD CONFIG', detail: 'Mask 255.255.255.252 (/30) & GW 192.168.99.1', accentHex: 0xFFF87171),
              DialogueExampleRow(tag: 'GOOD CONFIG', detail: 'Mask 255.255.255.0 (/24) & GW 192.168.22.1', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'Why did `Faculty-PC1` (`192.168.22.10`) fail to reach other buildings with gateway `192.168.99.1`?',
          choices: [
            DialogueChoice(
              label: 'Its gateway was on the wrong subnet instead of 192.168.22.1.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      'Exactly! A PC cannot use a router exit door outside its own local subnet. Head to Case Lab C for Lesson 3/3.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because PCs cannot use `/24` masks.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      '`/24` (`255.255.255.0`) is the right mask here! The bogus gateway `192.168.99.1` broke off-subnet traffic.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Because Straight-Through cables block gateways.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      'Layer 1 cables carry any IP packet; the mistake is in Layer 3 IP configuration.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'instr_case_lab_c': RoomStoryEntry(
      roomId: 'instr_case_lab_c',
      title: 'CASE LAB C',
      npcId: 'marissa',
      lessonTopic: 'Ticket 3: DNS Fault & Name Resolution',
      studySummary: 'Point `CaseC-PC` DNS server IP to `192.168.22.2` so `enroll.oroquieta.edu.ph` resolves over VLAN 20.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'CASE LAB C · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'Last ticket before the Semi-Boss! In Ticket 3, `CaseC-PC` can ping `192.168.10.2` by IP, yet opening `enroll.oroquieta.edu.ph` fails.',
        ),
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'THEORY · ISOLATING DNS',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'When `ping <IP>` works, Layers 1, 2, and 3 are ALREADY healthy! That narrows the fault down to Layer 7 DNS: someone pointed `CaseC-PC`\'s DNS Server field to `192.168.99.99` instead of `192.168.22.2`.',
          exampleCard: DialogueExampleCard(
            badge: 'TICKET 3 · DNS FAULT',
            title: 'ISOLATING NAME RESOLUTION',
            visualKind: DialogueVisualKind.osiStack,
            rows: [
              DialogueExampleRow(tag: 'PING BY IP', detail: 'Works -> Layers 1 to 3 are healthy', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'DOMAIN FAIL', detail: 'DNS pointed to rogue 192.168.99.99', accentHex: 0xFFF87171),
              DialogueExampleRow(tag: 'FIX', detail: 'Set CaseC-PC DNS to 192.168.22.2', accentHex: 0xFF38BDF8),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. MARISSA LIM',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'When `ping 192.168.10.2` passes, which service should you check if a domain name still fails?',
          choices: [
            DialogueChoice(
              label: 'Layer 7 DNS server configuration.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'CH.11 SEMI-BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      'Spot on! Open the Case Lab B Rack Workbench now to clear the Chapter 11 Semi-Boss!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Layer 1 RJ-45 crimping.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      'If `ping 192.168.10.2` already passes, the physical cable works fine!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Spanning Tree Protocol.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. MARISSA LIM',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/marissa.png',
                  text:
                      'STP prevents switch cable loops, not domain name lookup failures.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'instr_design_studio': RoomStoryEntry(
      roomId: 'instr_design_studio',
      title: 'DESIGN STUDIO',
      npcId: 'isidro',
      lessonTopic: 'Network Design: VLSM, Fiber & Port Hardening',
      studySummary: 'Size largest VLSM subnets first, pick fiber for trunks, and lock access ports with sticky port security.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'SENIOR INSTRUCTOR · LESSON 1/3',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Final Chapter! Before we shut down the Rogue-Rig in Security Ops, let\'s review how you design a clean campus network from scratch.',
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'THEORY · VLSM, FIBER & HARDENING',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Always allocate VLSM subnets from LARGEST host count down to SMALLEST (`/25` -> `/27` -> `/28` -> `/30`) so blocks fit neatly without overlapping. Use Fiber Optic between buildings (immune to EMI and reaches kilometers), and lock user ports with sticky Port Security.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · CAMPUS DESIGN',
            title: 'BEST PRACTICES',
            rows: [
              DialogueExampleRow(tag: 'VLSM ORDER', detail: 'Largest first: /25 -> /27 -> /28 -> /30', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'FIBER BACKBONE', detail: 'Long range & immune to motor EMI', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'PORT HARDENING', detail: 'Sticky Port Security + shut unused ports', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'QUICK CHECK · LESSON 1/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'In what order do you allocate VLSM subnets?',
          choices: [
            DialogueChoice(
              label: 'Largest host requirement first down to smallest (`/30`).',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'LESSON 1/3 PASSED',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Right! That prevents overlapping blocks. Head to Security Operations (Lesson 2/3) to track down Rogue-Rig.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Smallest (`/30`) first so addresses overlap.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Starting small fragments address space and causes boundary overlaps!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Alphabetical by building name.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Always allocate by host size (largest first), never alphabetically.',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'instr_security_ops': RoomStoryEntry(
      roomId: 'instr_security_ops',
      title: 'SECURITY OPERATIONS',
      npcId: 'gil',
      lessonTopic: 'Rogue-Device Containment (`Rogue-Rig`)',
      studySummary: 'Trace OUI `000c.29` to `BSIT-SW1(Fa0/8)` and disconnect or shut down `Rogue-Rig`.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'SECURITY OPERATIONS · LESSON 2/3',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'We found it! All 5 Ghost Clues—the flapping MAC, fake DHCP offer, Port Security trip, open Wi-Fi, and poisoned default route—came from an old Capstone test rig (`Rogue-Rig`) hidden right here and wired into `BSIT-SW1 Fa0/8`!',
        ),
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'THEORY · INCIDENT CONTAINMENT',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'Once you trace a rogue device\'s MAC address (`000c.2999.bad1`) to a switch port (`Fa0/8`), you contain the threat immediately by unplugging its cable or running `shutdown` on that switch port.',
          exampleCard: DialogueExampleCard(
            badge: 'EXAMPLE · INCIDENT RESPONSE',
            title: 'CONTAINING ROGUE-RIG',
            rows: [
              DialogueExampleRow(tag: 'EVIDENCE', detail: 'MAC 000c.2999.bad1 on BSIT-SW1 Fa0/8', accentHex: 0xFFF87171),
              DialogueExampleRow(tag: 'CONTAINMENT', detail: 'Unplug Rogue-Rig OR "shutdown" Fa0/8', accentHex: 0xFF34D399),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'KUYA GIL',
          speakerRole: 'QUICK CHECK · LESSON 2/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'How do you contain `Rogue-Rig` once you trace its MAC to `BSIT-SW1 Fa0/8`?',
          choices: [
            DialogueChoice(
              label: 'Disconnect its cable or run `shutdown` on `BSIT-SW1 Fa0/8`.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'LESSON 2/3 PASSED',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'Clean containment! Step into the Defense Room for Lesson 3/3 before the Final Campus Boss.',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Give Rogue-Rig a Static IPv4 address.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'That legitimizes the rogue box instead of isolating it!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Enable open Wi-Fi on BSIT-SW1.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'KUYA GIL',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/gil.png',
                  text:
                      'Open Wi-Fi weakens security even more. Unplug or shut down the rogue port!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    'instr_defense_room': RoomStoryEntry(
      roomId: 'instr_defense_room',
      title: 'DEFENSE ROOM',
      npcId: 'isidro',
      lessonTopic: 'Day 6 Final Defense & Whole-Campus Audit',
      studySummary: 'Prove Networking 1 and 2 mastery from Layer 1 cabling through OSPF, ACL/NAT, and rogue containment.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'FINAL DEFENSE PANEL · LESSON 3/3',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Look how far you have come—from learning what a Switch is in BSIT Help Desk to tracing a campus-wide rogue attack across 6 buildings! Let\'s review the whole chain before the Final Boss.',
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'THEORY · FULL-STACK CAMPUS',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'A healthy campus needs every layer working together: Layer 1/2 (right cables, T568B, VLANs, Rapid PVST+, LACP), Layer 3 (VLSM subnets, Inter-VLAN, OSPF Area 0), and Security (SSHv2, Port Security, ACLs, PAT, and Rogue-Rig offline).',
          exampleCard: DialogueExampleCard(
            badge: 'CAMPUS ARCHITECTURE',
            title: 'END-TO-END PACKET PATH',
            rows: [
              DialogueExampleRow(tag: 'L1 / L2', detail: 'Straight-Through/Cross-Over + VLANs + RSTP', accentHex: 0xFF34D399),
              DialogueExampleRow(tag: 'L3 ROUTING', detail: 'Subnets + Inter-VLAN + OSPF Area 0', accentHex: 0xFF38BDF8),
              DialogueExampleRow(tag: 'SECURITY', detail: 'Port Security + ACLs + PAT + Rogue Containment', accentHex: 0xFFFBBF24),
            ],
          ),
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'QUICK CHECK · LESSON 3/3',
          isQuiz: true,
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Which combination proves full Oroquieta Campus restoration?',
          choices: [
            DialogueChoice(
              label: 'Healthy L1/L2 links, OSPF routes, ACL/NAT edge, and Rogue-Rig offline.',
              isQuestion: false,
              advancesAfter: true,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'CH.12 FINAL BOSS UNLOCKED!',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'You are ready! Head to Security Operations Rack Workbench to defeat the Final Boss and restore Oroquieta Campus!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Shutting down Core-R1 completely.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'Shutting down `Core-R1` cuts off every building from BSIT-Server!',
                ),
              ],
            ),
            DialogueChoice(
              label: 'Putting all campus devices back on VLAN 1 with Telnet.',
              isQuestion: true,
              advancesAfter: false,
              responsePages: [
                DialoguePage(
                  speakerName: 'PROF. ISIDRO NAVARRO',
                  speakerRole: 'WHY THAT IS INCORRECT',
                  portraitAsset: 'assets/images/portraits/isidro.png',
                  text:
                      'That undoes all VLAN isolation and SSH encryption hardening!',
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  };

  static const Map<String, ({String name, String role, String hook, String onlineLine, String tip})>
      studentDialogues = {
    'joshua': (
      name: 'JOSHUA PINEDA',
      role: 'BSIT 1ST-YEAR · CAMPUS PATH',
      hook: 'First week on campus and the whole network went dark. Is it always like this?',
      onlineLine: 'Wait, BSIT links are waking up already? Nice work out there!',
      tip: 'Engr. Marco told us every mission starts inside the Server Room. Grab Straight-Through cables from carts before opening any rack.',
    ),
    'clarisse': (
      name: 'CLARISSE ABAD',
      role: 'BTLED 2ND-YEAR · BTLED HALL',
      hook: 'Ma\'am Rowena said bring a subnetting calculator. Mine ran out of battery. Solar?',
      onlineLine: 'With BTLED back online, checking `/26` and `/30` masks in the Math Lab is much faster.',
      tip: 'Count host bits with fingers: `/26` leaves 6 host bits, so `2^6 - 2 = 62` usable devices per subnet.',
    ),
    'kenji': (
      name: 'KENJI TANAKA',
      role: 'BSIT 3RD-YEAR · COMPUTER LAB 1',
      hook: 'I wrote a loop script to ping the whole school. It printed Request Timed Out forty times.',
      onlineLine: 'Ping replies came back green in `<1ms`! My terminal looks happy again.',
      tip: 'Always verify Layer 1 cables and green switch port triangles before chasing IP typos.',
    ),
    'bianca': (
      name: 'BIANCA ROXAS',
      role: 'BSIT 2ND-YEAR · IT LOBBY',
      hook: 'Do you know where I can plug my laptop charger? Even one power strip works!',
      onlineLine: 'BSIT Hall power and LAN lights look steady again!',
      tip: 'Don\'t forget to toggle `PWR: ON` inside the Rack Workbench. Powered-off servers drop every packet.',
    ),
    'lance': (
      name: 'LANCE GONZALES',
      role: 'BSIT 3RD-YEAR · IT 2F HALLWAY',
      hook: 'Engr. Marco is looking for lab interns to haul patch cords. I kept quiet near the stairs.',
      onlineLine: 'Everyone upstairs heard you fixed the BSIT rack from scratch!',
      tip: 'Two unlike devices (PC to Switch, or Switch to Router) take a Copper Straight-Through cable.',
    ),
    'hazel': (
      name: 'HAZEL MANALO',
      role: 'BTLED 1ST-YEAR · CAMPUS PATH',
      hook: 'Lo-fi playlists keep me calm during Enrollment Week, so my power bank is doing overtime.',
      onlineLine: 'Campus Wi-Fi feels steady enough for my study playlist now!',
      tip: 'Look for Ping the cat near the avenue whenever you want a quick direction hint.',
    ),
    'ivan': (
      name: 'IVAN CABRERA',
      role: 'BFPT 2ND-YEAR · BFPT LAWN',
      hook: 'The lab freezer telemetry went blank, so my vanilla ice cream thesis turned into soup.',
      onlineLine: 'Telemetry readings inside BFPT stabilized just in time!',
      tip: 'Mang Tonyo outside BFPT handles Chapter 3 once Registrar and BSIT are online.',
    ),
    'jasmine': (
      name: 'JASMINE FERRER',
      role: 'STUDENT ASSISTANT · REGISTRAR COUNTER',
      hook: 'Want an enrollment queue ticket? We switched back to paper slips until the database replies.',
      onlineLine: 'Ate Cora checked `enroll.oroquieta.edu.ph` and records synced right away!',
      tip: 'Registrar needs both `Core-R1` interface gateways up and DNS enabled on `BSIT-Server`.',
    ),
    'gio': (
      name: 'GIO ALVARADO',
      role: 'BSIT 2ND-YEAR · IT 2F HALLWAY',
      hook: 'I memorized the T568B wire colors before breakfast: Orange-White, Orange, Green-White, Blue.',
      onlineLine: 'T568B straight-through runs clean across every BSIT rack!',
      tip: 'Use Cross-Over cables when connecting two similar devices like Switch-to-Switch trunks.',
    ),
    'pamela': (
      name: 'PAMELA DAYAO',
      role: 'PEER TUTOR · FACULTY HALL 1F',
      hook: 'Need a quick subnetting review? First study sheet is free for fellow interns.',
      onlineLine: 'Our Faculty VLAN review sheet went viral across Case Labs A and B!',
      tip: 'VLANs split one physical switch into private lanes so student kiosks cannot reach faculty grading PCs.',
    ),
    'troy': (
      name: 'TROY SEBASTIAN',
      role: 'VARSITY VOLLEYBALL · CAMPUS COURT',
      hook: 'Volleyball practice moved outdoors because the gym scoreboard lost its controller link.',
      onlineLine: 'Saw the Admin lights flicker back on. We might get the gym scoreboard back tonight!',
      tip: 'Every building opens in campaign order once the earlier building comes online.',
    ),
    'abby': (
      name: 'ABBY LORENZO',
      role: 'SCHOLAR · ADMIN HALL 1F',
      hook: 'Scholarship renewal forms are due this afternoon and the Admin portal is still offline.',
      onlineLine: 'My scholarship clearance posted as soon as routing came up!',
      tip: 'Dr. Reyes waits outside the Admin Building once the first six campus chapters finish.',
    ),
    'nathan': (
      name: 'NATHAN GO',
      role: 'BSIT 4TH-YEAR · BSIT SERVER ROOM',
      hook: 'Thesis defense in two weeks, so this loud server room feels like my second apartment.',
      onlineLine: 'Rack fans sound smooth now that `192.168.10.2` answers across the LAN.',
      tip: 'Reserve a Rollover Console cord in your Field Kit when opening Router and Switch CLIs.',
    ),
    'cecille': (
      name: 'CECILLE YAP',
      role: 'BSIT 1ST-YEAR · HELP DESK',
      hook: 'Is this line for Help Desk support or spare cables? Either way, nobody moved for ten minutes.',
      onlineLine: 'Ate Bea cleared the ticket queue! Thank you for fixing our uplink.',
      tip: 'Talk to Ate Bea inside Help Desk for a quick bonus Straight-Through cable side quest.',
    ),
    'mark': (
      name: 'MARK ANTHONY QUIZON',
      role: 'BFPT 3RD-YEAR · PACKAGING LAB',
      hook: 'We seal dried mango packs for the food fair. At least snacks survived the storm!',
      onlineLine: 'Label printers in BFPT Packaging Lab started spitting out barcodes again!',
      tip: 'Switch-to-Router copper drops inside BFPT still use Straight-Through UTP.',
    ),
    'yna': (
      name: 'YNA SALAZAR',
      role: 'BTLED 3RD-YEAR · MATH LAB',
      hook: 'Binary is how I count my weekly allowance too: mostly zeros.',
      onlineLine: 'Checked subnet math online with Ma\'am Rowena and zero errors popped up!',
      tip: 'Each borrowed host bit doubles the number of smaller subnets you can carve out.',
    ),
    'ryan': (
      name: 'RYAN PASCUA',
      role: 'BSIT 3RD-YEAR · CAMPUS PATH',
      hook: 'Our class group chat died with the Wi-Fi, so I am hiking across the quad to find my teammates.',
      onlineLine: 'Group chat just flooded with thirty unread pings! Campus links are back!',
      tip: 'Follow the main brick walkway north to BSIT or east toward Registrar.',
    ),
    'lyka': (
      name: 'LYKA MERCADO',
      role: 'VOLUNTEER · REGISTRAR RECORDS',
      hook: 'Paper folders survive every storm outage. Chalk one up for binders over cloud drives!',
      onlineLine: 'Digital backups synced alongside our paper binders now.',
      tip: 'Look for Lito nearby if you want extra Field Kit cords from a DNS quiz.',
    ),
    'jerome': (
      name: 'JEROME AGUILAR',
      role: 'VARSITY BASKETBALL · CAMPUS COURT',
      hook: 'Free throws work fine without electricity, though chasing rebounds in this breeze is cardio.',
      onlineLine: 'Court floodlights and campus kiosks both woke up bright!',
      tip: 'Check the outdoor bleachers or canteen area if you want a breather between labs.',
    ),
    'samantha': (
      name: 'SAMANTHA VILLAR',
      role: 'BFPT 1ST-YEAR · BFPT HALL 1F',
      hook: 'My clean lab coat is locked in an electronic locker and the reader lost power.',
      onlineLine: 'Locker badge reader beeped green as soon as BFPT DHCP came up!',
      tip: 'DHCP saves typing static IPs on dozens of student PCs manually.',
    ),
    'kurt': (
      name: 'KURT MAGNO',
      role: 'BSIT GAMER · BSIT MODEL ROOM',
      hook: 'My laptop GPU runs cool, yet 999ms packet loss makes every local match unplayable.',
      onlineLine: 'Packet loss dropped to zero! LAN scrimmages are back on tonight.',
      tip: 'High ping usually starts with an unplugged port, wrong subnet mask, or missing gateway.',
    ),
    'denise': (
      name: 'DENISE ONG',
      role: 'BTLED 2ND-YEAR · BTLED HALL 2F',
      hook: 'Got an extra ballpen? My tablet died right before Sir Benjie started router notes.',
      onlineLine: 'Notes synced upstairs once `BTLED-R2` static routes started forwarding!',
      tip: 'Static routes tell one router the next-hop IP address toward a remote campus subnet.',
    ),
    'harold': (
      name: 'HAROLD BERNARDO',
      role: 'BTLED 4TH-YEAR · ROUTER WORKSHOP',
      hook: 'I wrote my Cisco CLI notes in fountain pen because lightning knocked our terminals black.',
      onlineLine: 'Terminal output scrolled clean! Zero `ip route` syntax typos.',
      tip: 'A default route (`0.0.0.0 0.0.0.0`) hands unknown destinations upstream toward `Core-R1`.',
    ),
    'janelle': (
      name: 'JANELLE PANGILINAN',
      role: 'INTERN · ADMIN HALL 2F',
      hook: 'Dr. Reyes insists on visible intern IDs upstairs near the executive conference wing.',
      onlineLine: 'Executive displays upstairs show every Oroquieta building glowing green!',
      tip: 'Security Ops and Admin rooms unlock full campus verification late in your run.',
    ),
    'rico': (
      name: 'RICO MAGLAYA',
      role: 'BFPT 4TH-YEAR · COLD ENTRANCE',
      hook: 'My capstone food product is banana chips. Peer-reviewed three times by my mom.',
      onlineLine: 'Cold storage sensors held steady at 4 degrees Celsius after the DHCP fix!',
      tip: 'Notice Prof. Liza checking the cold entrance monitors near the front door.',
    ),
    'tin': (
      name: 'CRISTINE \'TIN\' ABELLA',
      role: 'BTLED ARTS · TEACHING LAB',
      hook: 'We are lettering orientation posters by hand since our hallway printer sits offline.',
      onlineLine: 'Poster templates finished printing across the BTLED lab queue!',
      tip: 'Subnetting lets one large `/24` network divide cleanly into tidy `/26` lab rooms.',
    ),
    'ace': (
      name: 'ACE GATCHALIAN',
      role: 'BSIT 1ST-YEAR · IT LOBBY',
      hook: 'Tried typing `password` for the guest portal twice before Engr. Marco caught me.',
      onlineLine: 'Logged into student lab accounts cleanly with real credentials now!',
      tip: 'In Chapter 1, only `BSIT-Server`, `BSIT-SW1`, and `BSIT-LabPC` need wiring.',
    ),
    'bryan': (
      name: 'BRYAN PELAYO',
      role: 'BFPT 2ND-YEAR · PACKAGING LAB',
      hook: 'I spent an hour labeling cold-storage crates, then storm leaks washed half the ink away.',
      onlineLine: 'Inventory scanners synced again without dropping a crate!',
      tip: 'Always inspect cables along floor conduits after heavy tropical rain.',
    ),
    'mae': (
      name: 'MAE VILLAFUERTE',
      role: 'SCHOLAR · ENROLLMENT HALL',
      hook: 'Ticket #214 in the Registrar queue! Somebody tell me they called #210 already.',
      onlineLine: 'Enrollment numbers jumped from 210 to 214 in ten seconds once DNS worked!',
      tip: 'DNS turns human names like `enroll.oroquieta.edu.ph` into numeric server IPs.',
    ),
    'luis': (
      name: 'LUIS FAJARDO',
      role: 'STUDENT COUNCIL · ADMIN CONFERENCE',
      hook: 'Wearing formal Barong on a humid morning while hallway AC waits on facility power.',
      onlineLine: 'Conference room projectors and cooling controls both powered right up!',
      tip: 'Check the Field Guide anytime to track unlocked badges and Ghost Clues.',
    ),
    'sofia': (
      name: 'SOFIA PADILLA',
      role: 'BFPT 3RD-YEAR · BFPT QC LAB',
      hook: 'Quality samples thaw fast when automated lab chillers lose network telemetry.',
      onlineLine: 'QC telemetry graphs look crisp green again across the lab!',
      tip: 'Check `ipconfig /renew` on lab PCs in Chapter 3 after setting up the BFPT DHCP pool.',
    ),
    'ethan': (
      name: 'ETHAN DACANAY',
      role: 'LAB ASSISTANT · COMPUTER LAB 1',
      hook: 'I put blue sticky notes on every PC with a live patch cord. Count is currently three.',
      onlineLine: 'Removed the warning notes from every PC row once the BSIT rack verified green!',
      tip: 'Hovering `SELECT` over any workbench node shows its IPv4 and link triangles.',
    ),
  };

  static List<DialoguePage>? buildStudentDialogue(
    String npcId, {
    required bool isOnline,
  }) {
    final s = studentDialogues[npcId.toLowerCase()];
    if (s == null) return null;
    final portrait = 'assets/images/portraits/${npcId.toLowerCase()}.png';
    return [
      DialoguePage(
        speakerName: s.name,
        speakerRole: s.role,
        portraitAsset: portrait,
        text: isOnline ? s.onlineLine : s.hook,
        choices: [
          DialogueChoice(
            label: 'Got any tips around here?',
            isQuestion: true,
            advancesAfter: false,
            responsePages: [
              const DialoguePage(
                speakerName: 'BSIT INTERN',
                speakerRole: 'CAMPUS INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text: 'Seen anything helpful while waiting for the network?',
              ),
              DialoguePage(
                speakerName: s.name,
                speakerRole: s.role,
                portraitAsset: portrait,
                text: s.tip,
              ),
            ],
          ),
          DialogueChoice(
            label: 'Catch you later!',
            isQuestion: false,
            advancesAfter: true,
            responsePages: [
              const DialoguePage(
                speakerName: 'BSIT INTERN',
                speakerRole: 'CAMPUS INTERN',
                portraitAsset: 'assets/images/portraits/player.png',
                text: 'Thanks! Hang tight while we finish checking the racks.',
              ),
            ],
          ),
        ],
      ),
    ];
  }
}
