import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../creature.dart';
import 'icons.dart';
import 'looks.dart';
import 'pixels.dart';
import 'scenery.dart';
import 'sprites.dart';
import 'zoo.dart';

/// Turns pixel pictures into images once and keeps them. Images arrive a
/// moment after they are first asked for; listeners hear when they do.
class PixCache extends ChangeNotifier {
  PixCache._();

  static final instance = PixCache._();

  final _images = <Object, ui.Image>{};
  final _pending = <Object>{};

  ui.Image? image(Object key, Pix Function() paint) {
    final ready = _images[key];
    if (ready == null && _pending.add(key)) {
      final pix = paint();
      ui.decodeImageFromPixels(pix.bytes, pix.width, pix.height, ui.PixelFormat.rgba8888, (image) {
        _images[key] = image;
        _pending.remove(key);
        notifyListeners();
      });
    }
    return ready;
  }

  /// Forgets an image that the caller keeps from now on.
  void drop(Object key) => _images.remove(key);

  ui.Image? sprite(Creature c, [int frame = 0]) => image((c.id, frame), () => drawSprite(lookOf(c), frame));

  ui.Image? icon(PixIcon icon) => image(icon, icon.paint);
}

Look lookOf(Creature c) {
  final shape = looks[c.shape.id]!;
  return c.isPure ? shape : Look.fuse(shape, looks[c.coat!.id]!);
}

/// Shows one pixel picture, [scale] screen points to a pixel.
class PixImage extends StatelessWidget {
  const PixImage(this.width, this.height, this.load, {super.key, this.scale = 2, this.opacity = 1, this.tint});

  PixImage.icon(PixIcon icon, {Key? key, double scale = 2})
      : this(_sizes[icon]!.$1, _sizes[icon]!.$2, () => PixCache.instance.icon(icon), key: key, scale: scale);

  PixImage.sprite(Creature c, {Key? key, double scale = 2, double opacity = 1, Color? tint, int frame = 0})
      : this(spriteWidth, spriteHeight, () => PixCache.instance.sprite(c, frame),
            key: key, scale: scale, opacity: opacity, tint: tint);

  PixImage.zone(Zone zone, {Key? key, double scale = 2})
      : this(18, 18, () => PixCache.instance.image(('zone icon', zone), () => paintZoneIcon(zone)), key: key, scale: scale);

  PixImage.decor(Zone zone, Decor decor, {Key? key, double size = 62})
      : this(decorIconSize(decor), decorIconSize(decor),
            () => PixCache.instance.image(('decor icon', zone, decor), () => paintDecor(zone, decor)),
            key: key, scale: size / decorIconSize(decor));

  static final _sizes = {
    for (final i in PixIcon.values)
      i: () {
        final p = i.paint();
        return (p.width, p.height);
      }(),
  };

  final int width;
  final int height;
  final ui.Image? Function() load;
  final double scale;
  final double opacity;

  /// Paints the whole shape in one colour.
  final Color? tint;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PixCache.instance,
        builder: (context, _) => RawImage(
          image: load(),
          width: width * scale,
          height: height * scale,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
          color: tint,
          colorBlendMode: BlendMode.srcIn,
          opacity: opacity == 1 ? null : AlwaysStoppedAnimation(opacity),
        ),
      );
}
