// Minimal Flame example for the NetTrace v2 sprite sheets (48x72 frames).
// Sheet layout: 8 columns x 4 rows.
//   columns 0-1 = idle, columns 2-7 = walk
//   rows    0-3 = SE, SW, NE, NW
// Put the PNGs in assets/images/ and list them under `assets:` in pubspec.yaml.
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

const frameW = 48.0;
const frameH = 72.0;
const dirs = ['SE', 'SW', 'NE', 'NW'];

class Character extends SpriteAnimationComponent with HasGameReference<FlameGame> {
  Character({required this.sheet, required super.position})
      // Anchor at the feet: (24, 66) of the 48x72 frame.
      : super(size: Vector2(frameW, frameH) * 3, anchor: const Anchor(0.5, 66 / 72));

  final String sheet; // e.g. 'marco.png'
  late final Map<String, SpriteAnimation> anims;

  @override
  Future<void> onLoad() async {
    final image = await game.images.load(sheet);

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

  void play(String state, String dir) => animation = anims['${state}_$dir'];
}

class DemoGame extends FlameGame {
  @override
  Future<void> onLoad() async {
    final marco = Character(sheet: 'marco.png', position: Vector2(200, 300));
    await add(marco);
    marco.play('walk', 'SE');
  }
}

void main() => runApp(GameWidget(game: DemoGame()));
