part of 'facility_environment.dart';

/// One watertight top surface across intersections, with no coplanar road boxes.
Node _buildCampusRoadSurface(Material material) {
  final xs = <double>{}, zs = <double>{};
  for (final road in CampusPlan.roads) {
    xs.addAll([road.x - road.width / 2, road.x + road.width / 2]);
    zs.addAll([road.z - road.depth / 2, road.z + road.depth / 2]);
  }
  final x = xs.toList()..sort(), z = zs.toList()..sort();
  final positions = <double>[],
      normals = <double>[],
      uv = <double>[],
      indices = <int>[];
  for (var iz = 0; iz < z.length - 1; iz++) {
    for (var ix = 0; ix < x.length - 1; ix++) {
      final cx = (x[ix] + x[ix + 1]) / 2, cz = (z[iz] + z[iz + 1]) / 2;
      if (!CampusPlan.roads.any(
        (r) =>
            (cx - r.x).abs() < r.width / 2 + .001 &&
            (cz - r.z).abs() < r.depth / 2 + .001,
      ))
        continue;
      final at = positions.length ~/ 3;
      for (final point in [
        (x[ix], z[iz]),
        (x[ix + 1], z[iz]),
        (x[ix], z[iz + 1]),
        (x[ix + 1], z[iz + 1]),
      ]) {
        positions.addAll([point.$1, .036, point.$2]);
        normals.addAll([0, 1, 0]);
        uv.addAll([point.$1 / 3, point.$2 / 3]);
      }
      indices.addAll([at, at + 2, at + 1, at + 1, at + 2, at + 3]);
    }
  }
  return Node(
      name: 'connected campus asphalt surface',
      mesh: Mesh(
        MeshGeometry.fromArrays(
          positions: Float32List.fromList(positions),
          normals: Float32List.fromList(normals),
          texCoords: Float32List.fromList(uv),
          indices: indices,
        ),
        material,
      ),
    )
    ..raycastable = false
    ..shadowCastingMode = ShadowCastingMode.off;
}

void _buildCampusDetails(
  Node root,
  _FacilityBatch batch,
  ArenaMaterials materials,
  double Function() clock,
  SceneLightingController lighting,
) {
  final paint = _color(.7, .72, .65, roughness: .95)..depthLayer = 1;
  final coral = _color(.65, .12, .1, roughness: .9)..depthLayer = 1;
  final steel = _color(.08, .105, .12, metallic: .45, roughness: .75);
  final lime = _color(.4, .55, .16, roughness: .9)..depthLayer = 1;
  for (final road in CampusPlan.roads) {
    final alongZ = road.depth > road.width,
        length = alongZ ? road.depth : road.width;
    for (var offset = -length / 2 + 3; offset < length / 2; offset += 6) {
      batch.box(
        'campus road centre dashes',
        vm.Vector3(
          road.x + (alongZ ? 0 : offset),
          .047,
          road.z + (alongZ ? offset : 0),
        ),
        vm.Vector3(alongZ ? .12 : 2.6, .008, alongZ ? 2.6 : .12),
        paint,
        shadow: false,
      );
    }
    for (final side in [-1.0, 1.0]) {
      batch.box(
        'campus road edge line',
        vm.Vector3(
          road.x + (alongZ ? side * (road.width / 2 - .35) : 0),
          .047,
          road.z + (alongZ ? 0 : side * (road.depth / 2 - .35)),
        ),
        vm.Vector3(alongZ ? .08 : road.width, .008, alongZ ? road.depth : .08),
        paint,
        shadow: false,
      );
    }
  }
  for (final x in [0.0, 31.0, 74.0]) {
    for (var i = 0; i < 7; i++) {
      batch.box(
        'pedestrian crossing',
        vm.Vector3(x, .05, -28.0 + i),
        vm.Vector3(4, .01, .42),
        paint,
        shadow: false,
      );
    }
  }
  // Roadside service furniture stays outside the ten metre spine.
  for (final z in [-56.0, -9.0, 32.0, 91.0]) {
    for (final x in [24.0, 40.0]) {
      batch.box(
        'roadside bollard',
        vm.Vector3(x, .55, z),
        vm.Vector3(.16, 1.1, .16),
        steel,
      );
      batch.box(
        'bollard coral band',
        vm.Vector3(x, .75, z),
        vm.Vector3(.17, .2, .17),
        coral,
        shadow: false,
      );
    }
  }
  final streetGlow = _color(.7, .68, .6, emission: vm.Vector3(3, 2.7, 2.1));
  final ceilingGlow = _color(.78, .8, .76, emission: vm.Vector3(3, 2.9, 2.7));
  lighting.bindEmission(streetGlow, nightOnly: true);
  lighting.bindEmission(ceilingGlow);
  for (final z in [-56.0, -9.0, 32.0, 91.0])
    batch.box(
      'streetlight diffuser',
      vm.Vector3(36.5, 4.54, z),
      vm.Vector3(.55, .025, .35),
      streetGlow,
      shadow: false,
    );
  for (final x in [65.0, 81.0])
    batch.box(
      'CQB ceiling diffuser',
      vm.Vector3(x, 6.69, 18),
      vm.Vector3(2.3, .03, .3),
      ceilingGlow,
      shadow: false,
    );
  for (final x in [67.0, 87.0])
    batch.box(
      'hangar ceiling diffuser',
      vm.Vector3(x, 5.64, -52),
      vm.Vector3(3, .03, .5),
      ceilingGlow,
      shadow: false,
    );
  // Each district has a visible threshold and a readable static sign.
  void sign(
    String code,
    String title,
    String subtitle,
    vm.Vector3 at,
    int color, {
    double yaw = 0,
    double height = 1,
  }) {
    final signRoot = Node(name: '$code wayfinding')
      ..position = at
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), yaw);
    late WidgetComponent widget;
    widget = WidgetComponent(
      child: _CampusSignPanel(
        code: code,
        title: title,
        subtitle: subtitle,
        color: color,
        ready: () => widget.controller.requestCapture(),
      ),
      size: const fw.Size(768, 192),
      worldHeight: height,
      pixelRatio: 1,
      displayReferred: false,
      update: WidgetUpdatePolicy.manual,
      input: WidgetInput.manual,
    );
    final face = GameSceneSpace.imported(
      Node(name: '$code sign face')
        ..raycastable = false
        ..shadowCastingMode = ShadowCastingMode.off
        ..addComponent(widget),
    );
    signRoot.add(face);
    root.add(signRoot);
  }

  sign(
    'A1',
    'RANGE 106',
    'RIFLE LANES / UPPER GALLERIES',
    vm.Vector3(0, 6.9, -.34),
    0xff72d9d1,
    height: 1.2,
  );
  sign(
    'B2',
    'CONTAINER YARD',
    'PEEK / TRACK / ELEVATION',
    vm.Vector3(-17, 2.6, -34),
    0xffef6c65,
    yaw: math.pi,
    height: .9,
  );
  sign(
    'C3',
    'CQB HOUSE',
    'ROOM CLEARING / STAIRS / GLASS',
    vm.Vector3(57.7, 3.1, 7),
    0xffefbc71,
    yaw: math.pi / 2,
    height: .85,
  );
  sign(
    'D4',
    'PRECISION RANGE',
    '20 / 35 / 50 METRES',
    vm.Vector3(76, 3.2, 56.7),
    0xff77b7e8,
    height: .95,
  );
  sign(
    'E5',
    'TRAVERSAL COURSE',
    'FOLLOW THE LIME CHECKPOINTS',
    vm.Vector3(-15, 2.5, 65),
    0xffb0ca77,
    height: .9,
  );
  sign(
    'F6',
    'EFFECTS HANGAR',
    'FLASH / SMOKE / SIGHTLINES',
    vm.Vector3(77, 5.6, -65.75),
    0xffbc9cdb,
    height: .65,
  );
  sign(
    'F6',
    'EFFECTS HANGAR',
    'WEST ACCESS',
    vm.Vector3(57.75, 5.5, -52),
    0xffbc9cdb,
    yaw: math.pi / 2,
    height: .7,
  );
  sign(
    '00',
    'CAMPUS 106',
    'WEST: RANGE + YARD / EAST: CQB + HANGAR / NORTH: PRECISION + MOVEMENT',
    vm.Vector3(20, 2.6, -26),
    0xffef6c65,
    height: 1.1,
  );
  sign(
    'HQ',
    'ARMORY / START',
    'EQUIP HERE THEN EXPLORE THE CAMPUS',
    vm.Vector3(-17, 2.5, -12),
    0xff72d9d1,
    height: .9,
  );
  for (final at in [
    vm.Vector3(-17, 1.1, -34),
    vm.Vector3(-15, 1.1, 65),
    vm.Vector3(20, 1.1, -26),
    vm.Vector3(-17, 1.1, -12),
  ]) {
    batch.box('freestanding sign mast', at, vm.Vector3(.16, 2.2, .16), steel);
  }
  for (final x in [56.0, 66.0, 76.0, 86.0, 96.0]) {
    batch.box(
      'precision shooting threshold',
      vm.Vector3(x, .05, 60),
      vm.Vector3(5.5, .01, .16),
      coral,
      shadow: false,
    );
    for (final z in [80.0, 95.0, 110.0]) {
      batch.box(
        'precision distance line',
        vm.Vector3(x, .035, z),
        vm.Vector3(5.5, .008, .08),
        paint,
        shadow: false,
      );
    }
  }
  // A visual route follows the real traversal platforms, with one deliberate gap.
  for (final at in [
    vm.Vector3(-8, .012, 65),
    vm.Vector3(-8, 2.412, 74),
    vm.Vector3(.4, 2.412, 75),
    vm.Vector3(.4, 2.412, 87),
    vm.Vector3(-5, 2.412, 95),
    vm.Vector3(-8, .012, 108),
  ]) {
    batch.box(
      'traversal checkpoint floor stripe',
      at,
      vm.Vector3(2, .012, 1),
      lime,
      shadow: false,
    );
  }
  for (final z in [70.0, 80.0, 90.0, 100.0]) {
    batch.box(
      'movement lane edge',
      vm.Vector3(17, .025, z),
      vm.Vector3(.08, .01, 6),
      lime,
      shadow: false,
    );
  }
  // Ribbed containers, hangar trusses and utilities distinguish the silhouettes.
  for (final at in [
    vm.Vector3(-13, 0, -54),
    vm.Vector3(-1, 0, -54),
    vm.Vector3(14, 0, -47),
    vm.Vector3(-12, 0, -65),
    vm.Vector3(8, 0, -64),
  ]) {
    for (var i = 0; i < 11; i++) {
      for (final side in [-1.0, 1.0]) {
        batch.box(
          'container pressed rib',
          at + vm.Vector3(-3.1 + i * .62, 1.25, side * 1.53),
          vm.Vector3(.045, 2.35, .05),
          steel,
        );
      }
    }
    for (final dx in [-3.35, 3.35]) {
      batch.box(
        'container corner post',
        at + vm.Vector3(dx, 1.25, 0),
        vm.Vector3(.12, 2.55, 3.1),
        steel,
      );
    }
  }
  for (final z in [-63.0, -54.0, -45.0]) {
    batch.beam(
      'hangar left roof truss',
      vm.Vector3(58, 6, z),
      vm.Vector3(77, 9.5, z),
      .15,
      steel,
    );
    batch.beam(
      'hangar right roof truss',
      vm.Vector3(77, 9.5, z),
      vm.Vector3(96, 6, z),
      .15,
      steel,
    );
    batch.beam(
      'hangar tie beam',
      vm.Vector3(58, 5.9, z),
      vm.Vector3(96, 5.9, z),
      .1,
      steel,
    );
  }
  for (final at in [
    vm.Vector3(62, 5.2, -65.77),
    vm.Vector3(92, 5.2, -65.77),
    vm.Vector3(88.25, 5, 18),
  ]) {
    final rotor = Node(name: 'operating ventilation fan')
      ..shadowCastingMode = ShadowCastingMode.off
      ..raycastable = false
      ..addComponent(_CampusRotor(clock));
    for (var i = 0; i < 2; i++) {
      rotor.add(
        Node(
            name: 'fan blade',
            mesh: Mesh(batch.geometry.box(vm.Vector3(.16, 1.3, .045)), steel),
          )
          ..rotation = vm.Quaternion.axisAngle(
            vm.Vector3(0, 0, 1),
            i * math.pi / 2,
          )
          ..shadowCastingMode = ShadowCastingMode.off
          ..raycastable = false,
      );
    }
    root.add(
      Node(name: 'ventilation fan mount')
        ..position = at
        ..rotation = vm.Quaternion.axisAngle(
          vm.Vector3(0, 1, 0),
          at.x > 88 && at.z > 0 ? math.pi / 2 : 0,
        )
        ..add(rotor),
    );
  }
}

class _CampusRotor extends Component {
  _CampusRotor(this.clock);
  final double Function() clock;
  double _previous = -1;
  @override
  void update(double deltaSeconds) {
    final time = clock();
    if (time == _previous) return;
    _previous = time;
    node.rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), time * 4.5);
  }
}

class _CampusSignPanel extends fw.StatefulWidget {
  const _CampusSignPanel({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.ready,
  });
  final String code, title, subtitle;
  final int color;
  final fw.VoidCallback ready;
  @override
  fw.State<_CampusSignPanel> createState() => _CampusSignPanelState();
}

class _CampusSignPanelState extends fw.State<_CampusSignPanel> {
  @override
  void initState() {
    super.initState();
    fw.WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.ready();
    });
  }

  @override
  fw.Widget build(fw.BuildContext context) => fw.Directionality(
    textDirection: fw.TextDirection.ltr,
    child: fw.DecoratedBox(
      decoration: fw.BoxDecoration(
        color: const fw.Color(0xff18232a),
        border: fw.Border(
          left: fw.BorderSide(color: fw.Color(widget.color), width: 14),
        ),
      ),
      child: fw.Padding(
        padding: const fw.EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        child: fw.Column(
          crossAxisAlignment: fw.CrossAxisAlignment.start,
          mainAxisAlignment: fw.MainAxisAlignment.center,
          children: [
            fw.Text(
              '${widget.code}  /  ${widget.title}',
              maxLines: 1,
              style: fw.TextStyle(
                fontFamily: 'Rajdhani',
                fontSize: 42,
                fontWeight: fw.FontWeight.w700,
                color: fw.Color(widget.color),
              ),
            ),
            const fw.SizedBox(height: 6),
            fw.Text(
              widget.subtitle,
              maxLines: 2,
              style: const fw.TextStyle(
                fontFamily: 'Barlow',
                fontSize: 19,
                color: fw.Color(0xffd1d9da),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
