import math
import unittest

from export_blender_level import (box_from_corners, runtime_point, runtime_yaw,
                                  build_navigation, build_lod_groups, boolean_property)


class ExportCoordinatesTest(unittest.TestCase):
    def test_point_matches_blender_gltf_then_scene_z_conversion(self):
        # Blender (x,y,z) -> glTF (x,z,-y) -> Scene (x,z,y).
        self.assertEqual(runtime_point((3, -7, 2)), [3, 2, -7])

    def test_boxes_preserve_center_and_full_extents(self):
        corners = [(x, y, z) for x in (2, 4) for y in (-8, -6) for z in (0, 4)]
        center, size = box_from_corners(corners)
        self.assertEqual(center, [3, 2, -7])
        self.assertEqual(size, [2, 4, 2])

    def test_spawn_heading_uses_runtime_positive_z_as_zero(self):
        self.assertEqual(runtime_yaw((0, 1, 0)), 0)
        self.assertEqual(runtime_yaw((1, 0, 0)), 90)
        self.assertEqual(runtime_yaw((-1, 0, 0)), -90)
        self.assertTrue(math.isclose(abs(runtime_yaw((0, -1, 0))), 180))

    def test_tilted_or_degenerate_spawn_is_rejected(self):
        for direction in [(0, 0, 1), (0, 0, 0), (0, 1, .1)]:
            with self.subTest(direction=direction), self.assertRaises(ValueError):
                runtime_yaw(direction)

    def test_navigation_links_are_resolved_and_deduplicated(self):
        graph = build_navigation([dict(id='a', position=[0, 0, 0], links=['b']),
                                  dict(id='b', position=[0, 0, 1], links=['a'])])
        self.assertEqual(graph['links'], [{'from': 'a', 'to': 'b'}])
        for invalid in ['missing', 'a']:
            with self.assertRaises(ValueError):
                build_navigation([dict(id='a', position=[0, 0, 0], links=[invalid])])

    def test_lod_export_sorts_thresholds_and_rejects_ambiguous_groups(self):
        low = dict(group='g', node='low', screenSize=0, hysteresis=.1)
        high = dict(group='g', node='high', screenSize=.3, hysteresis=.1)
        self.assertEqual(build_lod_groups([low, high])[0]['levels'],
                         [dict(node='high', screenSize=.3), dict(node='low', screenSize=0)])
        for entries in [[low], [low, dict(high, screenSize=0)],
                        [low, dict(high, hysteresis=.2)], [low, dict(high, screenSize=math.nan)]]:
            with self.assertRaises(ValueError):
                build_lod_groups(entries)

    def test_boolean_properties_do_not_treat_false_text_as_true(self):
        self.assertFalse(boolean_property(False))
        self.assertFalse(boolean_property(0))
        self.assertTrue(boolean_property(1))
        with self.assertRaises(ValueError):
            boolean_property('false')


if __name__ == '__main__':
    unittest.main()
