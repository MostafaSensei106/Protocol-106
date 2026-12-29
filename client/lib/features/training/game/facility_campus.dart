part of 'facility_layout.dart';

class CampusArea {
  const CampusArea(
    this.code,
    this.name,
    this.hint,
    this.x,
    this.z,
    this.width,
    this.depth,
    this.color,
  );
  final String code, name, hint;
  final double x, z, width, depth;
  final int color;
  bool contains(Vector3 p) =>
      (p.x - x).abs() <= width / 2 && (p.z - z).abs() <= depth / 2;
}

class CampusRoad {
  const CampusRoad(this.x, this.z, this.width, this.depth);
  final double x, z, width, depth;
}

class CampusTarget {
  CampusTarget(
    this.position, {
    this.moving = false,
    this.circular = false,
    this.popup = false,
    this.yaw = 0,
  });
  final Vector3 position;
  final bool moving, circular, popup;
  final double yaw;
}

abstract final class CampusPlan {
  static Vector3 get min => Vector3(-22, -1, -73);
  static Vector3 get max => Vector3(110, 24, 118);
  static const depot = CampusArea(
    'HQ',
    'ARMORY',
    'Equipment / buy zone / start',
    0,
    -16,
    24,
    16,
    0xff72d9d1,
  );
  static const areas = [
    CampusArea(
      'A1',
      'WAREHOUSE',
      'Rifle lanes / moving targets / upper galleries',
      0,
      15,
      42,
      62,
      0xff72d9d1,
    ),
    CampusArea(
      'B2',
      'CONTAINER YARD',
      'Cover / peeking / close-range tracking',
      0,
      -51.5,
      44,
      39,
      0xffef6c65,
    ),
    CampusArea(
      'C3',
      'CQB HOUSE',
      'Room clearing / stair transitions / breakable windows',
      73,
      10,
      62,
      56,
      0xffefbc71,
    ),
    CampusArea(
      'D4',
      'PRECISION RANGE',
      '20 / 35 / 50 m lanes / moving plates',
      76,
      86,
      64,
      60,
      0xff77b7e8,
    ),
    CampusArea(
      'E5',
      'TRAVERSAL',
      'Vault / slide tunnel / stairs / gap jumps',
      0,
      89,
      44,
      54,
      0xffb0ca77,
    ),
    CampusArea(
      'F6',
      'EFFECTS HANGAR',
      'Flash / smoke / sightlines and cover',
      75,
      -51.5,
      64,
      39,
      0xffbc9cdb,
    ),
  ];
  static const roads = [
    CampusRoad(31, 21.5, 10, 193),
    CampusRoad(43.5, -25, 133, 8),
    CampusRoad(43.5, 52, 133, 8),
    CampusRoad(45, 12, 8, 64),
    CampusRoad(45, -52, 18, 6),
    CampusRoad(0, 58.5, 6, 13),
  ];
  static const paving = [
    CampusRoad(0, 8.5, 45, 72),
    CampusRoad(0, -51.5, 45, 39),
    CampusRoad(0, 88.5, 45, 51),
    CampusRoad(74.5, 9, 63, 54),
    CampusRoad(74.5, -51.5, 63, 39),
    CampusRoad(76, 85.5, 63, 57),
  ];
  static CampusArea? areaAt(Vector3 p) {
    if (depot.contains(p)) return depot;
    for (final area in areas) {
      if (area.contains(p)) return area;
    }
    return null;
  }

  static bool insideSite(double x, double z, {double margin = 0}) =>
      x >= -23.5 - margin &&
      x <= 111.5 + margin &&
      z >= -75 - margin &&
      z <= 120 + margin;
  static double enclosure(Vector3 p) {
    double smooth(double value) {
      final t = value.clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    var coverage = 0.0;
    for (final room in [
      (0.0, 21.0, 14.7, 20.0, 12.5),
      (73.0, 10.0, 14.7, 19.7, 7.0),
      (77.0, -52.0, 18.7, 13.0, 8.0),
    ]) {
      if (p.y < -.2 || p.y >= room.$5) continue;
      final weight =
          smooth((room.$3 - (p.x - room.$1).abs()) / 3) *
          smooth((room.$4 - (p.z - room.$2).abs()) / 3);
      coverage = math.max(coverage, weight);
    }
    return coverage;
  }

  static List<CampusTarget> get targets => [
    CampusTarget(Vector3(-13, 1.22, -39), moving: true, yaw: math.pi),
    CampusTarget(Vector3(2, 1.22, -41), yaw: math.pi),
    CampusTarget(Vector3(14, 3.72, -47), circular: true, yaw: math.pi),
    CampusTarget(Vector3(-6, 1.22, -63), circular: true),
    CampusTarget(Vector3(63, 1.22, 4), yaw: math.pi / 2),
    CampusTarget(Vector3(78, 1.22, 4), yaw: math.pi / 2),
    CampusTarget(Vector3(65, 1.22, 24), yaw: math.pi / 2),
    CampusTarget(Vector3(82, 4.42, 25), popup: true),
    for (final x in [56.0, 66.0, 76.0, 86.0, 96.0])
      CampusTarget(
        Vector3(
          x,
          1.4,
          x == 56
              ? 80
              : x == 66
              ? 95
              : 110,
        ),
        circular: true,
        moving: x == 96,
      ),
    CampusTarget(Vector3(-7, 3.62, 94), circular: true),
    CampusTarget(Vector3(9, 1.22, 105), moving: true),
    for (final x in [65.0, 76.0, 87.0])
      CampusTarget(Vector3(x, 1.22, -42), circular: true),
  ];
}

void _addCampus(List<FacilityBlock> blocks) {
  void box(
    String name,
    double x,
    double y,
    double z,
    double w,
    double h,
    double d, [
    FacilitySurface surface = FacilitySurface.concrete,
  ]) => blocks.add(
    FacilityBlock(name, Vector3(x, y, z), Vector3(w, h, d), surface),
  );
  void stair(
    String name,
    double x,
    double z,
    double width,
    int steps, {
    double rise = .2,
    double run = .48,
    bool descending = false,
  }) {
    for (var i = 0; i < steps; i++) {
      final height = (descending ? steps - i : i + 1) * rise;
      box(
        '$name $i',
        x,
        height / 2,
        z + i * run,
        width,
        height,
        run,
        FacilitySurface.deck,
      );
    }
  }

  void pane(
    String name,
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
  ) => box(name, x, y, z, w, h, d, FacilitySurface.glass);
  void rail(
    String name,
    double x,
    double y,
    double z,
    double length, {
    bool alongX = true,
  }) {
    for (final dy in [0.0, .5]) {
      box(
        name,
        x,
        y + dy,
        z,
        alongX ? length : .06,
        .06,
        alongX ? .06 : length,
        FacilitySurface.steel,
      );
    }
    final count = (length / 1.5).ceil();
    for (var i = 0; i <= count; i++) {
      box(
        '$name post',
        x + (alongX ? -length / 2 + i * length / count : 0),
        y,
        z + (alongX ? 0 : -length / 2 + i * length / count),
        .06,
        1.1,
        .06,
        FacilitySurface.steel,
      );
    }
  }

  // One supported ground surface; roads and district pads sit above it.
  box(
    'campus gravel foundation',
    44,
    -.62,
    22.5,
    135,
    1.2,
    195,
    FacilitySurface.gravel,
  );
  for (final pad in CampusPlan.paving.skip(1)) {
    box(
      'district paving foundation',
      pad.x,
      -.35,
      pad.z,
      pad.width,
      .7,
      pad.depth,
      FacilitySurface.floor,
    );
  }
  for (var i = 0; i < CampusPlan.roads.length; i++) {
    final road = CampusPlan.roads[i];
    box(
      'campus asphalt road $i',
      road.x,
      .018,
      road.z,
      road.width,
      .036,
      road.depth,
      FacilitySurface.asphalt,
    );
  }
  // Container yard: wide corridors, offset sightlines and an accessible high perch.
  for (final setup in [
    (-13.0, -54.0, 2.5),
    (-1.0, -54.0, 2.5),
    (14.0, -47.0, 2.5),
    (-12.0, -65.0, 2.5),
    (8.0, -64.0, 2.5),
  ]) {
    box(
      'yard training container',
      setup.$1,
      setup.$3 / 2,
      setup.$2,
      7,
      setup.$3,
      3,
      FacilitySurface.cladding,
    );
  }
  stair('yard observation stair', 13, -60, 2, 12, rise: 2.5 / 12, run: .7);
  box(
    'yard elevated landing',
    13,
    2.39,
    -50,
    3,
    .22,
    4.5,
    FacilitySurface.deck,
  );
  rail('yard safety rail', 16.5, 3.05, -47, 3, alongX: false);
  for (final x in [-17.0, -5.0, 7.0, 18.0]) {
    box(
      'yard low peek cover',
      x,
      .55,
      -36.5,
      2,
      1.1,
      .7,
      FacilitySurface.brick,
    );
  }

  // CQB: a concrete/brick building with two entrances and a partial upper storey.
  box('CQB roof', 73, 7.05, 10, 30.8, .3, 40.8, FacilitySurface.cladding);
  box('CQB north wall', 73, 3.5, 30, 30, 7, .4, FacilitySurface.brick);
  for (final x in [63.5, 82.5]) {
    box(
      'CQB south frontage',
      x,
      2.1,
      -10,
      11,
      4.2,
      .4,
      FacilitySurface.concrete,
    );
  }
  box(
    'CQB south entrance lintel',
    73,
    5.65,
    -10,
    8,
    2.8,
    .4,
    FacilitySurface.concrete,
  );
  // West entrance is the route from the main road; upper windows remain shootable.
  for (final z in [-5.0, 21.0]) {
    box(
      'CQB west wall wing',
      58,
      1.7,
      z,
      .4,
      3.4,
      z < 0 ? 10 : 18,
      FacilitySurface.concrete,
    );
  }
  box('CQB west door lintel', 58, 2.95, 7, .4, .9, 6, FacilitySurface.concrete);
  box(
    'CQB west window sill',
    58,
    3.65,
    10,
    .4,
    .5,
    40,
    FacilitySurface.concrete,
  );
  box('CQB west crown', 58, 6.6, 10, .4, .9, 40, FacilitySurface.concrete);
  for (final z in [-6.0, -2.0, 2.0, 6.0, 10.0, 14.0, 18.0, 22.0, 26.0]) {
    pane('CQB west window', 57.98, 5, z, .07, 2.2, 3.8);
    box(
      'CQB window mullion',
      57.96,
      5,
      z + 1.94,
      .11,
      2.3,
      .08,
      FacilitySurface.steel,
    );
  }
  box('CQB east wall', 88, 3.5, 10, .4, 7, 40, FacilitySurface.concrete);
  box(
    'CQB central spine south',
    72,
    1.6,
    -3,
    .2,
    3.2,
    14,
    FacilitySurface.brick,
  );
  box(
    'CQB central spine north',
    72,
    1.6,
    23,
    .2,
    3.2,
    14,
    FacilitySurface.brick,
  );
  for (final x in [62.0, 69.0, 77.0]) {
    box(
      'CQB room divider',
      x,
      1.6,
      10,
      x < 73 ? 4 : 5,
      3.2,
      .2,
      FacilitySurface.brick,
    );
  }
  box('CQB upper gallery', 79.5, 3.08, 23, 16.5, .24, 14, FacilitySurface.deck);
  stair('CQB internal staircase', 84, 8.8, 2.4, 16);
  rail('CQB gallery rail', 74, 3.75, 16, 5);
  rail('CQB gallery side rail', 71.35, 3.75, 23, 14, alongX: false);
  for (final at in [(62.0, 18.0), (77.0, -3.0), (84.0, 23.0)]) {
    box(
      'CQB room training cover',
      at.$1,
      .65,
      at.$2,
      1.4,
      1.3,
      1,
      FacilitySurface.timber,
    );
  }

  // Precision range: an open canopy, separated lanes and a tall bullet backstop.
  box('precision canopy', 76, 3.8, 60, 54, .25, 6, FacilitySurface.cladding);
  for (final x in [50.0, 61.0, 71.0, 81.0, 91.0, 102.0]) {
    box(
      'precision canopy column',
      x,
      1.85,
      59,
      .22,
      3.7,
      .22,
      FacilitySurface.steel,
    );
  }
  box('precision backstop', 76, 4, 115, 61, 8, .7, FacilitySurface.brick);
  box(
    'precision west berm',
    45,
    2.2,
    89,
    .6,
    4.4,
    52,
    FacilitySurface.concrete,
  );
  box(
    'precision east berm',
    107,
    2.2,
    89,
    .6,
    4.4,
    52,
    FacilitySurface.concrete,
  );
  for (final x in [51.0, 61.0, 71.0, 81.0, 91.0, 101.0]) {
    box(
      'precision firing lane partition',
      x,
      1.05,
      61,
      .12,
      2.1,
      4,
      FacilitySurface.steel,
    );
  }

  // Traversal route: stairs to 2.4 m, a 1.4 m gap, a low slide tunnel and vaults.
  stair('traversal ascent', -8, 66, 3, 12);
  box('traversal launch deck', -8, 2.28, 75, 7, .24, 8, FacilitySurface.deck);
  box('traversal gap landing', .4, 2.28, 75, 7, .24, 8, FacilitySurface.deck);
  box('traversal bridge', .4, 2.28, 86, 3, .24, 14, FacilitySurface.deck);
  box('traversal target deck', -5, 2.28, 95, 12, .24, 7, FacilitySurface.deck);
  rail('traversal deck back rail', -5, 2.95, 98.5, 12);
  rail('traversal launch rail', -11.5, 2.95, 75, 8, alongX: false);
  stair(
    'traversal return stair',
    -8,
    99,
    3,
    12,
    rise: .2,
    run: .48,
    descending: true,
  );
  // A separate low route exercises crouching/sliding without blocking the main road.
  box('slide tunnel ceiling', 13, 1.37, 77, 5, .24, 7, FacilitySurface.deck);
  for (final x in [10.4, 15.6]) {
    box('slide tunnel side', x, .75, 77, .2, 1.5, 7, FacilitySurface.concrete);
  }
  for (final z in [86.0, 93.0, 100.0]) {
    box(
      'traversal vault hurdle',
      13,
      .4,
      z,
      5,
      .8,
      .65,
      FacilitySurface.timber,
    );
  }
  box('mantle practice block', 4, .7, 107, 3, 1.4, 3, FacilitySurface.concrete);

  // Effects hangar: two pitched roof wings and broad open portal, not a warehouse copy.
  box('hangar east side wall', 96, 3, -52, .4, 6, 27, FacilitySurface.cladding);
  for (final z in [-61.0, -43.0]) {
    box(
      'hangar west portal wing',
      58,
      3,
      z,
      .4,
      6,
      9,
      FacilitySurface.cladding,
    );
  }
  box(
    'hangar west portal lintel',
    58,
    5.5,
    -52,
    .4,
    1,
    9,
    FacilitySurface.steel,
  );
  box('hangar rear wall', 77, 3, -38.5, 38, 6, .4, FacilitySurface.brick);
  for (final x in [64.0, 90.0]) {
    box('hangar front wing', x, 3, -65.5, 12, 6, .4, FacilitySurface.cladding);
  }
  box(
    'hangar portal lintel',
    77,
    5.6,
    -65.5,
    14,
    .8,
    .4,
    FacilitySurface.steel,
  );
  for (final side in [-1.0, 1.0]) {
    blocks.add(
      FacilityBlock(
        'hangar pitched roof',
        Vector3(77 + side * 9.5, 7.8, -52),
        Vector3(19.5, .2, 28),
        FacilitySurface.cladding,
        rotation: Quaternion.axisAngle(Vector3(0, 0, 1), -side * .18),
      ),
    );
  }
  for (final z in [-60.0, -51.0]) {
    box(
      'effects lab blast cover',
      68,
      .8,
      z,
      5,
      1.6,
      1,
      FacilitySurface.concrete,
    );
    box(
      'effects lab timber cover',
      85,
      .6,
      z + 3,
      4,
      1.2,
      1,
      FacilitySurface.timber,
    );
  }
  for (final z in [-56.0, -9.0, 32.0, 91.0]) {
    box('campus lamp pole', 38, 2.35, z, .16, 4.7, .16, FacilitySurface.steel);
    box('campus lamp arm', 37.2, 4.7, z, 1.6, .12, .12, FacilitySurface.steel);
    box(
      'campus lamp housing',
      36.5,
      4.64,
      z,
      .65,
      .16,
      .45,
      FacilitySurface.steel,
    );
  }
  for (final x in [65.0, 81.0])
    box('CQB ceiling fixture', x, 6.8, 18, 2.5, .15, .4, FacilitySurface.steel);
  for (final x in [67.0, 87.0]) {
    box(
      'hangar suspended fixture',
      x,
      5.75,
      -52,
      3.2,
      .15,
      .7,
      FacilitySurface.steel,
    );
    box(
      'hangar fixture suspension',
      x,
      6.6,
      -52,
      .045,
      1.7,
      .045,
      FacilitySurface.steel,
    );
  }
  for (final at in [(90.0, -44.0), (62.0, 25.0), (98.0, 32.0)]) {
    box(
      'facility service cabinet',
      at.$1,
      1,
      at.$2,
      1.5,
      2,
      .7,
      FacilitySurface.shutter,
    );
  }
  for (final x in [56.0, 66.0, 76.0, 86.0, 96.0]) {
    box('precision bench', x, .8, 58, 2, .12, .6, FacilitySurface.timber);
    for (final dx in [-.8, .8])
      box(
        'precision bench support',
        x + dx,
        .4,
        58,
        .1,
        .8,
        .4,
        FacilitySurface.steel,
      );
  }
  // Supported perimeter at the new playable limits.
  box('campus east perimeter', 111, 1.1, 22.5, .7, 2.2, 195);
  box('campus south perimeter', 44, .8, -75, 135, 1.6, .7);
  box('campus north perimeter', 44, 1.1, 120, 135, 2.2, .7);
}
