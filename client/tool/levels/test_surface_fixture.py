import json
import math
import struct
import unittest

from create_pipeline_lab import build_glb


def document(data):
    length = struct.unpack_from('<I', data, 12)[0]
    return json.loads(data[20:20+length]), data[28+length:]


def stream(doc, binary, index):
    accessor = doc['accessors'][index]
    view = doc['bufferViews'][accessor['bufferView']]
    width = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[accessor['type']]
    return struct.unpack_from('<' + ('f' if accessor['componentType'] == 5126 else 'H') *
                              (accessor['count'] * width), binary, view['byteOffset'])


class SurfaceFixtureTest(unittest.TestCase):
    def test_world_uv_density_and_tangent_frames_are_baked_in_the_glb(self):
        doc, binary = document(build_glb([dict(id='floor', center=[0, 0, 0], size=[2, 4, 8])]))
        primitive = doc['meshes'][0]['primitives'][0]
        attrs = primitive['attributes']
        positions, normals, uvs, tangents = [stream(doc, binary, attrs[name])
                                           for name in ('POSITION', 'NORMAL', 'TEXCOORD_0', 'TANGENT')]
        self.assertEqual(doc['materials'][primitive['material']]['name'], 'p106_concrete')
        for face in range(6):
            start = face*4
            for next_vertex, uv_axis in [(start+1, 0), (start+3, 1)]:
                distance = math.sqrt(sum((positions[next_vertex*3+i] - positions[start*3+i])**2 for i in range(3)))
                self.assertAlmostEqual(abs(uvs[next_vertex*2+uv_axis]-uvs[start*2+uv_axis]), distance/2)
            normal, tangent = normals[start*3:start*3+3], tangents[start*4:start*4+3]
            self.assertAlmostEqual(sum(a*b for a,b in zip(normal,tangent)), 0)
            self.assertEqual(tangents[start*4+3], -1)

    def test_low_detail_variant_keeps_the_same_bounds_and_fewer_triangles(self):
        doc, binary = document(build_glb([dict(id='cover', center=[3, .7, 2], size=[2, 1.4, 2])]))
        high, low = [doc['meshes'][doc['nodes'][i]['mesh']]['primitives'][0] for i in doc['nodes'][0]['children']]
        high_bounds = doc['accessors'][high['attributes']['POSITION']]
        low_bounds = doc['accessors'][low['attributes']['POSITION']]
        self.assertEqual(high_bounds['min'], low_bounds['min'])
        self.assertEqual(high_bounds['max'], low_bounds['max'])
        self.assertLess(doc['accessors'][low['indices']]['count'], doc['accessors'][high['indices']]['count'])
        for primitive in (high, low):
            attrs = primitive['attributes']
            self.assertEqual(doc['accessors'][attrs['TEXCOORD_0']]['count'], doc['accessors'][attrs['TANGENT']]['count'])


if __name__ == '__main__':
    unittest.main()
