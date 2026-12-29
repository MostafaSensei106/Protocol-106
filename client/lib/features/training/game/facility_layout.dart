import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

enum FacilitySurface {
  concrete,
  floor,
  steel,
  deck,
  glass,
  rack,
  asphalt,
  cladding,
  shutter,
  rust,
  timber,
  brick,
  rubber,
}

class FacilityBlock {
  FacilityBlock(
    this.name,
    this.center,
    this.size,
    this.surface, {
    this.rotation,
  });
  final String name;
  final Vector3 center, size;
  final FacilitySurface surface;
  final Quaternion? rotation;
}

/// Meter-scale solids shared by player collision, hit queries and rendering.
class FacilityLayout {
  static const halfWidth = 15.0;
  static const depth = 42.0;
  static const galleryHeight = 3.0;
  static const roofFront = 8.2;
  static const roofBack = 12.5;
  static const roofRun = 13.0;
  static const ribs = [-15.0, -5.0, 5.0, 15.0];
  static const bays = [-10.0, 0.0, 10.0];
  static List<Vector3> get weaponMounts => [
    for (final x in [-10.15, -9.0, -7.85, 7.85, 9.0, 10.15])
      Vector3(x, 1.65, -.61),
  ];
  static Vector3 get spawn => Vector3(0, 0, -18);
  static Vector3 get min => Vector3(-22, -1, -25);
  static Vector3 get max => Vector3(22, 18, 43.5);

  FacilityLayout() {
    void add(
      String name,
      Vector3 center,
      Vector3 size, [
      FacilitySurface surface = FacilitySurface.concrete,
    ]) {
      if (surface == FacilitySurface.glass) {
        final axis = size.x > size.z ? 0 : 2;
        final count = (size[axis] / 2.2).ceil();
        for (var i = 0; i < count; i++) {
          final piece = size.clone()..[axis] = size[axis] / count - .025;
          final at = center.clone()
            ..[axis] += -size[axis] / 2 + (i + .5) * size[axis] / count;
          blocks.add(FacilityBlock('$name pane $i', at, piece, surface));
        }
        return;
      }
      if (name.contains('guard') && size.y > 1) {
        final alongX = size.x > size.z;
        final length = alongX ? size.x : size.z;
        for (final offset in [0.0, .5]) {
          blocks.add(
            FacilityBlock(
              name,
              center + Vector3(0, offset, 0),
              Vector3(size.x, .055, size.z),
              surface,
            ),
          );
        }
        final count = (length / 1.6).ceil();
        for (var i = 0; i <= count; i++) {
          final offset = -length / 2 + i * length / count;
          blocks.add(
            FacilityBlock(
              '$name post',
              center + Vector3(alongX ? offset : 0, 0, alongX ? 0 : offset),
              Vector3(.055, 1.1, .055),
              surface,
            ),
          );
        }
        return;
      }
      blocks.add(FacilityBlock(name, center, size, surface));
    }

    add(
      'courtyard foundation',
      Vector3(0, -.35, 8.5),
      Vector3(47, .7, 73),
      FacilitySurface.floor,
    );
    final roofAngle = math.atan2(roofBack - roofFront, roofRun);
    final roofRotation = Quaternion.axisAngle(Vector3(1, 0, 0), -roofAngle);
    final roofLength = math.sqrt(
      roofRun * roofRun + math.pow(roofBack - roofFront, 2),
    );
    for (final bay in bays) {
      for (var row = 0; row < 6; row++) {
        final t = (row + .5) / 6;
        for (var column = 0; column < 5; column++) {
          blocks.add(
            FacilityBlock(
              'roof glass $bay $row $column',
              Vector3(
                bay - 4.675 + (column + .5) * 1.87,
                roofFront + t * (roofBack - roofFront),
                t * roofRun,
              ),
              Vector3(1.8, .055, roofLength / 6 - .07),
              FacilitySurface.glass,
              rotation: roofRotation,
            ),
          );
        }
      }
    }
    add('rear acoustic wall', Vector3(0, 4, 42), Vector3(30.5, 8, .5));
    add(
      'rear roof cladding',
      Vector3(0, 10.2, 42),
      Vector3(30.5, 4.4, .25),
      FacilitySurface.cladding,
    );
    add(
      'roof service deck',
      Vector3(0, 12.4, 27.5),
      Vector3(30, .2, 29),
      FacilitySurface.cladding,
    );
    add(
      'arrival asphalt apron',
      Vector3(0, .008, -24),
      Vector3(44, .016, 4),
      FacilitySurface.asphalt,
    );
    add(
      'closed rear service shutter',
      Vector3(0, 2.4, 41.66),
      Vector3(7, 4.8, .12),
      FacilitySurface.shutter,
    );
    for (final side in [-1.0, 1.0]) {
      add(
        'rear brick acoustic lining',
        Vector3(side * 9.5, 1.4, 41.68),
        Vector3(11, 2.8, .1),
        FacilitySurface.brick,
      );
      add(
        'timber supply crate',
        Vector3(side * 12.8, .6, 31),
        Vector3(1.7, 1.2, 1.4),
        FacilitySurface.timber,
      );
      add(
        'stacked timber supply crate',
        Vector3(side * 12.8, 1.55, 31),
        Vector3(1.2, .7, 1.1),
        FacilitySurface.timber,
      );
    }
    add(
      'weathered service cabinet',
      Vector3(18.8, 1.2, 16),
      Vector3(1.6, 2.4, .8),
      FacilitySurface.rust,
    );
    add(
      'weathered pumping enclosure',
      Vector3(19, .7, 25),
      Vector3(2, 1.4, 2),
      FacilitySurface.rust,
    );
    add(
      'arrival supply crate',
      Vector3(14.2, .55, -7.3),
      Vector3(1.7, 1.1, 1.5),
      FacilitySurface.timber,
    );
    add(
      'arrival equipment case',
      Vector3(14.2, 1.35, -7.3),
      Vector3(1.35, .5, 1.15),
      FacilitySurface.shutter,
    );

    // A fourteen-meter ground-level opening keeps the main lanes readable.
    for (final side in [-1.0, 1.0]) {
      add('entry inner pier', Vector3(side * 8.8, 1.5, 0), Vector3(3.6, 3, .5));
      add(
        'entry outer pier',
        Vector3(side * 13.6, 1.5, 0),
        Vector3(2.8, 3, .5),
      );
      add(
        'entry door lintel',
        Vector3(side * 11.4, 2.85, 0),
        Vector3(1.6, .3, .5),
      );
      add(
        'bay structural column',
        Vector3(side * 5, 5.35, 0),
        Vector3(.75, 3.3, .6),
      );
      add(
        'facade end column',
        Vector3(side * 14.8, 5.35, 0),
        Vector3(.5, 3.3, .6),
      );
      add(
        'balcony door lintel',
        Vector3(side * 11.4, 5.75, 0),
        Vector3(1.6, .7, .4),
      );
      for (final pane in [(8.05, 5.1), (13.35, 2.3)]) {
        add(
          'upper glazed facade',
          Vector3(side * pane.$1, 4.9, -.04),
          Vector3(pane.$2, 2.4, .09),
          FacilitySurface.glass,
        );
      }

      // Side doors align with both the courtyard and the upper walkways.
      for (final span in [(2.5, 5.0), (24.5, 35.0)]) {
        add(
          'side concrete plinth',
          Vector3(side * 15, 1.65, span.$1),
          Vector3(.5, 3.3, span.$2),
        );
        add(
          'side glazing',
          Vector3(side * 15.02, 4.9, span.$1),
          Vector3(.08, 2.4, span.$2),
          FacilitySurface.glass,
        );
      }
      add(
        'side door upper lintel',
        Vector3(side * 15, 6.05, 6),
        Vector3(.5, .5, 2),
      );
      add('side crown beam', Vector3(side * 15, 7.2, 21), Vector3(.5, 1.8, 42));
      if (side > 0) {
        add(
          'interior gallery',
          Vector3(12.8, 2.88, 22),
          Vector3(3.9, .24, 40),
          FacilitySurface.deck,
        );
      } else {
        add(
          'gallery before stairwell',
          Vector3(-12.8, 2.88, 9.375),
          Vector3(3.9, .24, 14.75),
          FacilitySurface.deck,
        );
        add(
          'gallery after stairwell',
          Vector3(-12.8, 2.88, 33.125),
          Vector3(3.9, .24, 17.75),
          FacilitySurface.deck,
        );
        add(
          'stairwell end guard',
          Vector3(-12.8, 3.55, 16.75),
          Vector3(3.9, 1.1, .07),
          FacilitySurface.steel,
        );
      }
      add(
        'interior gallery guard',
        Vector3(side * 10.88, 3.55, 23),
        Vector3(.08, 1.1, 34),
        FacilitySurface.steel,
      );
    }
    add('entry overhead beam', Vector3(0, 3.35, 0), Vector3(30.5, .7, .6));
    add('facade concrete frieze', Vector3(0, 7.2, 0), Vector3(30.5, 1.8, .6));
    add(
      'central glazed facade',
      Vector3(0, 4.9, -.04),
      Vector3(9.2, 2.4, .09),
      FacilitySurface.glass,
    );
    add(
      'interior front gallery',
      Vector3(0, 2.88, 1.1),
      Vector3(29, .24, 2.2),
      FacilitySurface.deck,
    );
    add(
      'external front balcony',
      Vector3(.8, 2.88, -1.35),
      Vector3(35.6, .24, 2.5),
      FacilitySurface.deck,
    );
    add(
      'external front guard',
      Vector3(-.7, 3.55, -2.55),
      Vector3(32.6, 1.1, .08),
      FacilitySurface.steel,
    );
    add(
      'gallery west end guard',
      Vector3(-16.95, 3.55, -1.35),
      Vector3(.08, 1.1, 2.4),
      FacilitySurface.steel,
    );

    // The side stair rises by 20 cm per tread, within the motor's step budget.
    for (var i = 0; i < 15; i++) {
      final h = (i + 1) * .2;
      add(
        'external stair tread',
        Vector3(17.5, h / 2, -9.85 + i * .5),
        Vector3(2.2, h, .5),
        FacilitySurface.deck,
      );
      add(
        'internal stair tread',
        Vector3(-12.8, h / 2, 17 + i * .5),
        Vector3(2.4, h, .5),
        FacilitySurface.deck,
      );
      if (i % 3 == 0 || i == 14) {
        for (final x in [16.4, 18.6]) {
          add(
            'external stair railing post',
            Vector3(x, h + .55, -9.85 + i * .5),
            Vector3(.055, 1.1, .055),
            FacilitySurface.steel,
          );
        }
      }
    }

    // The transverse galleries retain the established upper target locations.
    for (final z in [26.0, 35.0]) {
      for (final side in [-1.0, 1.0]) {
        add(
          'rear target gallery',
          Vector3(side * 7.3, 2.88, z),
          Vector3(7.0, .24, 2.5),
          FacilitySurface.deck,
        );
        add(
          'target gallery guard',
          Vector3(side * 7.3, 3.55, z - 1.2),
          Vector3(7.0, 1.1, .07),
          FacilitySurface.steel,
        );
      }
    }
    add(
      'rear central catwalk',
      Vector3(0, 2.88, 35),
      Vector3(7.6, .24, 2.5),
      FacilitySurface.deck,
    );

    for (final x in [-6.0, 0.0, 6.0]) {
      add('entry training barricade', Vector3(x, .45, 4), Vector3(2.2, .9, .7));
    }
    for (final part in [
      (Vector3(-4, .7, 11), Vector3(2, 1.4, 1)),
      (Vector3(4, .5, 20), Vector3(2.4, 1, 1.2)),
    ]) {
      add('interior training cover', part.$1, part.$2);
    }
    for (final x in [-9.0, 9.0]) {
      add(
        'wall mounted equipment panel',
        Vector3(x, 1.6, -.37),
        Vector3(3.1, 2.15, .12),
        FacilitySurface.shutter,
      );
      add(
        'wall equipment standing mat',
        Vector3(x, .012, -1.5),
        Vector3(4, .024, 1.6),
        FacilitySurface.rubber,
      );
    }

    // Playable ground ends before the cliff. Boundaries have visible solids.
    add('coast parapet', Vector3(-23, .55, 8.5), Vector3(.6, 1.1, 73));
    add('east perimeter wall', Vector3(23, 1.05, 8.5), Vector3(.6, 2.1, 73));
    add('arrival perimeter wall', Vector3(0, .55, -27.7), Vector3(46, 1.1, .6));
    add('service rear perimeter', Vector3(0, 1.05, 44.7), Vector3(46, 2.1, .6));
  }

  final blocks = <FacilityBlock>[];
}
