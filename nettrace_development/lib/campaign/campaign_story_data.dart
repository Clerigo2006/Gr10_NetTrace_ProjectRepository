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

/// Shared dialogue card model used by cutscenes, NPCs, and chapter briefings.
class DialoguePage {
  const DialoguePage({
    required this.speakerName,
    required this.speakerRole,
    required this.portraitAsset,
    required this.text,
    this.choices = const [],
  });

  final String speakerName;
  final String speakerRole;
  final String portraitAsset;
  final String text;
  final List<DialogueChoice> choices;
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
  });

  final String roomId;
  final String title;
  final String npcId;
  final String lessonTopic;
  final String studySummary;
  final List<DialoguePage> dialoguePages;
  final String? ghostClueId;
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
    required this.wrongHint,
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
  final String wrongHint;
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
      wrongHint:
          'Unlike devices (PC to Switch) wire pins 1-2 straight across. Pick Straight-Through.',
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
      wrongHint:
          'Think of a campus phonebook matching friendly domain names to numeric IPv4 addresses.',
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
      wrongHint:
          'A /26 leaves 6 host bits (2^6 = 64 total addresses, minus 1 network ID and 1 broadcast).',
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
      wrongHint:
          'Remember D-O-R-A: the Dynamic Host Configuration Protocol handles automatic IP leases.',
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
        title: 'CHOOSE YOUR FIELD KIT',
        sceneKey: 'white_room_boot',
        speakerName: 'PING (CAMPUS CAT)',
        portraitAsset: 'assets/images/portraits/ping.png',
        caption:
            'Meow! Every champion starts from zero. Step into the White Room with me, grab your starter cables, and prove your first link before facing the Main Gate!',
      ),
    ],
  );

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

  static const List<DialoguePage> whiteRoomPingDialogue = [
    DialoguePage(
      speakerName: 'PING (CAMPUS CAT)',
      speakerRole: 'YOUR PARTNER GUIDE',
      portraitAsset: 'assets/images/portraits/ping.png',
      text:
          'Meow! Welcome, Partner! Zero networking background? Even better, every pro starts with one cable and one clear goal.',
    ),
    DialoguePage(
      speakerName: 'PING (CAMPUS CAT)',
      speakerRole: 'PLAIN-ENGLISH PRIMER',
      portraitAsset: 'assets/images/portraits/ping.png',
      text:
          'Picture a Cable as a hallway, a Switch as a power strip, an IPv4 address as a room number, and Ping as knocking to see if someone answers.',
    ),
    DialoguePage(
      speakerName: 'PING (CAMPUS CAT)',
      speakerRole: 'FIRST TRIAL: PRACTICE RACK',
      portraitAsset: 'assets/images/portraits/ping.png',
      text:
          'Grab a Straight-Through cord from the left Supply Crate, open the Practice Rack on the right, wire Practice-PC to Practice-SW1, and fire your first PDU PING!',
    ),
  ];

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
            'Spot Ping the orange campus cat on the main walkway outside if you ever want directions or a plain hint. Ready to head north?',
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
    // ── ACT 1: BSIT BUILDING ──
    'it_help_desk': RoomStoryEntry(
      roomId: 'it_help_desk',
      title: 'HELP DESK LOBBY',
      npcId: 'bea',
      lessonTopic: 'Network Fundamentals & Outage Triage',
      studySummary: 'Hosts send and receive traffic; switches connect LAN ports; routers link separate subnets.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'IT HELP-DESK ASSISTANT · BSIT 1F',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Welcome! Five campus buildings called with outages, and all tickets lead back to our BSIT core. Sort End Hosts (PC, Server) from Switches and Routers before touching any wires.',
        ),
        DialoguePage(
          speakerName: 'ATE BEA',
          speakerRole: 'FIELD KIT STOCK',
          portraitAsset: 'assets/images/portraits/bea.png',
          text:
              'Walk up to any supply cabinet or cart inside BSIT rooms to restock Straight-Through, Cross-Over, and Console cables into your bag.',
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
          speakerRole: 'IT LAB TECHNICIAN · BSIT 1F',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Half our student PCs sit unplugged after the surge! A Computer and a Switch sit on opposite sides (MDI vs MDI-X), so wire `BSIT-LabPC` into `BSIT-SW1` with a Straight-Through cable.',
        ),
        DialoguePage(
          speakerName: 'KUYA DODONG',
          speakerRole: 'WORKSTATION CHECK',
          portraitAsset: 'assets/images/portraits/dodong.png',
          text:
              'Tap any lab PC desk afterward to test `ping 192.168.10.2` from Command Prompt once the server comes up.',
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
          speakerRole: 'IT DEPARTMENT HEAD · BSIT SERVER ROOM',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Step up to our MDF Rack! Power on `BSIT-Server`, wire it and `BSIT-LabPC` into `BSIT-SW1` with Straight-Through cords, and assign `BSIT-Server` IPv4 `192.168.10.2 / 255.255.255.0`.',
        ),
        DialoguePage(
          speakerName: 'ENGR. MARCO DELA CRUZ',
          speakerRole: 'GHOST CLUE #1 DISCOVERED',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Hold on: unknown MAC `000c.2999.bad1` flapped twice on `BSIT-SW1 Fa0/8` before vanishing! I logged Ghost Clue #1 in your Field Guide.',
        ),
      ],
    ),
    'it_model_room': RoomStoryEntry(
      roomId: 'it_model_room',
      title: 'MODEL ROOM',
      npcId: 'elena',
      lessonTopic: 'OSI 7-Layer & TCP/IP Encapsulation',
      studySummary: 'Encapsulation wraps application Data into Transport Segments, Network Packets, Data-Link Frames, and Bits.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'NETWORKING 1 LECTURER · BSIT 2F',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Every green cable LED carries seven invisible OSI layers. Sending a message wraps Data -> Segment (Ports) -> Packet (IPv4) -> Frame (MAC) -> Bits on copper!',
        ),
        DialoguePage(
          speakerName: 'PING (CAMPUS CAT)',
          speakerRole: 'HINT COMPANION',
          portraitAsset: 'assets/images/portraits/ping.png',
          text:
              'Use `PDU PING` inside the Cisco Workbench to watch each packet hop live between devices.',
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
          speakerRole: 'CONSOLE LAB · BSIT 2F',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Green icons never replace real CLI output. Connect a cyan Console cord between a PC `RS232` port and a switch `Console0` port, or type `?` at any prompt for syntax help.',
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
          speakerRole: 'NOC OPERATIONS CENTER · IT 2F',
          portraitAsset: 'assets/images/portraits/marco.png',
          text:
              'Open your Field Guide to confirm Chapters 1 and 2 pass every check! Once IT Building answers `192.168.10.1` and `192.168.10.2`, head west to BFPT for Day 2.',
        ),
      ],
    ),

    // ── ACT 2: BFPT BUILDING ──
    'bfpt_cold_entrance': RoomStoryEntry(
      roomId: 'bfpt_cold_entrance',
      title: 'COLD STORAGE ENTRANCE',
      npcId: 'liza',
      lessonTopic: 'Physical Layer: Bandwidth, Throughput & Attenuation',
      studySummary: 'Keep copper UTP under 100 m; thick steel walls block Wi-Fi, while motors inject EMI noise.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. LIZA MAGSAYSAY',
          speakerRole: 'BFPT LAB HEAD · 1F COLD STORAGE',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Steel freezer doors block Wi-Fi, and unshielded wires near compressor motors gather EMI noise. Bandwidth sets capacity, whereas attenuation and errors reduce actual throughput.',
        ),
      ],
    ),
    'bfpt_packaging_lab': RoomStoryEntry(
      roomId: 'bfpt_packaging_lab',
      title: 'PACKAGING LAB',
      npcId: 'tonyo',
      lessonTopic: 'UTP Cabling, RJ-45 Pinouts & T568A/B Crimping',
      studySummary: 'T568A/B pin standards avoid crosstalk; Straight-Through keeps identical ends while Cross-Over swaps TX/RX pairs.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MANG TONYO',
          speakerRole: 'CABLING TECH · BFPT PACKAGING LAB',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Tight twists shield copper pairs from crosstalk! Keep T568B on both plugs for PCs-to-Switch Straight-Through cords, and swap T568A to T568B when joining switches.',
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
          speakerRole: 'BFPT PROCESSING FLOOR · 1F',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'One sorting sensor dropped readings because its NIC locked on half duplex against a full-duplex switch port! Keep both link ends matched to prevent FCS frame errors.',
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
          speakerRole: 'STUDENT TECH · BFPT 2F SENSOR ROOM',
          portraitAsset: 'assets/images/portraits/jessa.png',
          text:
              'Before sending a frame, hosts broadcast an ARP Request asking who owns the target IP! Run `arp -a` on a host prompt or `show mac address-table` on `BFPT-SW1` to watch learning live.',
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
          speakerRole: 'MAINTENANCE BENCH · BFPT 2F',
          portraitAsset: 'assets/images/portraits/tonyo.png',
          text:
              'Rainwater corroded our riser uplink between `Core-R1 Gi0/2` and `BFPT-SW1 Gi0/1`! Open the BFPT Cabinet Workbench and attach a fresh Straight-Through uplink.',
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
          speakerRole: 'QUALITY CONTROL LAB · BFPT 2F',
          portraitAsset: 'assets/images/portraits/liza.png',
          text:
              'Chiller telemetry logs green across `BFPT-PC1` and `BFPT-Sensor`! Head north to BTLED Building next for Day 3 subnetting, IPv6, and application services.',
        ),
      ],
    ),

    // ── ACT 3: BTLED BUILDING ──
    'btled_math_lab': RoomStoryEntry(
      roomId: 'btled_math_lab',
      title: 'MATH LAB',
      npcId: 'jay',
      lessonTopic: 'Binary, Decimal & Hexadecimal Number Systems',
      studySummary: 'IPv4 octets use 8 binary bits (`128..1`); MAC and IPv6 segments encode 4-bit hex nibbles (`0..F`).',
      dialoguePages: [
        DialoguePage(
          speakerName: 'JAY',
          speakerRole: 'BTLED STUDENT · 1F MATH LAB',
          portraitAsset: 'assets/images/portraits/jay.png',
          text:
              'Every subnet mask counts binary ones from left to right! Remember `192 = 11000000`, `255 = 11111111`, and hex `0xFF = 255` before configuring router ports.',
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
          speakerRole: 'SUBNETTING INSTRUCTOR · BTLED 1F',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Host count equals `2^h - 2`. That gives BFPT `/26` (`62` hosts) on `Core-R1 Gi0/2` and a lean `/30` (`2` hosts) on `Core-R1 Gi0/3 <-> BTLED-R2 Gi0/0`!',
        ),
        DialoguePage(
          speakerName: 'MA\'AM ROWENA PASCUAL',
          speakerRole: 'GHOST CLUE #2 DISCOVERED',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Look at `BTLED-PC1`... an unapproved DHCP offer pointed toward `192.168.99.254`! I logged **Ghost Clue #2** onto the evidence list.',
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
          speakerRole: 'ROUTER TECHNICIAN · BTLED 1F',
          portraitAsset: 'assets/images/portraits/benjie.png',
          text:
              'Lightning charred our workshop router! Open the BTLED Workbench, mount the Spare `Cisco 2911` (`BTLED-R2`) from the HARDWARE tray, wire `Gi0/0` to `Core-R1 Gi0/3` with Cross-Over, and wire `Gi0/1` to `BTLED-SW1`.',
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
          speakerRole: 'TRANSPORT COORDINATOR · BTLED 2F',
          portraitAsset: 'assets/images/portraits/aileen.png',
          text:
              'TCP shakes hands (`SYN, SYN-ACK, ACK`) so web grades arrive complete; UDP skips handshakes so DNS port 53 lookups answer right away.',
        ),
      ],
    ),
    'btled_services_lab': RoomStoryEntry(
      roomId: 'btled_services_lab',
      title: 'SERVICES LAB',
      npcId: 'cesar',
      lessonTopic: 'Application Layer: HTTP, DNS, DHCP, FTP & Email',
      studySummary: 'DNS turns `enroll.oroquieta.edu.ph` into `192.168.10.2`; DHCP automates IPv4 leases via DORA.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'SIR CESAR',
          speakerRole: 'WEB ADMIN · BTLED 2F SERVICES LAB',
          portraitAsset: 'assets/images/portraits/cesar.png',
          text:
              'Students type `enroll.oroquieta.edu.ph`, never raw IP digits! Turn DNS `ON` inside `BSIT-Server` SERVICES and register the A record to `192.168.10.2`.',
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
          speakerRole: 'SECURITY LAB · BTLED 2F',
          portraitAsset: 'assets/images/portraits/rowena.png',
          text:
              'Protect production routers with `enable secret` and `ip ssh version 2` rather than plaintext Telnet. Finish Chapter 6 here to clear Act I and unlock Registrar for Day 4!',
        ),
      ],
    ),

    // ── ACT 4: REGISTRAR BUILDING ──
    'reg_records_room': RoomStoryEntry(
      roomId: 'reg_records_room',
      title: 'RECORDS ROOM',
      npcId: 'lito',
      lessonTopic: 'VLANs: Isolating Staff, Students & Printers',
      studySummary: 'VLANs split one physical switch into separate broadcast domains so kiosk traffic never sees staff grades.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'LITO',
          speakerRole: 'STUDENT ASSISTANT · REGISTRAR 1F',
          portraitAsset: 'assets/images/portraits/lito.png',
          text:
              'Right now hallway kiosks share default VLAN 1 with grade records! Create VLAN 10 (`STAFF`), VLAN 20 (`STUDENT`), and VLAN 30 (`PRINTER`), then bind access ports per role.',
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
          speakerRole: 'REGISTRAR IT OFFICER · 1F WIRING CLOSET',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'One backbone Cross-Over cable carries multiple VLANs once configured with `switchport mode trunk`! Change the native VLAN off default VLAN 1 (`switchport trunk native vlan 99`).',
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
      dialoguePages: [
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'CAMPUS REGISTRAR · FRONT COUNTER',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Set `Registrar-PC` Gateway (`192.168.20.1`) and DNS (`192.168.10.2`) so our counter reaches `enroll.oroquieta.edu.ph`!',
        ),
        DialoguePage(
          speakerName: 'ATE CORA VILLANUEVA',
          speakerRole: 'GHOST CLUE #3 DISCOVERED',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Wait... `000c.2999.bad1` triggered a Port Security violation behind our kiosk jack before vanishing! I pinned **Ghost Clue #3** to your board.',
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
          speakerRole: 'REGISTRAR SERVER ROOM · 2F',
          portraitAsset: 'assets/images/portraits/vic.png',
          text:
              'VLAN 10 staff stations cannot reach VLAN 30 printers or BSIT servers without a Layer 3 gateway. Router-on-a-Stick terminates each tagged VLAN on its own router subinterface.',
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
          speakerRole: 'ARCHIVE ROOM · REGISTRAR 2F',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Twin cables plugged into the archive switch caused a broadcast storm! Enable `spanning-tree mode rapid-pvst` to block one redundant port until needed, or aggregate with LACP.',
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
          speakerRole: 'ENROLLMENT HALL · REGISTRAR 2F',
          portraitAsset: 'assets/images/portraits/cora.png',
          text:
              'Enrollment portals respond fast and lobby kiosks stay locked out! Walk south to the Admin Building next for Day 5 wireless LANs, DHCPv4, OSPF, and NAT/PAT.',
        ),
      ],
    ),

    // ── ACT 5: ADMIN BUILDING ──
    'admin_server_closet': RoomStoryEntry(
      roomId: 'admin_server_closet',
      title: 'SERVER CLOSET',
      npcId: 'grace',
      lessonTopic: 'DHCPv4 Relay (`ip helper-address`) & IPv6 SLAAC',
      studySummary: '`ip helper-address` forwards DHCPv4 Discover broadcasts across subnets to a central DHCP server.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'MS. GRACE SANTOS',
          speakerRole: 'ACCOUNTING HEAD · ADMIN 1F CLOSET',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'DHCP Discover broadcasts stop at `Admin-R3` unless `ip helper-address 192.168.10.2` relays them to BSIT! Also exclude static printer IPs so leases never collide.',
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
      dialoguePages: [
        DialoguePage(
          speakerName: 'ENGR. JO',
          speakerRole: 'WIRELESS CONTRACTOR · ADMIN 1F',
          portraitAsset: 'assets/images/portraits/jo.png',
          text:
              'Overlap on Channel 3 ruins conference video calls! Lock AP radios onto non-overlapping channels `1`, `6`, and `11` with `WPA2-AES` on VLAN 55.',
        ),
        DialoguePage(
          speakerName: 'ENGR. JO',
          speakerRole: 'GHOST CLUE #4 DISCOVERED',
          portraitAsset: 'assets/images/portraits/jo.png',
          text:
              'Scan complete: rogue open Wi-Fi `FREE_OROQUIETA_TEST` transmits vendor OUI `000c.29` near the west duct! Logging **Ghost Clue #4**.',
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
          speakerRole: 'ISP TECHNICIAN · ADMIN 1F MAILROOM',
          portraitAsset: 'assets/images/portraits/tomas.png',
          text:
              'Outbound campus packets dropped into a black hole because an extra default route points to `192.168.99.254`!',
        ),
        DialoguePage(
          speakerName: 'MR. TOMAS DELA PENA',
          speakerRole: 'GHOST CLUE #5 DISCOVERED',
          portraitAsset: 'assets/images/portraits/tomas.png',
          text:
              'Wait... `192.168.99.0/24` was last term\'s Capstone test subnet! Purge that route, set our real ISP default `203.177.12.1`, and log **Ghost Clue #5**.',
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
          speakerRole: 'ACCOUNTING OFFICE · ADMIN 2F',
          portraitAsset: 'assets/images/portraits/grace.png',
          text:
              'Enable `router ospf 1` in Area 0 across `Core-R1`, `Admin-R3`, and `BTLED-R2`, assign unique `router-id` values, and verify `show ip ospf neighbor` shows `FULL/DR`.',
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
          speakerRole: 'CAMPUS SECURITY · ADMIN 2F',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'Block student kiosk `192.168.22.99` from Accounting (`192.168.50.0/24`) using an Extended ACL, include `permit ip any any`, and translate private IPs at the edge with PAT overload!',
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
          speakerRole: 'VP FOR ADMINISTRATION · ADMIN 2F',
          portraitAsset: 'assets/images/portraits/alfonso.png',
          text:
              'All five Ghost Clue logs and OSPF routes check out! Carry your evidence over to the Instructor Building next for Day 6 tickets, Rogue-Rig defense, and the Final Defense.',
        ),
      ],
    ),

    // ── ACT 6: FACULTY BUILDING ──
    'instr_case_lab_a': RoomStoryEntry(
      roomId: 'instr_case_lab_a',
      title: 'CASE LAB A',
      npcId: 'elena',
      lessonTopic: 'Ticket 1: Layer 1 Wrong Cable Troubleshooting',
      studySummary: 'Replace the faulty Cross-Over cord on `CaseA-PC(Fa0)` -> `Faculty-SW1(Fa0/3)` with Copper Straight-Through.',
      dialoguePages: [
        DialoguePage(
          speakerName: 'PROF. ELENA CRUZ',
          speakerRole: 'CASE LAB A · INSTRUCTOR 1F',
          portraitAsset: 'assets/images/portraits/elena.png',
          text:
              'Ticket 1 lives right here: `CaseA-PC` fails physical link negotiation because a Cross-Over cord connects an MDI host to Switch `Faculty-SW1`. Swap it for Straight-Through UTP.',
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
          speakerRole: 'CASE LAB B · INSTRUCTOR 1F',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'Ticket 2 sits on `Faculty-PC1`: someone saved a tight `/30` mask (`255.255.255.252`) and bogus gateway `192.168.99.1`. Restore `/24` (`255.255.255.0`) and `192.168.22.1`!',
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
          speakerRole: 'CASE LAB C · INSTRUCTOR 1F',
          portraitAsset: 'assets/images/portraits/marissa.png',
          text:
              'Ticket 3 breaks domain lookups on `CaseC-PC`: IP pings pass, yet DNS points to `192.168.99.99`. Fix `CaseC-PC` DNS to `192.168.22.2` and test `enroll.oroquieta.edu.ph`!',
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
          speakerRole: 'SENIOR NETWORK INSTRUCTOR · DESIGN STUDIO 2F',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Order VLSM requirements largest to smallest (`/25`, `/27`, `/28`, `/30`), run Layer 2 isolation between kiosks and faculty PCs, and enable sticky port security on `Faculty-SW1 Fa0/1`.',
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
          speakerRole: 'SECURITY OPERATIONS · INSTRUCTOR 2F',
          portraitAsset: 'assets/images/portraits/gil.png',
          text:
              'Five clues trace OUI `000c.29` behind this partition to leftover Capstone hardware (`Rogue-Rig`) wired into `BSIT-SW1 Fa0/8`!',
        ),
        DialoguePage(
          speakerName: 'PROF. ISIDRO NAVARRO',
          speakerRole: 'ROGUE DEFENSE OPS',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Open Security Ops Rack Workbench, unplug `Rogue-Rig`, or shut down `BSIT-SW1 Fa0/8` to silence its stray route and DHCP daemon.',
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
          speakerRole: 'FINAL DEFENSE PANEL · INSTRUCTOR 2F',
          portraitAsset: 'assets/images/portraits/isidro.png',
          text:
              'Final oral defense check: verify IT, BFPT, BTLED, Registrar, Admin, and Instructor wings all reach `BSIT-Server`, clear Chapter 12 checks, and report back to pass!',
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
