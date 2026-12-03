"""Blender --background --python tool/prepare_tree_lod.py -- <source.blend>."""
import bpy
import json
import struct
import sys
from array import array
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'third_party/sources/forest/tree_small_02'
source=Path(sys.argv[sys.argv.index('--')+1])
bpy.ops.wm.open_mainfile(filepath=str(source))
obj=bpy.data.objects['tree_small_02_LOD1']
scene=bpy.data.scenes.new('runtime tree');scene.collection.objects.link(obj);bpy.context.window.scene=scene
obj.hide_viewport=False;obj.hide_render=False;obj.hide_set(False)
obj.location=(0,0,0)

def texture(path,non_color=False):
 image=bpy.data.images.load(str(path),check_existing=True)
 if non_color:image.colorspace_settings.name='Non-Color'
 return image

for material in obj.data.materials:
 name=material.name.lower();leaf='leaves' in name;branch='branch' in name
 stem='tree_small_02_leaves' if leaf else 'tree_small_02_branch' if branch else 'tree_small_02'
 images=[texture(SOURCE/'textures'/(stem+'_diff_1k.jpg')),
         texture(SOURCE/'textures'/(stem+'_nor_gl_1k.jpg'),True),
         texture(SOURCE/'textures'/(stem+'_arm_1k.jpg'),True)]
 if leaf:
  alpha=texture(SOURCE/'alpha.png',True);alpha.scale(*images[0].size)
  width,height=images[0].size[:];rgba=array('f',[0])*(width*height*4);mask=array('f',[0])*(width*height*4)
  images[0].pixels.foreach_get(rgba);alpha.pixels.foreach_get(mask)
  for index in range(width*height):rgba[index*4+3]=mask[index*4]
  packed=bpy.data.images.new('tree leaves RGBA',width,height,alpha=True)
  packed.pixels.foreach_set(rgba);packed.pack();images[0]=packed
 material.use_nodes=True;nodes=material.node_tree.nodes;nodes.clear();links=material.node_tree.links
 shader=nodes.new('ShaderNodeBsdfPrincipled');output=nodes.new('ShaderNodeOutputMaterial');links.new(shader.outputs[0],output.inputs['Surface'])
 shader.inputs['Metallic'].default_value=0;shader.inputs['Roughness'].default_value=.85
 uv=nodes.new('ShaderNodeUVMap');uv.uv_map=obj.data.uv_layers[min(1,len(obj.data.uv_layers)-1)].name if branch else obj.data.uv_layers[0].name
 coordinate=uv.outputs[0]
 if branch:
  mapping=nodes.new('ShaderNodeMapping');mapping.inputs['Scale'].default_value=(3,.6,1);mapping.inputs['Location'].default_value=(0,.4,0);links.new(coordinate,mapping.inputs['Vector']);coordinate=mapping.outputs[0]
 samplers=[]
 for image in images:
  node=nodes.new('ShaderNodeTexImage');node.image=image;links.new(coordinate,node.inputs['Vector']);samplers.append(node)
 links.new(samplers[0].outputs['Color'],shader.inputs['Base Color'])
 if leaf:links.new(samplers[0].outputs['Alpha'],shader.inputs['Alpha'])
 normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.6;links.new(samplers[1].outputs['Color'],normal.inputs['Color']);links.new(normal.outputs[0],shader.inputs['Normal'])
 separate=nodes.new('ShaderNodeSeparateColor');links.new(samplers[2].outputs['Color'],separate.inputs[0]);links.new(separate.outputs['Green'],shader.inputs['Roughness'])
 material.use_backface_culling=False
# Start with the artist's LOD1. The earlier whole-mesh 0.4% collapse erased
# leaf silhouettes. A modest reduction keeps leaf clusters and the trunk intact.
bpy.context.view_layer.objects.active=obj;obj.select_set(True)
modifier=obj.modifiers.new('runtime LOD','DECIMATE');modifier.ratio=.42
bpy.ops.object.modifier_apply(modifier=modifier.name)
print('TREE_RUNTIME_FACES',len(obj.data.polygons),flush=True)
path=ROOT/'assets/resources/models/tree_small_02.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=False)
data=path.read_bytes();length=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+length]);binary=data[20+length:]
for material in doc['materials']:
 if 'leaves' in material.get('name','').lower():
  material['alphaMode']='MASK';material['alphaCutoff']=.3;material['doubleSided']=True
payload=json.dumps(doc,separators=(',',':')).encode();payload+=b' '*((-len(payload))%4)
path.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(payload)+len(binary))+struct.pack('<I4s',len(payload),b'JSON')+payload+binary)

# The medium model keeps the same material channels, UVs and import basis.
modifier=obj.modifiers.new('medium distance LOD','DECIMATE');modifier.ratio=.25
bpy.ops.object.modifier_apply(modifier=modifier.name)
path=ROOT/'assets/resources/models/tree_small_02_medium.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=False)
data=path.read_bytes();length=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+length]);binary=data[20+length:]
for material in doc['materials']:
 if 'leaves' in material.get('name','').lower():
  material['alphaMode']='MASK';material['alphaCutoff']=.3;material['doubleSided']=True
payload=json.dumps(doc,separators=(',',':')).encode();payload+=b' '*((-len(payload))%4)
path.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(payload)+len(binary))+struct.pack('<I4s',len(payload),b'JSON')+payload+binary)
print('MEDIUM_RUNTIME_FACES',len(obj.data.polygons),flush=True)
