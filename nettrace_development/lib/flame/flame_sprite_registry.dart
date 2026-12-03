import 'dart:ui';
import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';

/// 8-way facing states matching `nettrace_sprites_v4_8way` rows
/// (`0=SE, 1=SW, 2=NE, 3=NW, 4=S, 5=N, 6=E, 7=W`).
enum IsoCharAnimState {
  idleSE,
  walkSE,
  idleSW,
  walkSW,
  idleNE,
  walkNE,
  idleNW,
  walkNW,
  idleS,
  walkS,
  idleN,
  walkN,
  idleE,
  walkE,
  idleW,
  walkW,
}

class CastMemberInfo {
  const CastMemberInfo({
    required this.id,
    required this.displayName,
    required this.role,
  });

  final String id;
  final String displayName;
  final String role;

  String get sheetPath => 'characters/$id.png';
  String get portraitAsset => 'assets/images/portraits/$id.png';
}

/// Loads `nettrace_sprites_v3` `384x288` (`8x4` of `48x72`) character sheets
/// and animated prop/hardware strips for Flutter Flame.
class FlameSpriteRegistry {
  FlameSpriteRegistry(this.images);

  final Images images;

  /// Anchor at character feet `[24, 66]` inside a `48x72` frame.
  static final Anchor characterFeetAnchor = Anchor(0.5, 66.0 / 72.0);

  static const Map<String, CastMemberInfo> cast = {
    'player': CastMemberInfo(
      id: 'player',
      displayName: 'BSIT Intern',
      role: 'BSIT Student Intern · Oroquieta Campus',
    ),
    'marco': CastMemberInfo(
      id: 'marco',
      displayName: 'Engr. Marco Dela Cruz',
      role: 'IT Department Head & Mentor · BSIT Building',
    ),
    'bea': CastMemberInfo(
      id: 'bea',
      displayName: 'Ate Bea',
      role: 'IT Help-Desk Assistant · BSIT Building',
    ),
    'dodong': CastMemberInfo(
      id: 'dodong',
      displayName: 'Kuya Dodong',
      role: 'IT Lab Technician · BSIT Building',
    ),
    'elena': CastMemberInfo(
      id: 'elena',
      displayName: 'Prof. Elena Cruz',
      role: 'Networking 1 Lecturer · BSIT & Faculty',
    ),
    'tonyo': CastMemberInfo(
      id: 'tonyo',
      displayName: 'Mang Tonyo',
      role: 'Maintenance & Cabling Tech · BFPT Building',
    ),
    'gil': CastMemberInfo(
      id: 'gil',
      displayName: 'Kuya Gil',
      role: 'Campus Security · Main Gate & Faculty',
    ),
    'ping': CastMemberInfo(
      id: 'ping',
      displayName: 'Ping (Campus Cat)',
      role: 'NetTrace Hint Companion',
    ),
    'liza': CastMemberInfo(
      id: 'liza',
      displayName: 'Prof. Liza Magsaysay',
      role: 'Food-Processing Lab Head · BFPT Building',
    ),
    'rowena': CastMemberInfo(
      id: 'rowena',
      displayName: 'Ma\'am Rowena Pascual',
      role: 'Addressing & Subnetting Instructor · BTLED',
    ),
    'benjie': CastMemberInfo(
      id: 'benjie',
      displayName: 'Sir Benjie Alcantara',
      role: 'Router Technician · BTLED Building',
    ),
    'jay': CastMemberInfo(
      id: 'jay',
      displayName: 'Jay',
      role: 'BTLED Student · Math Lab',
    ),
    'cora': CastMemberInfo(
      id: 'cora',
      displayName: 'Ate Cora Villanueva',
      role: 'Campus Registrar · Registrar Building',
    ),
    'vic': CastMemberInfo(
      id: 'vic',
      displayName: 'Mr. Vic Ramos',
      role: 'Registrar IT Officer · Wiring Closet',
    ),
    'alfonso': CastMemberInfo(
      id: 'alfonso',
      displayName: 'Dr. Alfonso Reyes',
      role: 'VP for Administration · Admin Building',
    ),
    'grace': CastMemberInfo(
      id: 'grace',
      displayName: 'Ms. Grace Santos',
      role: 'Accounting Head · Admin Building',
    ),
    'jo': CastMemberInfo(
      id: 'jo',
      displayName: 'Engr. Jo',
      role: 'Wireless Contractor · Admin Building',
    ),
    'marissa': CastMemberInfo(
      id: 'marissa',
      displayName: 'Prof. Marissa Lim',
      role: 'Networking 2 Lecturer · Faculty Building',
    ),
    'isidro': CastMemberInfo(
      id: 'isidro',
      displayName: 'Prof. Isidro Navarro',
      role: 'Senior Network Instructor · Defense Room',
    ),
    'jessa': CastMemberInfo(
      id: 'jessa',
      displayName: 'Jessa',
      role: 'Student Technician · BFPT Sensor Control',
    ),
    'aileen': CastMemberInfo(
      id: 'aileen',
      displayName: 'Ma\'am Aileen Dizon',
      role: 'Transport Room Coordinator · BTLED',
    ),
    'cesar': CastMemberInfo(
      id: 'cesar',
      displayName: 'Sir Cesar',
      role: 'Web Administrator · BTLED Services Lab',
    ),
    'lito': CastMemberInfo(
      id: 'lito',
      displayName: 'Lito',
      role: 'Student Assistant · Registrar Records',
    ),
    'tomas': CastMemberInfo(
      id: 'tomas',
      displayName: 'Mr. Tomas Dela Pena',
      role: 'ISP Technician · Admin Mailroom',
    ),
    'joshua': CastMemberInfo(
      id: 'joshua',
      displayName: 'Joshua Pineda',
      role: 'BSIT 1st-Year Student',
    ),
    'clarisse': CastMemberInfo(
      id: 'clarisse',
      displayName: 'Clarisse Abad',
      role: 'BTLED 2nd-Year Student',
    ),
    'kenji': CastMemberInfo(
      id: 'kenji',
      displayName: 'Kenji Tanaka',
      role: 'BSIT 3rd-Year Student',
    ),
    'bianca': CastMemberInfo(
      id: 'bianca',
      displayName: 'Bianca Roxas',
      role: 'BSIT 2nd-Year Student',
    ),
    'lance': CastMemberInfo(
      id: 'lance',
      displayName: 'Lance Gonzales',
      role: 'BSIT 3rd-Year Student',
    ),
    'hazel': CastMemberInfo(
      id: 'hazel',
      displayName: 'Hazel Manalo',
      role: 'BTLED 1st-Year Student',
    ),
    'ivan': CastMemberInfo(
      id: 'ivan',
      displayName: 'Ivan Cabrera',
      role: 'BFPT 2nd-Year Student',
    ),
    'jasmine': CastMemberInfo(
      id: 'jasmine',
      displayName: 'Jasmine Ferrer',
      role: 'Registrar Student Assistant',
    ),
    'gio': CastMemberInfo(
      id: 'gio',
      displayName: 'Gio Alvarado',
      role: 'BSIT 2nd-Year Student',
    ),
    'pamela': CastMemberInfo(
      id: 'pamela',
      displayName: 'Pamela Dayao',
      role: 'Instructor Building Tutor',
    ),
    'troy': CastMemberInfo(
      id: 'troy',
      displayName: 'Troy Sebastian',
      role: 'Varsity Volleyball Player',
    ),
    'abby': CastMemberInfo(
      id: 'abby',
      displayName: 'Abby Lorenzo',
      role: 'Admin Building Scholar',
    ),
    'nathan': CastMemberInfo(
      id: 'nathan',
      displayName: 'Nathan Go',
      role: 'BSIT 4th-Year Student',
    ),
    'cecille': CastMemberInfo(
      id: 'cecille',
      displayName: 'Cecille Yap',
      role: 'BSIT 1st-Year Student',
    ),
    'mark': CastMemberInfo(
      id: 'mark',
      displayName: 'Mark Anthony Quizon',
      role: 'BFPT 3rd-Year Student',
    ),
    'yna': CastMemberInfo(
      id: 'yna',
      displayName: 'Yna Salazar',
      role: 'BTLED 3rd-Year Student',
    ),
    'ryan': CastMemberInfo(
      id: 'ryan',
      displayName: 'Ryan Pascua',
      role: 'BSIT 3rd-Year Student',
    ),
    'lyka': CastMemberInfo(
      id: 'lyka',
      displayName: 'Lyka Mercado',
      role: 'Registrar Records Volunteer',
    ),
    'jerome': CastMemberInfo(
      id: 'jerome',
      displayName: 'Jerome Aguilar',
      role: 'Varsity Basketball Player',
    ),
    'samantha': CastMemberInfo(
      id: 'samantha',
      displayName: 'Samantha Villar',
      role: 'BFPT 1st-Year Student',
    ),
    'kurt': CastMemberInfo(
      id: 'kurt',
      displayName: 'Kurt Magno',
      role: 'BSIT Gamer',
    ),
    'denise': CastMemberInfo(
      id: 'denise',
      displayName: 'Denise Ong',
      role: 'BTLED 2nd-Year Student',
    ),
    'harold': CastMemberInfo(
      id: 'harold',
      displayName: 'Harold Bernardo',
      role: 'BTLED 4th-Year Student',
    ),
    'janelle': CastMemberInfo(
      id: 'janelle',
      displayName: 'Janelle Pangilinan',
      role: 'Admin Building Intern',
    ),
    'rico': CastMemberInfo(
      id: 'rico',
      displayName: 'Rico Maglaya',
      role: 'BFPT 4th-Year Student',
    ),
    'tin': CastMemberInfo(
      id: 'tin',
      displayName: 'Cristine \'Tin\' Abella',
      role: 'BTLED Arts Student',
    ),
    'ace': CastMemberInfo(
      id: 'ace',
      displayName: 'Ace Gatchalian',
      role: 'BSIT 1st-Year Student',
    ),
    'bryan': CastMemberInfo(
      id: 'bryan',
      displayName: 'Bryan Pelayo',
      role: 'BFPT 2nd-Year Student',
    ),
    'mae': CastMemberInfo(
      id: 'mae',
      displayName: 'Mae Villafuerte',
      role: 'Registrar Building Scholar',
    ),
    'luis': CastMemberInfo(
      id: 'luis',
      displayName: 'Luis Fajardo',
      role: 'Student-Council Officer',
    ),
    'sofia': CastMemberInfo(
      id: 'sofia',
      displayName: 'Sofia Padilla',
      role: 'BFPT 3rd-Year Student',
    ),
    'ethan': CastMemberInfo(
      id: 'ethan',
      displayName: 'Ethan Dacanay',
      role: 'BSIT Lab Assistant',
    ),
  };

  static Paint pixelPaint() => Paint()..filterQuality = FilterQuality.none;

  static CastMemberInfo infoFor(String rawId) {
    return cast[rawId] ??
        CastMemberInfo(
          id: 'marco',
          displayName: rawId.toUpperCase(),
          role: 'Oroquieta Campus Staff',
        );
  }

  /// Loads and slices a `nettrace_sprites_v4` `384x576` sheet (`48x72` cells, 8 cols x 8 rows).
  Future<Map<IsoCharAnimState, SpriteAnimation>> loadCharacterAnimations(
    String spriteId,
  ) async {
    final safeId = cast.containsKey(spriteId) ? spriteId : 'marco';
    final img = await images.load('characters/$safeId.png');
    final sheet = SpriteSheet(
      image: img,
      srcSize: Vector2(48, 72),
    );

    SpriteAnimation idleRow(int row) =>
        sheet.createAnimation(row: row, stepTime: 0.70, from: 0, to: 2);

    SpriteAnimation walkRow(int row) =>
        sheet.createAnimation(row: row, stepTime: 0.11, from: 2, to: 8);

    return {
      IsoCharAnimState.idleSE: idleRow(0),
      IsoCharAnimState.walkSE: walkRow(0),
      IsoCharAnimState.idleSW: idleRow(1),
      IsoCharAnimState.walkSW: walkRow(1),
      IsoCharAnimState.idleNE: idleRow(2),
      IsoCharAnimState.walkNE: walkRow(2),
      IsoCharAnimState.idleNW: idleRow(3),
      IsoCharAnimState.walkNW: walkRow(3),
      IsoCharAnimState.idleS: idleRow(4),
      IsoCharAnimState.walkS: walkRow(4),
      IsoCharAnimState.idleN: idleRow(5),
      IsoCharAnimState.walkN: walkRow(5),
      IsoCharAnimState.idleE: idleRow(6),
      IsoCharAnimState.walkE: walkRow(6),
      IsoCharAnimState.idleW: idleRow(7),
      IsoCharAnimState.walkW: walkRow(7),
    };
  }

  Future<SpriteAnimation> loadQuestMarkerAnimation() async {
    final img = await images.load('ui/quest_marker_strip.png');
    return SpriteAnimation.fromFrameData(
      img,
      SpriteAnimationData.sequenced(
        amount: 4,
        stepTime: 0.18,
        textureSize: Vector2(24, 24),
      ),
    );
  }

  static IsoCharAnimState idleStateForDir(String? dir) {
    switch (dir?.toUpperCase()) {
      case 'SE':
        return IsoCharAnimState.idleSE;
      case 'SW':
        return IsoCharAnimState.idleSW;
      case 'NE':
        return IsoCharAnimState.idleNE;
      case 'NW':
        return IsoCharAnimState.idleNW;
      case 'N':
        return IsoCharAnimState.idleN;
      case 'E':
        return IsoCharAnimState.idleE;
      case 'W':
        return IsoCharAnimState.idleW;
      case 'S':
      default:
        return IsoCharAnimState.idleS;
    }
  }
}
