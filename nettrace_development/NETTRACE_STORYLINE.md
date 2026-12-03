# NetTrace Campaign Storyline: Storm Over Iligan Bay and the Five Ghost Clues

## 1. Storyline Summary

**NetTrace** follows a BSIT Student Intern on day one at the **Oroquieta City Campus**, two hours before Enrollment Week opens. An overnight coastal squall off Iligan Bay pushed seawater into underground conduits, tripped circuit breakers across six campus buildings, and wiped unsaved switch configurations. The experience begins with an opening storm cutscene, followed by a minimalist **White Room Tutorial** where plain on-screen prompts teach first-time players controls, cables, IP numbers, and ping without assuming any prior networking knowledge. Once ready, a tricycle drops the intern off at the **Oroquieta Main Gate**, where Campus Security **Kuya Gil** greets them, points out the campus compass, and sends them to **Engr. Marco Dela Cruz** and **Ping** (the campus cat).

The story weaves **BSIT Networking 1 (ITN)** and **Networking 2 (SRWE)** modules into one continuous recovery mission paired with a mystery B-plot called **The Ghost Hunt**. During **Acts 1 to 3 (Networking 1)**, the intern restores the BSIT core, saves perishable cold-storage telemetry in BFPT through T568A/B crimping and Layer 2 switching, and replaces a burnt gateway in BTLED while learning binary/hex math, `/26` and `/30` subnetting, TCP/UDP ports, DNS/DHCP, and SSH hardening. During **Acts 4 to 6 (Networking 2)**, the intern segments Registrar traffic with VLANs, 802.1Q trunks, Port Security, Router-on-a-Stick, and Rapid PVST, then brings Admin online with DHCP relay, WLC wireless security, OSPF Area 0 routing, Extended ACLs, and PAT. Across all five campus districts, the intern logs **five phantom network clues** (flapping MACs, rogue DHCP offers, wall-jack violations, a hidden SSID, and a poisoned static route), tracing every clue into Faculty Security Operations. The mystery resolves in **Act 6** when the team uncovers an unlabelled student Capstone test rig powered back on during storm cleanup, before the intern completes a clean-slate Final Campus Defense before the full IT faculty panel.

### Complete Flow: Cutscene to Graduation

| Phase | Setting | Player Goal | Knowledge Level Required |
| :--- | :--- | :--- | :--- |
| **Opening Cutscene** | Oroquieta Bay & Campus Quad | Watch storm strike campus conduits and breakers before dawn | None (Story setup) |
| **Prologue Part A:** White Room Tutorial | Bright White Blueprint Room | Learn walking controls, HUD buttons, cable matching, IP typing, and PDU ping on 2 practice devices | Zero background (Everyday analogies) |
| **Prologue Part B:** Main Gate Drop-Off | Campus Gate -> BSIT Entrance | Step off shuttle, meet Kuya Gil, follow amber compass arrow to Engr. Marco | Plain navigation + orientation |
| **Acts 1 to 3:** Networking 1 | BSIT, BFPT, BTLED (18 Rooms) | Repair cables, crimp RJ-45s, configure switches, `/26` & `/30` subnets, routers, DNS, SSH | Builds Networking 1 (ITN) skills |
| **Acts 4 to 6:** Networking 2 | Registrar, Admin, Faculty (18 Rooms) | Configure VLANs, 802.1Q trunks, STP, DHCP relay, WLANs, OSPF, ACLs, PAT, Ghost Hunt | Builds Networking 2 (SRWE) skills |
| **Ending Cutscene** | Defense Room & Campus Quad | Campus enrollment opens; intern receives Operations badge | Full ITN + SRWE capstone mastery |

### Six-Act Campaign Progression Summary

| Act & Building | Course Focus | Campus Crisis | Key Networking 1 & 2 Concepts | Ghost Hunt Mystery Beat |
| :--- | :--- | :--- | :--- | :--- |
| **Act 1:** BSIT Building | Networking 1 (Mods 1 to 3) | Main server down, student lab unplugged before opening gate | Host vs intermediary roles, Straight/Cross-Over/Console cables, OSI/TCP-IP encapsulation, CLI basics | **Clue #1:** Unknown MAC `000c.2999.bad1` flaps on `BSIT-SW1 Fa0/12` |
| **Act 2:** BFPT Building | Networking 1 (Mods 4 to 7) | Corroded conduit threatens cold-storage samples | Bandwidth vs throughput, T568A/B crimping, duplex mismatch, Ethernet frames, ARP, switch MAC table | Cold-chain telemetry resumes; odd broadcast spikes drift from the west quad |
| **Act 3:** BTLED Building | Networking 1 (Mods 8 to 17) | Lightning fried distribution router; labs offline | Binary/decimal/hex math, `/26` & `/30` subnetting, Cisco 2911 swap, IPv6 SLAAC, TCP/UDP, DNS/HTTP, SSH | **Clue #2:** Rogue `.99` DHCP offer flashes on `BTLED-PC1` |
| **Act 4:** Registrar Building | Networking 2 (Mods 1 to 6) | Enrollment lines stall; shared LAN leaks records and loops | VLAN 10/20/30, 802.1Q trunks, Native VLAN, Port Security, Router-on-a-Stick, RSTP & EtherChannel | **Clue #3:** `000c.2999.bad1` triggers a Port Security restriction at Front Counter |
| **Act 5:** Admin Building | Networking 2 (Mods 7 to 15) | Campus internet blocked pending accounting security audit | DHCPv4 `ip helper-address`, SLAAC, WPA2 WLANs, static/floating routes, OSPFv2 Area 0, ACLs & PAT | **Clue #4:** Rogue SSID in Conference Room; **Clue #5:** Poisoned `192.168.99.254` route in Mailroom |
| **Act 6:** Faculty Building | Networking 2 (Mod 16 & Synthesis) | Senior panel tests troubleshooting under pressure | Divide-and-Conquer triage, 8 live L2/L3 trouble tickets, VLSM & HSRP design, clean-metal rebuild | **Payoff:** Trace all 5 clues to a forgotten Capstone lab rig in Sec Ops, then pass Final Defense |

---

## 2. Cutscene Sequence and Storyboards

NetTrace displays illustrated pixel-art cutscenes with typewriter captions before the tutorial and at major turning points so beginners feel the stakes behind every technical task. Players can tap `NEXT` or `SKIP` at any frame.

### Cutscene 0: Opening Cutscene ("Dawn After the Squall", Before Title Tutorial)

| Frame | Visual Scene & Camera Pan | Audio & SFX | On-Screen Narration / Caption |
| :--- | :--- | :--- | :--- |
| **Frame 1** | Wide pixel skyline of **Oroquieta City** along dark **Iligan Bay**. Lightning flashes over palm trees and campus rooftops as rain clears at 5:45 AM. | Distant thunder fade, coastal waves | *"Before sunrise over Iligan Bay, squall winds battered the Oroquieta City Campus power lines and flooded the underground network ducts."* |
| **Frame 2** | Rapid 3-panel campus montage: `BSIT-Server` chassis amber fault light blinks out; rainwater drips across a `BFPT` wall conduit; lightning sparks above the `BTLED` roof antenna. | Server fan whine spinning down, breaker click | *"Within minutes, every campus server dropped offline. Enrollment databases, cold-storage alarms, and lab portals went silent."* |
| **Frame 3** | Cut to **6:05 AM** at the campus front road. A blue-and-yellow tricycle slows to a stop as the **BSIT Student Intern** steps out adjusting a lanyard and laptop bag. Inside the IT Building window, **Engr. Marco** waves a flashlight while **Ping** hops onto a brick ledge. | Tricycle engine idle, morning bell chime | *"Two hours remain before Enrollment Week opens. Today marks your first morning as an IT Intern, and campus staff count on you to reconnect all six buildings from zero."* |
| **Transition** | Screen flashes cyan-to-white into a clean isometric blueprint void (`#F8FAFC` floor tiles). | Crisp boot-up synth chime | `[ENTERING ORIENTATION: THE WHITE ROOM]` |

### Mid-Campaign & Ending Cutscenes

| Trigger Point | Cutscene Title | Scene Summary & Emotional Beat |
| :--- | :--- | :--- |
| **After Act 1 (NOC Clear)** | *Cold-Chain Alarm* | Wall alarms inside BFPT flash red across the NOC monitor. Prof. Liza radios Engr. Marco that chiller temperatures keep climbing, sending the intern east across the quad. |
| **After Act 3 (BTLED Clear)** | *Halfway Sunrise (Gate Crowd)* | A wide camera pan shows morning crowds lining up outside the Registrar doors. Networking 1 physical infrastructure stands green; Act 4 shifts the pace into VLAN segmentation and enrollment security. |
| **After Act 5 (Admin Clear)** | *Shadows on the Corkboard* | Five red pin strings snap together across Kuya Gil's tablet map, converging on OUI `000c.29` and subnet `192.168.99.0/24` behind Faculty Security Operations. |
| **After Act 6 (Defense Pass)** | *Oroquieta Campus Online* | Drone-view pan across all six glowing campus buildings (`BSIT`, `BFPT`, `BTLED`, `REGISTRAR`, `ADMIN`, `FACULTY`) as green status beacons pulse overhead. Ping curls up warm on `BSIT-Server` while Engr. Marco hands over the Operations badge. |

---

## 3. Prologue: The White Room Tutorial and Main Gate Arrival

Because target players have **no prior background in computer networking**, NetTrace separates **learning game controls and basics** from live campus stress. Players practice inside a calm **White Room** before meeting real staff at the **Main Gate**.

### Phase A: The White Room Tutorial (`tutorial_white_room`)

The screen opens inside a bright **clean white minimalist room** (`14x14` pale alabaster grid `#F4F7FB` with faint cyan grid lines). A single glowing cyan floor marker (`MOVE HERE`) pulses three tiles ahead, **Ping** sits beside a warm workbench, and two isolated practice devices (`Practice-PC` and `Practice-SW1`) wait at the far wall. Floating crisp dark-slate guide banners appear one step at a time:

| Step | Guided On-Screen Prompt | Player Action & Beginner Explanation | Completion Trigger |
| :--- | :--- | :--- | :--- |
| **Step 1: Move** | *"Welcome to the White Room. Drag the circle pad on the bottom-left (or press `W A S D`) to walk onto the glowing cyan floor tile."* | Teaches movement with zero walls or NPCs blocking view. | Player steps onto target tile `(7, 6)`. |
| **Step 2: Talk & HUD** | *"Walk beside Ping and tap the gold Action button at the bottom-right (or press `E`). Notice your `FIELD GUIDE`, `FIELD KIT` bag, and `NOTES` icons at the top-right."* | Introduces proximity pop-in interaction and top-right HUD drawers. | Player talks to Ping (`Action` press). |
| **Step 3: Supply Box & Plain Analogies** | *"Every computer talks across physical paths. Open the cyan Supply Crate to collect your **Straight-Through Cable**. Think of a cable like a road, a Switch like a multi-plug power strip, and an IP address like a room number."* | Removes technical fear before touching the workbench; stocks 1 practice Straight-Through cord. | Player restocks `Practice Straight-Through` cable. |
| **Step 4: White-Room Cisco Practice** | *"Tap the practice desk to open your **Cisco Workbench** for the first time."*<br>1. Pick **Straight-Through** at the bottom.<br>2. Tap `Practice-PC` (`FastEthernet0`) -> tap `Practice-SW1` (`FastEthernet0/1`).<br>3. Tap `Practice-PC` in **SELECT** mode -> `IP CONFIG` -> enter `192.168.1.10` / `255.255.255.0`.<br>4. Tap **PDU PING** -> tap `Practice-PC` -> `Practice-SW1`! | Guided spotlight highlights each button inside `CampaignRackWorkbenchScreen`. Red LEDs explain why wrong choices fail without punishment. | Practice link turns green and `PDU PING` travels across the screen. |
| **Step 5: Campus Portal** | *"Great work! Step into the glowing blue doorway ahead to arrive at the **Oroquieta City Campus Main Gate**."* | Closes the White Room transition; full HUD turns active. | Player enters doorway tile `(7, 1)` -> triggers Main Gate Arrival. |

#### White Room Sample Scripted Dialogue

> **System Banner (White Room Spawn):** "ORIENTATION SIMULATION INITIALIZED. Follow the cyan floor prompt to move."
>
> **Ping:** "Meow! *(Welcome, intern! Zero networking experience? No problem. Before we fix Oroquieta Campus, let us test walking, picking up a cable, and sending one test message here where nothing can break.)*"
>
> **Ping (Step 3 Tutorial):** "Picture campus networking like mail delivery: an **IP address** marks your exact room number, a **Subnet Mask** marks which building you belong inside, and a **Cable** connects your door to the hallway switch."
>
> **System Banner (Step 4 Complete):** "TEST PACKET DELIVERED! Step through the blue Main Gate portal when ready."

---

### Phase B: Main Gate Drop-Off & Welcoming NPC Sequence

Stepping through the White Room doorway fades into the warm morning sunlight of **Oroquieta City Campus** (`campus` map at `(77.5, 92.0)`, right outside the Main Gate archway). Behind the intern, a campus shuttle pulls away down the main road while **Kuya Gil** stands beside the guardhouse holding a clipboard.

1. **Gate Welcome (`Kuya Gil`):** Kuya Gil greets the intern, checks their name on the morning shift roster, points out the campus buildings, and explains the **Amber Waypoint Arrow** (`BSIT 52m`) in the top-left HUD tracker.
2. **Guided Sidewalk Walk:** A soft glowing breadcrumb trail lines the paved campus sidewalk from the Main Gate north toward the **BSIT Building** entrance (`(77.5, 41.2)`), letting the player explore the basketball court and palm plaza along the way.
3. **BSIT Hand-Off (`Engr. Marco Dela Cruz`):** Engr. Marco waits under the BSIT blue awning beside the streetlamp, welcomes the intern with a zero-jargon three-part briefing, and invites them inside Room 1.1 (**Help Desk Lobby**) to start **Act 1**.

#### Main Gate & Arrival Scripted Dialogue

> **Kuya Gil (Main Gate Guard):** "Morning, intern! You stepped off the first morning shuttle right on time. Welcome to **Oroquieta City Campus**!"
>
> **Kuya Gil:** "Rough storm last night knocked out Wi-Fi and room computers across six buildings: **BSIT**, **BFPT**, **BTLED**, **Registrar**, **Admin**, and **Faculty**. No stress if this marks your first field job, everyone starts somewhere."
>
> **Kuya Gil:** "Keep an eye on that amber compass arrow up in your top-left tracker. Right now it points north toward **Engr. Marco** outside the **BSIT Building** (`52m`). Follow the paved sidewalk past the soccer field, and tap **FIELD GUIDE** anytime you want a plain reminder."
>
> *(Player walks north along the campus road and approaches Engr. Marco at the BSIT entrance.)*
>
> **Engr. Marco Dela Cruz:** "There is our newest intern! Thank you for jumping straight in before enrollment opens. Forget heavy jargon for now, we fix campus networks in three simple habits: check the wire (**Layer 1**), check the switch (**Layer 2**), and check the room numbers (**Layer 3**)."
>
> **Engr. Marco:** "Step right through this blue BSIT doorway into our **Help Desk Lobby**. **Ate Bea** will show you where our spare cables live."

---

### Phase C: Zero-Background Teaching Design (Analogy Before Acronym)

Every Networking 1 and Networking 2 concept opens with a familiar campus comparison before showing real Cisco IOS syntax:

| Technical Term | Plain Campus Analogy Shown First | Act Introduced |
| :--- | :--- | :--- |
| **Straight-Through Cable** | Standard road linking a house (PC) to the main street junction (Switch) | White Room & Act 1 |
| **Switch** | Multi-socket power strip reading labels on envelopes to deliver mail inside one building | White Room & Act 1 |
| **IPv4 Address (`192.168.10.2`)** | Exact campus room number written on an envelope | White Room & Act 1 |
| **Subnet Mask (`255.255.255.0`)** | Marks which digits name the building vs which digits name the room inside | White Room & Act 1 |
| **Ping / ICMP** | Knocking on a friend's door and listening for them to shout back "I am home!" | White Room & Act 1 |
| **ARP (`arp -a`)** | Calling out a classmate's name in a room so they raise their hand and show their seat | Act 2 (BFPT) |
| **Router & Default Gateway** | Guard desk at the building exit holding maps to every other building on campus | Act 3 (BTLED) |
| **DNS (`enroll.oroquieta.edu.ph`)** | Campus phonebook turning a person's name into their exact phone number | Act 3 (BTLED) |
| **VLAN (`10 / 20 / 30`)** | Colored ID lanyards keeping Students, Staff, and Printers in separate lanes sharing one hallway | Act 4 (Registrar) |
| **802.1Q Trunk** | Express campus shuttle bus tagging each passenger's colored lanyard tag across two buildings | Act 4 (Registrar) |
| **Spanning Tree (`STP`)** | Traffic officer closing one bridge lane so circling cars stop gridlocking a roundabout | Act 4 (Registrar) |
| **ACL & NAT/PAT** | Gate guard checking ID badges (`ACL`) plus one shared campus phone line (`PAT`) calling outside numbers | Act 5 (Admin) |

---

## 4. Full Campus Cast (24 Characters)

| ID | Name | Role | Primary Building | Narrative Role & Lesson Focus |
| :--- | :--- | :--- | :--- | :--- |
| `player` | BSIT Intern | Student Field Technician | All Campus | Protagonist learning Networking 1 and 2 in production |
| `marco` | Engr. Marco Dela Cruz | IT Department Head & Mentor | BSIT | Assigns campus recovery, teaches racks, CLI, NOC triage, co-chairs defense |
| `ping` | Ping | Campus Cat & Hint Companion | All Campus | Tracks hardware warmth, gives CLI hints in Field Guide and Workbench |
| `bea` | Ate Bea | IT Help-Desk Assistant | BSIT | Logs initial outage tickets, manages cable stock |
| `dodong` | Kuya Dodong | IT Lab Technician | BSIT | Pairs workstation NICs, demonstrates Layer 1/2 lab cabling |
| `elena` | Prof. Elena Cruz | Networking 1 Lecturer | BSIT & Faculty | Teaches OSI/TCP-IP encapsulation and Layer-by-Layer troubleshooting |
| `liza` | Prof. Liza Magsaysay | Food-Processing Lab Head | BFPT | Guards cold-storage uptime, explains frames, duplex, and QC sign-off |
| `tonyo` | Mang Tonyo | Maintenance & Cabling Tech | BFPT | Teaches T568A/B crimping, RJ-45 testing, bottom-up Layer 1 checks |
| `jessa` | Jessa | BFPT Student Technician | BFPT | Monitors PLC sensor telemetry, demonstrates switch MAC learning and ARP |
| `jay` | Jay | BTLED Math Lab Student | BTLED | Races binary, decimal, and hex drills with the intern |
| `rowena` | Ma'am Rowena Pascual | Addressing & Security Instructor | BTLED | Teaches FLSM/VLSM subnetting and leads Chapter 3 SSH/hardening audit |
| `benjie` | Sir Benjie Alcantara | Router Technician | BTLED | Unbolts storm-damaged router, teaches L3 forwarding and IPv6 basics |
| `aileen` | Ma'am Aileen Dizon | Transport Coordinator | BTLED | Demonstrates TCP handshakes, UDP streams, and well-known ports |
| `cesar` | Sir Cesar | Web Services Administrator | BTLED | Runs HTTP, DNS, DHCP, and SMTP server labs |
| `lito` | Lito | Registrar Student Assistant | Registrar | Maps Staff, Student, and Printer VLAN isolation |
| `vic` | Mr. Vic Ramos | Registrar IT Officer | Registrar | Manages 802.1Q trunking, native VLANs, and Router-on-a-Stick |
| `cora` | Ate Cora Villanueva | Campus Registrar | Registrar | Catches Ghost Clue #3, leads STP loop fix and Enrollment Hall go-live |
| `grace` | Ms. Grace Santos | Accounting Head | Admin | Configures DHCPv4 scopes/relay, SLAAC, and Single-Area OSPFv2 |
| `jo` | Engr. Jo | Wireless Contractor | Admin | Deploys campus SSIDs, WPA2 security, and traps Rogue AP (Ghost Clue #4) |
| `tomas` | Mr. Tomas Dela Pena | ISP Line Technician | Admin | Restores WAN static/default routes and traces Ghost Clue #5 |
| `gil` | Kuya Gil | Campus Security Officer | Admin & Faculty | Locks ACLs/NAT rules and tracks physical port traces in Sec Ops |
| `alfonso` | Dr. Alfonso Reyes | VP for Administration | Admin | Authorizes campus internet cutover after Checkpoint 5 audit |
| `marissa` | Prof. Marissa Lim | Networking 2 Lecturer | Faculty | Issues live VLAN, trunk, OSPF, ACL, and NAT trouble tickets |
| `isidro` | Prof. Isidro Navarro | Senior Network Instructor | Faculty | Leads design studio, Ghost Hunt synthesis, and Final Campus Defense |

---

## 5. Campus Addressing Blueprint

| Building | Subnet / Prefix | VLANs | Core Gateway / Router Link | Key Hosts & Services |
| :--- | :--- | :--- | :--- | :--- |
| **BSIT Building** | `192.168.10.0/24` | VLAN 1 (Mgmt), VLAN 20 (Faculty Srv) | `Core-R1` `Gi0/0` (`192.168.10.1/24`) | `BSIT-Server` (`192.168.10.2`), `BSIT-LabPC` (`192.168.10.10`), DNS/Web (`enroll.oroquieta.edu.ph`) |
| **BFPT Building** | `192.168.30.0/26` | VLAN 30 (Cold Chain & Sensors) | `Core-R1` `Gi0/2` (`192.168.30.1/26`) | `BFPT-SW1`, `BFPT-PC1` (`192.168.30.10` via IOS DHCP pool `BFPT`) |
| **BTLED Building** | `192.168.40.0/24` | VLAN 40 (Lab & Services) | `BTLED-R2` `Gi0/1` (`192.168.40.1/24`), WAN `10.0.0.0/30` (`Core-R1` `10.0.0.1` to `BTLED-R2` `10.0.0.2`) | `BTLED-SW1`, `BTLED-PC1` (`192.168.40.10`), static + default routing |
| **Registrar Building** | `192.168.20.0/24`, `192.168.21.0/24`, `192.168.23.0/24` | VLAN 10 (`STAFF`), VLAN 20 (`STUDENT`), VLAN 30 (`PRINTER`), VLAN 99 (`NATIVE`) | `Core-R1` `Gi0/1.10`, `.20`, `.30` (Router-on-a-Stick) | `Registrar-PC` (`192.168.20.10`), Enrollment Terminals, Port Security & RSTP |
| **Admin Building** | `192.168.50.0/24`, `192.168.55.0/24` (WLAN) | VLAN 50 (`ADMIN`), VLAN 55 (`WLAN-STAFF`), VLAN 56 (`WLAN-GUEST`) | `Core-R1` to `Admin-R3` (`10.0.0.4/30`, OSPF Area 0) & `ISP-R0` (`203.177.12.2/30`) | `Accounting-PC`, `WLC-Campus`, Extended ACLs + PAT overload |
| **Faculty Building** | `192.168.22.0/24` | VLAN 10 (`STUDENT` Kiosk), VLAN 20 (`FACULTY`) | Trunk `Faculty-SW1 Gi0/1` to `BSIT-SW1 Gi0/2` (802.1Q) | `Faculty-PC1` (`192.168.22.10`), `Student-Kiosk` (`192.168.22.99`), `BSIT-Server` VLAN 20 NIC (`192.168.22.2`) |
| **Campus IPv6 Dual-Stack** | `2001:db8:acad::/48` | Mapped per building subnet (`/64` per VLAN) | `Core-R1` (`2001:db8:acad:10::1/64`) | SLAAC & Stateless DHCPv6 verification in BTLED and Admin |

---

## Part I: Networking 1 (Introduction to Networks, Acts 1 to 3)

### Act 1: BSIT Building, First Day Outage (Foundations, Cabling & CLI)

> **Engr. Marco Dela Cruz (Campus Entrance):** "Morning, intern. Coastal gusts off Iligan Bay tripped the breakers across all six Oroquieta campus buildings before dawn, and enrollment opens at eight. Grab patch cords inside the BSIT Building, inspect the racks, and bring our core LAN back online."
>
> **Ping:** "Mrrrow! *(Pads straight toward the warm Help Desk door.)*"

#### Room 1.1: Help Desk Lobby (`it_help_desk`, 1F)
- **NPC:** Ate Bea
- **Networking 1 Lesson:** Network Fundamentals, End Devices, Intermediary Devices, Outage Triage
- **Story Beat:** Ate Bea stacks pink trouble slips from every department. She shows the intern how separate campus outages trace back to one dark distribution core in the IT Building, then opens the supply cart.
- **Sample Dialogue:**
  - **Ate Bea:** "Five buildings called in the dark, and every ticket leads right back to our BSIT core! Before opening a switch chassis, sort end devices from intermediary gear so we know which hops forward packets."
  - **Ate Bea:** "Grab fresh Straight-Through, Cross-Over, and Console cables from the cart. Next door, Kuya Dodong waits inside Computer Lab 1."
- **Workbench Lab Task:** Inspect topology layout, classify end hosts (`PC`, `Server`) vs intermediary devices (`Switch`, `Router`), and restock Straight-Through, Cross-Over, and Console cables from the supply cart.
- **Unlocked Study Note:** Hosts initiate or consume traffic; switches forward frames inside one LAN; routers bridge distinct networks.

#### Room 1.2: Computer Lab 1 (`it_computer_lab1`, 1F)
- **NPC:** Kuya Dodong
- **Networking 1 Lesson:** Host Hardware, NICs, Link Lights, Copper Straight-Through vs Cross-Over
- **Story Beat:** Rows of student PCs sit dark. Kuya Dodong points out unplugged RJ-45 leads behind the bench while Ping swats an amber port LED.
- **Sample Dialogue:**
  - **Kuya Dodong:** "Computers and switches sit on opposite wiring sides, MDI vs MDI-X. Pick a Copper Straight-Through cord to link `BSIT-LabPC` into `BSIT-SW1`."
  - **Ping:** "Meow! *(Wait three beats or press +30S STP until the amber circle turns to a green triangle.)*"
- **Workbench Lab Task:** Wire `BSIT-LabPC Fa0` to `BSIT-SW1 Fa0/2` with a **Straight-Through** UTP cable and confirm a green link indicator after STP convergence (`+30S STP`).
- **Unlocked Study Note:** Unlike devices (PC/Server/Router to Switch) use Copper Straight-Through; like devices (Switch to Switch, Router to PC) use Cross-Over.

#### Room 1.3: Server Room (`it_server_room`, 1F)
- **NPC:** Engr. Marco Dela Cruz
- **Networking 1 Lesson:** Racks, Servers, Console Rollover Access, Local LAN IPv4 Addressing
- **Story Beat:** Cool air hums around `BSIT-Server` and `Core-R1`. Water tripped the UPS before dawn, dropping `BSIT-Server` offline. As power returns, an unfamiliar MAC flaps on `BSIT-SW1 Fa0/12`. **(Ghost Clue #1: Phantom MAC Flapping.)**
- **Sample Dialogue:**
  - **Engr. Marco:** "Servers need predictable addresses so every workstation finds them on `192.168.10.2`. Power up `BSIT-Server`, patch it into `BSIT-SW1 Fa0/1`, and attach your Console cord to port `Console0`."
  - **Engr. Marco:** "Hang on... did you plug anything into `Fa0/12`? Unknown MAC `000c.2999.bad1` showed up twice on the port log and dropped. Log that as **Ghost Clue #1**."
- **Workbench Lab Task:** Power on `BSIT-Server`, patch `BSIT-Server Fa0` to `BSIT-SW1 Fa0/1` (Straight-Through), attach a cyan Console cord to `BSIT-SW1 Console0`, and set `BSIT-Server` IPv4 to `192.168.10.2 / 255.255.255.0`.
- **Unlocked Study Note:** Servers rely on static IPv4 configuration and clean Layer 2 switching before clients query services.

#### Room 1.4: Model Room (`it_model_room`, 2F)
- **NPC:** Prof. Elena Cruz
- **Networking 1 Lesson:** OSI 7-Layer Model, TCP/IP 4-Layer Suite, Encapsulation & PDUs
- **Story Beat:** Prof. Elena maps campus cables onto an illuminated OSI stack on the whiteboard. She asks the intern to trace an enrollment query down to electrical signals.
- **Sample Dialogue:**
  - **Prof. Elena:** "Physical LEDs blink green, now prove you can read the layers riding across that copper! Send a test packet from `BSIT-LabPC` to `BSIT-Server` and watch headers wrap each layer."
  - **Ping:** "Purrr... *(Taps Layer 4 Segment, Layer 3 Packet, Layer 2 Frame cards in order.)*"
- **Workbench Lab Task:** Run an animated **PDU PING** from `BSIT-LabPC` to `BSIT-Server`, inspect encapsulation steps (`Data -> Segment -> Packet -> Frame -> Bits`), and clear the layer quiz.
- **Unlocked Study Note:** Encapsulation order (Data, Segment, Packet, Frame, Bits) pairs application payloads with Transport ports, IP headers, and MAC frames.

#### Room 1.5: Console Room (`it_console_room`, 2F)
- **NPC:** Engr. Marco Dela Cruz
- **Networking 1 Lesson:** Host & IOS CLI Verification (`ipconfig`, `ping`, `tracert`, `show interfaces`)
- **Story Beat:** Engr. Marco pulls up a dark terminal window. Green icons hide config mistakes unless command-line output confirms every hop.
- **Sample Dialogue:**
  - **Engr. Marco:** "GUI checkmarks lie when a wrong mask hides inside a NIC. Open `BSIT-LabPC` Command Prompt for `ipconfig` and `ping`, then run `show interfaces status` over your rollover console."
- **Workbench Lab Task:** Run `ipconfig /all` and `ping 192.168.10.2` on `BSIT-LabPC`, then open `BSIT-SW1` CLI to execute `show mac address-table` and `show ip interface brief`.
- **Unlocked Study Note:** Structured CLI checks verify local IP (`ipconfig`), reachability (`ping`), path (`tracert`), and switch port states.

#### Room 1.6: NOC Office (`it_noc_office`, 2F, Checkpoint 1)
- **NPC:** Engr. Marco Dela Cruz
- **Checkpoint Goal:** Bring the BSIT Building LAN online.
- **Sample Dialogue:**
  - **Engr. Marco:** "Clean pings at zero percent loss across `BSIT-LabPC` and `BSIT-Server`! You earned field clearance. Head east to the **BFPT Food-Tech Building** next before their cold-storage samples spoil."
- **Verification Gate:** `BSIT-Server` online at `192.168.10.2/24`, `BSIT-LabPC` pinging `192.168.10.2`, Ghost Clue #1 recorded.

---

### Act 2: BFPT Building, Cold Chain Crisis (Physical Layer, Ethernet & ARP)

> **Prof. Liza Magsaysay (BFPT Loading Dock):** "Over here, intern! Rainwater flooded our conduit trench and knocked our refrigeration sensors offline. Chiller temperatures climb every ten minutes."

#### Room 2.1: Cold Storage Entrance (`bfpt_cold_entrance`, 1F)
- **NPC:** Prof. Liza Magsaysay
- **Networking 1 Lesson:** Physical Layer Fundamentals, Bandwidth, Throughput, Latency, Noise & Attenuation
- **Story Beat:** Prof. Liza checks a digital clipboard outside frost-rimmed steel doors. She points out why thick metal walls block Wi-Fi and long copper pulls weaken signals.
- **Sample Dialogue:**
  - **Prof. Liza:** "Thick steel panels crush radio signals, and running unshielded copper past heavy compressor motors invites EMI noise. Keep copper segments under 100 meters, and choose Fiber for building-to-building trunks."
- **Workbench Lab Task:** Evaluate distance/EMI constraints and select Copper UTP (under 100 m indoor) vs Fiber Optic (inter-building core uplink) for BFPT runs.
- **Unlocked Study Note:** Bandwidth marks theoretical link capacity, whereas throughput measures real transfer speed minus overhead, latency, and noise.

#### Room 2.2: Packaging Lab (`bfpt_packaging_lab`, 1F)
- **NPC:** Mang Tonyo
- **Networking 1 Lesson:** UTP Cabling Standards, RJ-45 Pinouts, T568A & T568B Crimping
- **Story Beat:** Mang Tonyo lays bare copper pairs beside a brass crimping tool. Movers yanked patch cords out of their RJ-45 boots overnight.
- **Sample Dialogue:**
  - **Mang Tonyo:** "A sloppy twist lets crosstalk ruin data! Match T568B pairs on both plugs (`White-Orange, Orange, White-Green, Blue...`) for a clean Straight-Through cable, or cross T568A to T568B for switch trunks."
- **Workbench Lab Task:** Assemble a **T568B Straight-Through** pinout and a **T568A-to-T568B Cross-Over** pinout in the interactive cable tester until all 8 wire-map LEDs light green.
- **Unlocked Study Note:** Ethernet 10/100 uses pins 1-2 and 3-6; Gigabit Ethernet uses all 4 twisted pairs.

#### Room 2.3: Processing Floor (`bfpt_processing_floor`, 1F)
- **NPC:** Prof. Liza Magsaysay
- **Networking 1 Lesson:** Data Link Layer, Ethernet Frame Format, MAC Addresses, Half/Full Duplex
- **Story Beat:** Conveyor optical counters drop readings because an older PLC locks onto half duplex while `BFPT-SW1` forces full duplex, flooding frame-check sequence errors.
- **Sample Dialogue:**
  - **Prof. Liza:** "Look at the interface counters on `BFPT-SW1 Fa0/1`! Late collisions keep climbing because one end listens before talking while the other transmits nonstop."
- **Workbench Lab Task:** Inspect duplex errors on `BFPT-SW1 Fa0/1` in IOS CLI, match speed/duplex (`duplex full`, `speed 100`), and verify clean frame counters.
- **Unlocked Study Note:** 48-bit MAC addresses identify hardware at Layer 2; duplex mismatches cause late collisions and slow links.

#### Room 2.4: Sensor Control Room (`bfpt_sensor_control`, 2F)
- **NPC:** Jessa
- **Networking 1 Lesson:** Switch Operation (Learn, Flood, Filter), MAC Address Table, ARP Resolution
- **Story Beat:** Jessa replaced a dead chiller probe (`BFPT-Sensor1`), yet `BFPT-PC1` lacks its destination MAC until the switch floods the first ARP request.
- **Sample Dialogue:**
  - **Jessa:** "Our monitoring station knows the sensor IP address, not its burned-in MAC address! Run an ARP clear and `ping`, then watch how `BFPT-SW1` learns the port in `show mac address-table`."
- **Workbench Lab Task:** Clear ARP on `BFPT-PC1` (`arp -d`), run `ping`, observe initial switch broadcast flooding followed by unicast filtering, and inspect `arp -a`.
- **Unlocked Study Note:** ARP maps IPv4 to MAC via broadcasts; switches learn MAC tables on the fly from incoming frame source addresses.

#### Room 2.5: Repair Workshop (`bfpt_repair_workshop`, 2F)
- **NPC:** Mang Tonyo
- **Networking 1 Lesson:** Bottom-Up Troubleshooting (Layer 1 Physical to Layer 2 Data Link)
- **Story Beat:** Mang Tonyo holds up a water-soaked Cat6 uplink pulled from the wall riser. Verdigris coats pins 3 and 6.
- **Sample Dialogue:**
  - **Mang Tonyo:** "Folks waste hours typing IP commands when water ate the plug! Unplug that soaked uplink between `Core-R1 Gi0/2` and `BFPT-SW1 Gi0/1`, and snap in a dry Straight-Through cord."
- **Workbench Lab Task:** Use **UNPLUG** mode to pull the damaged cable between `Core-R1 Gi0/2` and `BFPT-SW1 Gi0/1`, then attach a fresh Straight-Through uplink from the Field Kit.
- **Unlocked Study Note:** Bottom-up troubleshooting validates physical power, cables, and link LEDs before diagnosing switch or IP configs.

#### Room 2.6: Quality Control Lab (`bfpt_qc_lab`, 2F, Checkpoint 2)
- **NPC:** Prof. Liza Magsaysay
- **Checkpoint Goal:** Stabilize cold-chain switching and uplink integrity.
- **Sample Dialogue:**
  - **Prof. Liza:** "Chiller telemetry reports zero frame drops! Thank you, intern. Jessa also spotted stray broadcast frames drifting from the **BTLED Building** to the north."
- **Verification Gate:** Corroded BFPT uplink replaced (`Core-R1 Gi0/2` <-> `BFPT-SW1 Gi0/1`), duplex matched, `BFPT-SW1` MAC table populated.

---

### Act 3: BTLED Building, The Subnetting Trials (IPv4 Math, Network/Transport/App Layers)

> **Sir Benjie Alcantara (BTLED Courtyard):** "Watch out for the smell of burnt solder inside, intern. Lightning fried our distribution router, and half our labs lost DHCP leases and web access."

#### Room 3.1: Math Lab (`btled_math_lab`, 1F)
- **NPC:** Jay
- **Networking 1 Lesson:** Number Systems: Binary, Decimal, Hexadecimal Conversions
- **Story Beat:** Jay covers two whiteboards in powers of two and nibble hex charts. He refuses to hand over rack keys until the intern proves fluency across base-2, base-10, and base-16.
- **Sample Dialogue:**
  - **Jay:** "Switches read hex nibbles in MACs, and routers mask binary ones! Convert `192`, `255.255.255.192`, and hex `0xFF` right here before we open the teaching lab."
- **Workbench Lab Task:** Solve three live conversions on the Math Drill Console (`192.168.40.1` to binary, `11000000` to decimal, `FF` hex to binary/decimal).
- **Unlocked Study Note:** Eight bits form one IPv4 octet (`128..1`); four bits form one hex character (`0..F`) in MAC and IPv6 notation.

#### Room 3.2: Teaching Lab (`btled_teaching_lab`, 1F)
- **NPC:** Ma'am Rowena Pascual
- **Networking 1 Lesson:** IPv4 Subnetting, Network/Broadcast/Host Ranges, FLSM & VLSM
- **Story Beat:** Ma'am Rowena outlines exact campus host counts so zero address blocks go to waste: `/26` for BFPT (`62` hosts), `/24` for BTLED, and `/30` (`2` hosts) for point-to-point WAN uplinks. While checking `BTLED-PC1`, a phantom `.99` DHCP lease interrupts the screen. **(Ghost Clue #2: Rogue DHCP Offer Origin Pointing Toward `192.168.99.254`.)**
- **Sample Dialogue:**
  - **Ma'am Rowena:** "A `/24` wastes over two hundred addresses on a small chiller lab. Carve `/26` (`255.255.255.192`) on `Core-R1 Gi0/2`, build IOS pool `BFPT`, and watch `BFPT-PC1` pull a clean lease."
  - **Ping:** "Hiss! *(Swipes at a rogue lease packet offering `192.168.99.254` before the real router answers.)*"
  - **Ma'am Rowena:** "Whoa! Something injected a fake `.99` gateway onto the wire. Note that down as **Ghost Clue #2**!"
- **Workbench Lab Task:** Set `Core-R1 Gi0/2` to `192.168.30.1 255.255.255.192`, configure `ip dhcp pool BFPT`, and verify `BFPT-PC1` leases `192.168.30.x/26`.
- **Unlocked Study Note:** Host capacity equals `2^h - 2`; `/26` reserves 6 host bits (62 usable hosts), whereas `/30` fits two router endpoints.

#### Room 3.3: Router Workshop (`btled_router_workshop`, 1F)
- **NPC:** Sir Benjie Alcantara
- **Networking 1 Lesson:** Network Layer Forwarding, Routers, Default Gateways, ICMP & IPv6 Basics
- **Story Beat:** Charred scorch marks coat the old router bay. Sir Benjie helps the intern unbolt the dead chassis and mount the Spare `Cisco 2911` brought from BSIT.
- **Sample Dialogue:**
  - **Sir Benjie:** "Switches forward inside one subnet; routers bridge across subnets. Bolt in our Spare `2911` (`BTLED-R2`), wire `Gi0/0` to `Core-R1 Gi0/3` with Cross-Over (`10.0.0.2/30`), and wire `Gi0/1` to `BTLED-SW1` (`192.168.40.1/24`)."
  - **Sir Benjie:** "Turn on `ipv6 unicast-routing` and assign `2001:db8:acad:40::1/64` too so dual-stack lab tests run."
- **Workbench Lab Task:** Mount `BTLED-R2` from Hardware tray, cable `Gi0/0` (Cross-Over to `Core-R1 Gi0/3`) and `Gi0/1` (Straight-Through to `BTLED-SW1`), configure `/30` + `/24` + `/64` IPs, and run ICMP `ping`.
- **Unlocked Study Note:** Routers inspect destination IP packets and decrement TTL while rewriting Layer 2 headers at each hop.

#### Room 3.4: Transport Room (`btled_transport_room`, 2F)
- **NPC:** Ma'am Aileen Dizon
- **Networking 1 Lesson:** Transport Layer: TCP 3-Way Handshake, Flow Control, UDP & Port Numbers
- **Story Beat:** Ma'am Aileen displays active socket queues: grading portals require ordered TCP delivery (`80`/`443`), whereas DNS lookups and live audio paging rely on low-overhead UDP (`53`, `67/68`).
- **Sample Dialogue:**
  - **Ma'am Aileen:** "TCP shakes hands (`SYN`, `SYN-ACK`, `ACK`) and resends dropped segments; UDP sends fire-and-forget datagrams. Trace both from `BTLED-PC1` to `BSIT-Server` and match ports `22`, `53`, `67`, `80`, and `443`."
- **Workbench Lab Task:** Trigger HTTP (`TCP 80`) and DNS (`UDP 53`) PDU flows from `BTLED-PC1` to `BSIT-Server` and complete the port-to-protocol check.
- **Unlocked Study Note:** Multiplexing relies on port numbers: TCP ensures reliable ordered streams; UDP prioritizes minimal latency.

#### Room 3.5: Services Lab (`btled_services_lab`, 2F)
- **NPC:** Sir Cesar
- **Networking 1 Lesson:** Application Layer Services: HTTP, DNS, DHCP, FTP, Email (`SMTP`/`IMAP`)
- **Story Beat:** Sir Cesar reloads the campus web portal while students complain that typing `enroll.oroquieta.edu.ph` hangs in every browser.
- **Sample Dialogue:**
  - **Sir Cesar:** "No student memorizes `192.168.10.2`! Enable the DNS daemon on `BSIT-Server`, map `enroll.oroquieta.edu.ph` to `192.168.10.2`, point `BTLED-PC1` DNS toward `192.168.10.2`, and verify `nslookup`."
- **Workbench Lab Task:** Turn DNS `ON` on `BSIT-Server`, add record `enroll.oroquieta.edu.ph -> 192.168.10.2`, configure client DNS fields, and test name resolution.
- **Unlocked Study Note:** DNS translates domain names to IPv4/IPv6 addresses before HTTP, FTP, or mail clients open Transport sockets.

#### Room 3.6: Security Lab (`btled_security_lab`, 2F, Checkpoint 3)
- **NPC:** Ma'am Rowena Pascual
- **Checkpoint Goal:** Harden IOS routers and clear Networking 1 capstone sign-off.
- **Sample Dialogue:**
  - **Ma'am Rowena:** "Our BTLED links run clean, yet `show running-config` shows plain passwords and open Telnet lines! Lock `BTLED-R2` down with `enable secret`, RSA keys, and `transport input ssh` before advancing to Networking 2 over at the **Registrar Building**."
- **Workbench Lab Task:** Configure `enable secret`, `service password-encryption`, `ip domain-name oroquieta.edu.ph`, `crypto key generate rsa`, local user login, and `transport input ssh` on `BTLED-R2`.
- **Verification Gate:** `BTLED-R2` mounted and hardened with SSHv2, `/26` DHCP live, DNS resolving `enroll.oroquieta.edu.ph`, Ghost Clue #2 logged.

---

## Part II: Networking 2 (Switching, Routing & Wireless Essentials, Acts 4 to 6)

### Act 4: Registrar Building, Enrollment Day Rush (VLANs, Trunks, Security & STP)

> **Ate Cora Villanueva (Registrar Lobby):** "Students already fill the hallway benches, intern! Staff PCs, student kiosks, and receipt printers sit mixed on one switch domain, and someone created a switching loop upstairs!"

#### Room 4.1: Records Room (`reg_records_room`, 1F)
- **NPC:** Lito
- **Networking 2 Lesson:** Virtual LANs (VLANs): Staff, Student & Printer Segmentation
- **Story Beat:** Lito points out ARP broadcasts from student kiosks hitting confidential registrar terminals. Splitting one switch into logical VLANs keeps academic records separate.
- **Sample Dialogue:**
  - **Lito:** "Every port defaulted back to VLAN 1 after the power blink! Create VLAN 10 (`STAFF`), VLAN 20 (`STUDENT`), and VLAN 30 (`PRINTER`), then bind access ports so student kiosks stay off staff machines."
- **Workbench Lab Task:** Define VLANs 10/20/30 (`Registrar-SW1` and `Faculty-SW1` VLAN 10/20 policy) and assign access ports (`switchport mode access`, `switchport access vlan <id>`).
- **Unlocked Study Note:** VLANs segment one physical switch into multiple Layer 2 broadcast domains for security and broadcast control.

#### Room 4.2: Wiring Closet (`reg_wiring_closet`, 1F)
- **NPC:** Mr. Vic Ramos
- **Networking 2 Lesson:** IEEE 802.1Q Trunking, Tagged Frames, Native VLAN Security
- **Story Beat:** Mr. Vic opens a cramped closet under the stairs where multiple floor switches merge into one Cross-Over backbone uplink.
- **Sample Dialogue:**
  - **Mr. Vic:** "Access ports carry one VLAN; trunk links tag multiple VLANs with 802.1Q headers across switches. Set `switchport mode trunk` across `Faculty-SW1 Gi0/1` and `BSIT-SW1 Gi0/2`, and move the native VLAN off default VLAN 1 onto VLAN 99."
- **Workbench Lab Task:** Wire a **Cross-Over** trunk between `Faculty-SW1 Gi0/1` and `BSIT-SW1 Gi0/2`, configure `switchport mode trunk` and `switchport trunk native vlan 99`, and verify `Faculty-PC1` reaches `BSIT-Server` (`192.168.22.2`).
- **Unlocked Study Note:** 802.1Q adds a 4-byte VLAN tag on trunks; consistent native VLANs prevent VLAN-hopping attacks.

#### Room 4.3: Front Counter (`reg_front_counter`, 1F)
- **NPC:** Ate Cora Villanueva
- **Networking 2 Lesson:** Switch Port Security, MAC Limiting, Sticky MAC, Violation Actions
- **Story Beat:** Behind the public counter, a loose patch cord hangs below an empty kiosk slot. Switch logs flag `000c.2999.bad1` moments before the cord vanished. **(Ghost Clue #3: Port Security Violation Matching `BSIT-SW1` Phantom MAC.)**
- **Sample Dialogue:**
  - **Ate Cora:** "Same phantom MAC (`000c.2999.bad1`) tried spoofing our front counter port right before the crowd walked in! Lock these wall jacks down with sticky Port Security (`maximum 1`, `violation restrict`) and shut down spare ports."
- **Workbench Lab Task:** Enable `switchport port-security`, set `maximum 1`, configure `mac-address sticky` and `violation restrict`, and inspect `show port-security`.
- **Unlocked Study Note:** Port Security limits MAC counts per access port and blocks rogue wall-jack swaps via `protect`, `restrict`, or `shutdown`.

#### Room 4.4: Registrar Server Room (`reg_server_room`, 2F)
- **NPC:** Mr. Vic Ramos
- **Networking 2 Lesson:** Inter-VLAN Routing (Router-on-a-Stick Subinterfaces & SVI Concepts)
- **Story Beat:** VLAN 10 staff PCs must send jobs to VLAN 30 printers and query `BSIT-Server` (`192.168.10.2`), requiring a Layer 3 gateway across VLAN boundaries.
- **Sample Dialogue:**
  - **Mr. Vic:** "VLANs lock traffic apart at Layer 2, so `Core-R1 Gi0/1` needs dot1Q subinterfaces (`.10`, `.20`, `.30`) to route between them! Set `Registrar-PC` Gateway to `192.168.20.1` and DNS to `192.168.10.2`."
- **Workbench Lab Task:** Configure `Core-R1` subinterfaces (`int g0/1.10`, `encapsulation dot1Q 10`, `ip address 192.168.20.1 255.255.255.0`), update `Registrar-PC` settings, and verify `enroll.oroquieta.edu.ph`.
- **Unlocked Study Note:** Router-on-a-Stick splits one physical router port into tagged subinterfaces so separate VLANs exchange packets through Layer 3.

#### Room 4.5: Archive Room (`reg_archive_room`, 2F)
- **NPC:** Ate Cora Villanueva
- **Networking 2 Lesson:** Spanning Tree Protocol (STP/RSTP), Broadcast Storms & Link Redundancy (`EtherChannel`)
- **Story Beat:** Twin parallel cables plugged between archive switches triggered an endless broadcast loop, driving CPU load to 99% and freezing receipt printers.
- **Sample Dialogue:**
  - **Ate Cora:** "Two redundant uplinks feel safe until Ethernet broadcasts circle forever! Activate `rapid-pvst`, set our closet switch as Root Bridge (`priority 4096`), or bind twin ports into one `LACP` EtherChannel."
- **Workbench Lab Task:** Enable `spanning-tree mode rapid-pvst`, set Root priority `4096`, confirm alternate port enters `BLK` state (or bundle `channel-group 1 mode active`), and drop switch CPU load.
- **Unlocked Study Note:** STP eliminates Layer 2 loops by blocking redundant paths until a primary link fails; EtherChannel aggregates multiple physical links into one logical port.

#### Room 4.6: Enrollment Hall (`reg_enrollment_hall`, 2F, Checkpoint 4)
- **NPC:** Ate Cora Villanueva
- **Checkpoint Goal:** Launch live Enrollment Day processing.
- **Sample Dialogue:**
  - **Ate Cora:** "Every enrollment window prints clean receipts, and student kiosks stay isolated! Head across to the **Admin Building** next so VP Reyes can authorize external internet access."
- **Verification Gate:** VLANs 10/20/30 active, 802.1Q trunk to BSIT working, Port Security enabled, `Registrar-PC` reaching `enroll.oroquieta.edu.ph`, STP loop cleared, Ghost Clue #3 logged.

---

### Act 5: Admin Building, Open the Gates (DHCP/Relay, Wireless, Routing, OSPF, ACLs & NAT)

> **Dr. Alfonso Reyes (Admin Atrium):** "Internal enrollment hums, intern, yet our external ISP pipe stays shut. Ms. Grace, Engr. Jo, Mr. Tomas, and Kuya Gil wait inside to verify DHCP relay, Wi-Fi security, dynamic routing, ACLs, and NAT before I sign off."

#### Room 5.1: Admin Server Closet (`admin_server_closet`, 1F)
- **NPC:** Ms. Grace Santos
- **Networking 2 Lesson:** DHCPv4 DORA, Excluded Addresses, `ip helper-address` Relay & SLAAC/DHCPv6
- **Story Beat:** Admin workstations sit on VLAN 50 while the central DHCP daemon lives in BSIT. Broadcast DHCP Discover frames stop at `Core-R1` until relayed as unicast.
- **Sample Dialogue:**
  - **Ms. Grace:** "Accounting terminals sit across a router boundary from BSIT-Server, so DHCP broadcasts never arrive! Add `ip helper-address 192.168.10.2` on our Admin gateway interface, exclude static `.1` to `.20` printers, and enable IPv6 SLAAC."
- **Workbench Lab Task:** Configure `ip dhcp excluded-address`, set `ip helper-address 192.168.10.2` on the Admin LAN gateway, enable IPv6 RA prefixes, and renew `Accounting-PC`.
- **Unlocked Study Note:** `ip helper-address` converts UDP broadcast DHCP Discover messages into unicast requests routed to a central DHCP server.

#### Room 5.2: Conference Room (`admin_conference_room`, 1F)
- **NPC:** Engr. Jo
- **Networking 2 Lesson:** Wireless LANs (Channels 1/6/11, SSID, WPA2/WPA3, Rogue AP Detection)
- **Story Beat:** Engr. Jo sweeps a handheld spectrum scanner past ceiling APs. Two transmitters overlap on Channel 3, and an open SSID named `FREE_OROQUIETA_TEST` transmits from an adjacent riser. **(Ghost Clue #4: Rogue SSID Matching OUI `000c.29`.)**
- **Sample Dialogue:**
  - **Engr. Jo:** "Co-channel interference ruins conference calls! Separate our APs onto channels 1, 6, and 11, bind `OROQUIETA-STAFF` (`VLAN 55`, WPA2-AES), and look at that rogue SSID `FREE_OROQUIETA_TEST` broadcasting vendor OUI `000c.29`! Log **Ghost Clue #4**."
- **Workbench Lab Task:** Configure `Admin-WLC` (`OROQUIETA-STAFF` VLAN 55 WPA2-AES, `OROQUIETA-GUEST` VLAN 56), assign non-overlapping channels (`1`, `6`, `11`), and flag the rogue BSSID.
- **Unlocked Study Note:** 2.4 GHz wireless uses non-overlapping channels `1, 6, 11`; enterprise WLANs map SSIDs onto dedicated VLANs via CAPWAP/WLC.

#### Room 5.3: Mailroom (`admin_mailroom`, 1F)
- **NPC:** Mr. Tomas Dela Pena
- **Networking 2 Lesson:** Static Routing, Default Routes (`0.0.0.0/0`), Floating Static Backup Routes
- **Story Beat:** Mr. Tomas tests the ISP demarcation port. Outbound packets bounce into a black hole because an injected route directs `0.0.0.0/0` to `192.168.99.254`. **(Ghost Clue #5: Poisoned Next-Hop Matching Capstone Test Subnet `192.168.99.0/24`.)**
- **Sample Dialogue:**
  - **Mr. Tomas:** "Someone injected a bogus default route pointing toward `192.168.99.254`, the exact subnet from last year's Capstone test lab! Purge it, install our real ISP default route (`203.177.12.1`), plus a floating static backup (`AD 5`), and log **Ghost Clue #5**."
- **Workbench Lab Task:** Remove `ip route 0.0.0.0 0.0.0.0 192.168.99.254`, install bidirectional `Core-R1` <-> `BTLED-R2` static routes, add ISP default route (`0.0.0.0/0 -> 203.177.12.1`) and backup floating route (`AD 5`), and run `tracert`.
- **Unlocked Study Note:** Routers pick the longest matching prefix first, then break ties by lowest Administrative Distance (`AD 1` static vs `AD > 1` floating backup).

#### Room 5.4: Accounting Office (`admin_accounting_office`, 2F)
- **NPC:** Ms. Grace Santos
- **Networking 2 Lesson:** Single-Area OSPFv2 (Hello/Dead Timers, Router ID, Neighbor Adjacencies)
- **Story Beat:** Ms. Grace demands automated routing convergence across `Core-R1`, `Admin-R3`, and `BTLED-R2` rather than hand-typing new routes whenever labs shift.
- **Sample Dialogue:**
  - **Ms. Grace:** "Enable `router ospf 1` in Area 0 across all three campus routers! Set unique Router IDs, mark host-facing ports `passive-interface` so hello packets stay off user PCs, and confirm `FULL` neighbor states."
- **Workbench Lab Task:** Configure `router ospf 1`, set distinct Router IDs (`1.1.1.1`, `2.2.2.2`, `3.3.3.3`), advertise connected networks into `area 0`, set LAN `passive-interface`, and inspect `show ip ospf neighbor`.
- **Unlocked Study Note:** OSPFv2 forms `FULL` adjacencies when Area ID, subnet mask, Hello/Dead timers, and unique Router IDs match.

#### Room 5.5: Security Office (`admin_security_office`, 2F)
- **NPC:** Kuya Gil
- **Networking 2 Lesson:** Standard & Extended ACLs, NAT & PAT (`ip nat inside source list ... overload`)
- **Story Beat:** Kuya Gil guards the firewall cabinet: hallway student kiosks (`192.168.22.99`) stay blocked from Admin Accounting (`192.168.50.0/24`), and private campus IPs must share one public WAN IP via PAT overload.
- **Sample Dialogue:**
  - **Kuya Gil:** "Internal RFC 1918 addresses cannot route across the open internet, and student kiosks stay out of Accounting! Place an Extended ACL near the kiosk source, tag `ip nat inside` and `ip nat outside`, and enable PAT `overload`."
- **Workbench Lab Task:** Write Extended ACL (`deny ip host 192.168.22.99 192.168.50.0 0.0.0.255`, `permit ip any any`), mark NAT inside/outside interfaces, configure `ip nat inside source list 1 interface Gi0/0 overload`, and verify translations (`show ip nat translations`).
- **Unlocked Study Note:** Extended ACLs apply close to source (filtering IPs and ports); PAT maps thousands of private connections onto one public edge IP using port numbers.

#### Room 5.6: Dr. Reyes' Office (`admin_reyes_office`, 2F, Checkpoint 5)
- **NPC:** Dr. Alfonso Reyes
- **Checkpoint Goal:** Open campus internet gates under security policy.
- **Sample Dialogue:**
  - **Dr. Reyes:** "External web queries succeed, OSPF converges in under two seconds, and student kiosks hit a hard block at the Accounting ACL! Carry your five Ghost Clue logs over to the **Faculty Building** so Prof. Navarro and Kuya Gil can close this investigation."
- **Verification Gate:** DHCP relay active, WLC channels 1/6/11 + WPA2 configured, OSPF neighbors `FULL`, Extended ACL + PAT overload verified, all 5 Ghost Clues compiled.

---

### Act 6: Faculty Building, The Ghost Hunt & Final Defense (Enterprise Troubleshooting & Synthesis)

> **Prof. Isidro Navarro (Faculty Atrium):** "Restoring cables proves patience, intern. Today we test diagnosis under pressure: real fault tickets, an architecture design challenge, tracking down our campus Ghost, and a clean-metal Final Defense."

#### Room 6.1: Case Lab A (`instr_case_lab_a`, 1F)
- **NPC:** Prof. Elena Cruz
- **Networking 2 Lesson:** Structured Troubleshooting Methodologies (Bottom-Up, Top-Down, Divide-and-Conquer)
- **Story Beat:** Prof. Elena drops four outage tickets onto the workbench. Changing random commands makes outages worse; disciplined hypothesis isolation cuts repair time in half.
- **Sample Dialogue:**
  - **Prof. Elena:** "Start at Layer 3 with Divide-and-Conquer! Ping the default gateway first: if that fails, inspect Layers 1 and 2; if the gateway answers, test DNS and ACLs at Layers 4 to 7."
- **Workbench Lab Task:** Diagnose two hidden lab outages using structured `ping`, `tracert`, and `show ip interface brief` triage, documenting root layer before applying fixes.
- **Unlocked Study Note:** Troubleshooting loop: gather symptoms, isolate by OSI layer, form hypothesis, test fix, confirm full reachability.

#### Room 6.2: Case Lab B (`instr_case_lab_b`, 1F)
- **NPC:** Prof. Marissa Lim
- **Networking 2 Lesson:** Switch & VLAN Fault Tickets (4 Live Scenarios)
- **Story Beat:** Prof. Marissa hands over four broken switch setups (`Student-Kiosk` sharing VLAN 1 with `Faculty-PC1`, missing `switchport mode trunk`, native VLAN mismatch, and an `err-disabled` port).
- **Sample Dialogue:**
  - **Prof. Marissa:** "Ticket 1 leaves `Student-Kiosk` inside `Faculty-PC1`'s VLAN; Ticket 2 forgot `switchport mode trunk` on `Faculty-SW1 Gi0/1`. Fix all four tickets until `Faculty-PC1` stays isolated from kiosks and pings `BSIT-Server` on `192.168.22.2`."
- **Workbench Lab Task:** Resolve all 4 Catalyst switch tickets (`vlan 10/20`, `switchport access vlan`, `switchport mode trunk`, `shutdown / no shutdown` port recovery) and verify isolation + trunk reachability.
- **Unlocked Study Note:** Top Layer 2 bugs stem from missing VLAN definitions, access vs trunk mismatches, native VLAN mismatches, and `err-disabled` security trips.

#### Room 6.3: Case Lab C (`instr_case_lab_c`, 1F)
- **NPC:** Prof. Marissa Lim
- **Networking 2 Lesson:** Routing, OSPF, ACL & NAT Fault Tickets
- **Story Beat:** Next arrive four Layer 3/4 tickets: a `/26` vs `/24` mask mismatch, an OSPF `passive-interface` blocking a WAN transit port, an ACL missing `permit ip any any`, and an omitted `ip nat inside`.
- **Sample Dialogue:**
  - **Prof. Marissa:** "Remember the invisible `deny ip any any` sitting at the bottom of every ACL! Inspect `show ip route`, `show ip ospf interface`, and `show access-lists` to rescue all four links."
- **Workbench Lab Task:** Repair the subnet mask typo, remove `passive-interface` from transit link, append explicit ACL `permit`, and attach `ip nat inside`.
- **Unlocked Study Note:** Every ACL ends with an implicit `deny any`; OSPF transit links require active hellos on both ends.

#### Room 6.4: Design Studio (`instr_design_studio`, 2F)
- **NPC:** Prof. Isidro Navarro
- **Networking 2 Lesson:** Campus Network Design (Requirements, VLSM, Cable Media, Redundancy & FHRP Concepts)
- **Story Beat:** Prof. Navarro unrolls expansion blueprints for next semester's Campus Annex. He tasks the intern with sizing VLSM subnets for growth and eliminating single-router points of failure with HSRP.
- **Sample Dialogue:**
  - **Prof. Navarro:** "Assign largest host blocks first in VLSM: 120 students (`/25`), 28 faculty (`/27`), 12 printers (`/28`), and `/30` WAN links. Then configure HSRP (`standby 1 ip`, `priority 110`, `preempt`) so a second router takes `.1` if `Core-R1` drops."
- **Workbench Lab Task:** Allocate four non-overlapping VLSM subnets from `172.16.10.0/24` and configure primary/standby FHRP gateway priority.
- **Unlocked Study Note:** Hierarchical network design (Access, Distribution, Core) pairs VLSM address conservation with FHRP virtual gateway redundancy.

#### Room 6.5: Security Operations (`instr_security_ops`, 2F)
- **NPCs:** Kuya Gil & Prof. Isidro Navarro
- **Capstone Twist:** The Ghost Hunt, Tracing Five Clues Layer by Layer
- **Story Beat:** Kuya Gil pins all five anomaly logs onto the evidence glass:
  1. **BSIT (`Fa0/12`):** Flapping MAC `000c.2999.bad1`.
  2. **BTLED:** Rogue `.99` DHCP offer pointing to `192.168.99.254`.
  3. **Registrar:** Port Security trip on `000c.2999.bad1`.
  4. **Admin Conf:** Open SSID `FREE_OROQUIETA_TEST` sharing OUI `000c.29`.
  5. **Mailroom:** Stray route aimed at `192.168.99.0/24`.
  Tracing `show cdp neighbors` and `traceroute` through the back riser uncovers a locked **Capstone Prototype Bench** inside Security Operations: last semester's automated test-rig (a compact wireless router running DHCP + static route injection over a looped patch cable) powered back up during storm breaker resets! Ping bats the toggle switch down to `OFF`.
- **Sample Dialogue:**
  - **Kuya Gil:** "Five clues across five buildings, and every trace points back to one MAC vendor prefix: `000c.29`! Follow CDP neighbors right behind that storage door."
  - **Prof. Navarro:** "Look there on the test bench! Last semester's Capstone chaos-tester booted up on backup power with its rogue SSID, DHCP daemon, and static route injector still enabled!"
  - **Ping:** "Mrrrow! *(Paws the rogue power switch to OFF.)*"
- **Workbench Lab Task:** Trace `show cdp neighbors` and `traceroute 192.168.99.254` to the hidden prototype node, unplug its patch cable, disable the rogue DHCP/SSID service, and confirm zero phantom alerts campus-wide.
- **Unlocked Study Note:** Forensic network correlation links Layer 2 OUI/MAC logs, CDP topology traces, and Layer 3 routing tables to isolate rogue hardware fast.

#### Room 6.6: Defense Room (`instr_defense_room`, 2F, Checkpoint 6 Finale)
- **NPCs:** Prof. Isidro Navarro & Engr. Marco Dela Cruz
- **Final Defense:** Networking 1 & 2 Comprehensive Exam + Clean Campus Cutover
- **Story Beat:** Prof. Navarro and Engr. Marco sit across the panel table as Enrollment Week opens campus-wide. Prof. Navarro loads a clean-metal campus topology and gives one final timed build test: patch cables, subnet `/24`, `/26`, and `/30` links, bring up VLANs/trunks, configure OSPF/static routes + DNS + ACLs/PAT, and verify full end-to-end reachability. Once every department pings `enroll.oroquieta.edu.ph` at zero percent loss, Engr. Marco hands the intern an official Operations badge.
- **Sample Dialogue:**
  - **Prof. Navarro:** "No preset templates remain on this test rack. Wire your ports, build your subnets, trunk your VLANs, converge OSPF, lock your ACLs, and ping `enroll.oroquieta.edu.ph` from BTLED and Registrar."
  - **Engr. Marco:** "Six buildings restored, five Ghost Clues solved, and zero dropped packets across Oroquieta Campus. Welcome to the Network Operations Team, Engineer!"
- **Verification Gate:** End-to-end multi-building connectivity (`BSIT`, `BFPT`, `BTLED`, `Registrar`, `Admin`, `Faculty`), VLAN 20 trunk operational, ACL/NAT verified, **NetTrace Campus Engineer** completion badge unlocked.

---

## 6. Networking 1 & 2 Curriculum Coverage Matrix

| Course & Module | Core CCNA Topics Covered | Act & Building | Room ID | Hands-On Workbench Task |
| :--- | :--- | :--- | :--- | :--- |
| **Net 1 Mod 1:** Networking Today | Hosts, intermediary devices, media, outage symptoms | Act 1 (BSIT) | `it_help_desk` | Device role audit + Field Kit restock |
| **Net 1 Mod 2:** Basic Switch & End Device Config | IOS modes, console access, hostnames, passwords | Act 1 (BSIT) | `it_console_room`, `it_server_room` | Console rollover + CLI basics |
| **Net 1 Mod 3:** Protocols and Models | OSI 7-layer, TCP/IP suite, PDU encapsulation | Act 1 (BSIT) | `it_model_room` | Animated PDU encapsulation trace |
| **Net 1 Mod 4:** Physical Layer | Bandwidth, throughput, latency, UTP, T568A/B, Fiber | Act 2 (BFPT) | `bfpt_cold_entrance`, `bfpt_packaging_lab`, `bfpt_repair_workshop` | T568A/B pinout + corroded uplink swap |
| **Net 1 Mod 5-7:** Number Systems & Ethernet Switching | Binary/hex, Ethernet II frames, MAC learning, ARP, duplex | Act 2 (BFPT) & Act 3 (BTLED) | `bfpt_processing_floor`, `bfpt_sensor_control`, `btled_math_lab` | Duplex fix, `arp -a`, `show mac address-table`, binary/hex drills |
| **Net 1 Mod 8-13:** Network Layer, IPv4/IPv6 & Subnetting | FLSM/VLSM (`/26`, `/30`), routers, ICMP, IPv6 SLAAC | Act 3 (BTLED) | `btled_teaching_lab`, `btled_router_workshop` | Router 2911 swap, `/26` + `/30` addressing, dual-stack ping |
| **Net 1 Mod 14-17:** Transport, Application & Hardening | TCP 3-way handshake, UDP ports, DNS/HTTP/DHCP/SSH | Act 3 (BTLED) | `btled_transport_room`, `btled_services_lab`, `btled_security_lab` | `BSIT-Server` DNS, TCP/UDP PDU trace, SSHv2 setup |
| **Net 2 Mod 1-4:** VLANs & Inter-VLAN Routing | Access ports, 802.1Q trunks, Native VLAN, Router-on-a-Stick | Act 4 (REG) | `reg_records_room`, `reg_wiring_closet`, `reg_server_room` | VLAN 10/20/30 + `Core-R1` dot1Q subinterfaces |
| **Net 2 Mod 5-6:** STP & EtherChannel | Broadcast storms, Root Bridge, RSTP, LACP aggregation | Act 4 (REG) | `reg_archive_room` | Resolve switch loop with RSTP + LACP bundle |
| **Net 2 Mod 7-9:** DHCPv4, SLAAC/DHCPv6, Port Security | DORA, `ip helper-address`, sticky MAC, violation modes | Act 4 (REG) & Act 5 (ADMIN) | `reg_front_counter`, `admin_server_closet` | Port security lock + DHCP relay helper |
| **Net 2 Mod 10-13:** WLANs, Static & Dynamic Routing (OSPF) | Channels 1/6/11, WPA2, Rogue AP, static/default routes, OSPFv2 | Act 5 (ADMIN) | `admin_conference_room`, `admin_mailroom`, `admin_accounting_office` | WLC SSIDs, fix poisoned route, OSPF Area 0 neighbors |
| **Net 2 Mod 14-16 & Final:** ACLs, NAT/PAT & Design | Standard/Extended ACLs, PAT overload, VLSM/FHRP, Triage | Act 5 (ADMIN) & Act 6 (FACULTY) | `admin_security_office`, `instr_case_lab_a..c`, `instr_design_studio`, `instr_security_ops`, `instr_defense_room` | Block kiosk -> payroll, PAT overload, solve 8 trouble tickets + 5 Ghost Clues |

---

## 7. Educational Gameplay Suggestions for NetTrace

Adding zero-background onboarding, visual diagnostics, and hands-on puzzles turns NetTrace from an interactive quiz into an approachable CCNA learning simulator for complete beginners. These ten features fit the Flutter Flame + Cisco Workbench codebase:

### A. Beginner Onboarding and Concept Clarity
1. **White Room Practice Replay:** Add a `PRACTICE SANDBOX / WHITE ROOM` option inside the Main Menu and Pause Menu so learners can revisit walking, cabling, and IP basics without pressure.
2. **Tap-to-Explain Glossary Words:** Highlight key networking nouns in cyan (`IPv4`, `Subnet Mask`, `VLAN`, `Default Gateway`, `DNS`) inside dialogue boxes. Tapping any highlighted word pops a quick one-sentence plain-English card plus its everyday campus analogy.

### B. Interactive Mini-Labs for Non-CLI Lessons
3. **RJ-45 T568A/T568B Cable Crimper (Act 2, BFPT):** Pop open an interactive 8-wire slot puzzle where students order color-coded copper strands (`W-O, O, W-G, B...`) and test pair continuity on a virtual cable meter. Wrong pin orders produce half-lit tester LEDs instead of silent rejection.
4. **Binary & Subnetting Calculator Drill (Act 3, BTLED):** Embed a quick interactive IPv4 bit-toggle bar (`128 | 64 | 32 | 16 | 8 | 4 | 2 | 1`) in `btled_math_lab` and `btled_teaching_lab` so learners toggle host/network boundary bits to compute `/26`, `/27`, and `/30` ranges live before typing them into `Core-R1`.
5. **Interactive PDU Packet Inspector (White Room, Act 1 & Act 3):** Make the animated **PDU PING** envelope clickable inside `CampaignRackWorkbenchScreen` and `SandboxScreen`. Tapping the moving envelope opens a tabbed OSI layer stack (`L2 Src/Dst MAC`, `L3 Src/Dst IP & TTL`, `L4 TCP/UDP Ports`, `VLAN 802.1Q Tag`) showing values change hop by hop.
6. **2.4 GHz Wi-Fi Channel Scanner (Act 5, Admin):** Render a live signal bar chart showing Channels `1..11` overlapping inside `admin_conference_room`, letting students reassign campus APs onto Channels `1`, `6`, and `11` and triangulate the rogue `000c.29` SSID signal strength.

### C. Diagnostic Feedback and Scaffolded Guidance
7. **Layer-Tagged Failure Explanations (`[L1]` to `[L4]`):** Replace generic red triangles or failed pings with crisp root-cause diagnostics inside the status strip and `ping` output, such as:
   - `[L1] Link RED: Like devices (Switch-to-Switch) require a Cross-Over cable.`
   - `[L2] Frame dropped: BSIT-Server Fa0 VLAN 20 cannot reach BSIT-LabPC VLAN 1 without a router.`
   - `[L3] Unreachable: BTLED-PC1 lacks a matching Default Gateway for off-subnet traffic.`
8. **Three-Tier Ping Hint Ladder:** Upgrade `ASK PING` from one static string into three progressive steps so students learn syntax before receiving answers:
   - *Tier 1 (Concept):* Explains the networking rule in plain words (`"Think of a Straight-Through cable as a driveway connecting your PC to a switch."`).
   - *Tier 2 (Target):* Points out the exact device and port (`"Check Core-R1 Gi0/2 and IOS pool BFPT."`).
   - *Tier 3 (Syntax Template):* Shows exact IOS grammar with placeholders (`"int g0/2 -> ip address <gw-ip> <mask-26> -> no shut"`), requiring the learner to supply real numbers.
9. **In-Terminal `?` Help and Command History:** Extend `ios_cli_engine.dart` so typing `?` lists valid subcommands for the current IOS prompt (`Router(config-if)#`) and up/down chips cycle recent commands, matching Cisco Packet Tracer mobile ergonomics.

### D. Assessment, Retention and Replayability
10. **Evidence Corkboard, Mini-Quizzes & "Storm Aftershocks":** Track **The Five Ghost Clues** inside an OSI-layered corkboard tab, pair building Checkpoints with two short plain-English concept questions, and unlock randomized single-fault tickets inside `SandboxScreen` alongside a **CCNA Skill Report Card** tracking module mastery (`Cabling`, `Subnetting`, `VLANs/STP`, `Routing/OSPF`, `Security/NAT`).

---

## 8. Questions for Review Before Engine Implementation

1. **Progression Pacing:** Should buildings open in sequential order (Act 1 -> Act 6) or let players enter any building on campus while keeping the Field Guide focused on the active chapter?
2. **Engine Features Needed for Acts 4 to 6:** `network_engine.dart` and `ios_cli_engine.dart` already simulate Straight/Cross-Over/Console cables, static/subinterface/VLAN/trunk/DHCP/DNS/ping/traceroute, and STP convergence. Should we extend the CLI engine next to parse **OSPF (`router ospf`)**, **ACLs (`access-list` / `ip access-group`)**, **NAT/PAT (`ip nat`)**, **Port Security (`switchport port-security`)**, and **Wireless WLC** configs?
3. **Checkpoint Scope:** Should each room have one interactive workbench/dialogue beat feeding a building-level Checkpoint (6 big Checkpoints as in `campaign_controller.dart` today), or individual per-room verification badges across all 36 rooms?
