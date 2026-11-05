// Character sprite component for NetTrace v3 sprite sheets (48x72 frames).
// Sheet layout: 8 columns x 4 rows.
//   columns 0-1 = idle, columns 2-7 = walk
//   rows    0-3 = SE, SW, NE, NW
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

const frameW = 48.0;
const frameH = 72.0;
const dirs = ['SE', 'SW', 'NE', 'NW'];

class Character extends SpriteAnimationComponent
    with HasGameReference<FlameGame> {
  Character({
    required this.sheet,
    required super.position,
    double scaleFactor = 1.0,
  }) : super(
         // 48x72 at 1x matches the 64x32 isometric tile ratio and environment props.
         size: Vector2(frameW, frameH) * scaleFactor,
         anchor: const Anchor(0.5, 66 / 72),
       );

  /// Filename of the sprite sheet, e.g. 'marco.png'.
  /// Must live under assets/nettrace_sprites_v3/.
  final String sheet;
  late final Map<String, SpriteAnimation> anims;

  @override
  Future<void> onLoad() async {
    final image = await game.images.load('nettrace_sprites_v3/$sheet');

    SpriteAnimation make(int row, int firstCol, int count, double step) =>
        SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.range(
            start: row * 8 + firstCol,
            end: row * 8 + firstCol + count - 1,
            amount: 32,
            amountPerRow: 8,
            stepTimes: List.filled(count, step),
            textureSize: Vector2(frameW, frameH),
          ),
        );

    anims = {
      for (var r = 0; r < dirs.length; r++) ...{
        'idle_${dirs[r]}': make(r, 0, 2, 0.7),
        'walk_${dirs[r]}': make(r, 2, 6, 0.11),
      },
    };
    animation = anims['idle_SE'];
    paint = Paint()..filterQuality = FilterQuality.none; // keep pixels crisp
  }

  void play(String state, String dir) {
    final key = '${state}_$dir';
    final target = anims[key];
    if (target != null && animation != target) {
      animation = target;
    }
  }
}
