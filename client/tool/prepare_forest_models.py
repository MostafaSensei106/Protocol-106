"""Run with Blender --background --python; make compact runtime GLBs."""
import bpy
from array import array
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'third_party/sources/forest'
OUT = ROOT / 'assets/resources/models'
for asset, names, budget in [
 ('fern_02', ['fern_02_a'], 1800),
 ('grass_medium_01', ['grass_medium_01_small_a_LOD0'], 600),
]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=str(SOURCE/asset/(asset+'.gltf')))
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 if names is None:
  meshes=meshes[:1]
 else:
  meshes=[o for o in meshes if any(o.name.startswith(n) for n in names)]
 if not meshes: raise RuntimeError('No meshes for '+asset)
 # Poly Haven's glTF lists RGB JPEGs and omits the separate alpha map.
 # Pack the original mask into diffuse alpha instead of guessing transparency.
 alpha_path=SOURCE/asset/'alpha.png'
 if alpha_path.exists():
  alpha=bpy.data.images.load(str(alpha_path));alpha.colorspace_settings.name='Non-Color'
  for old in list(bpy.data.images):
   if 'diff' not in old.name.lower():continue
   if asset=='tree_small_02' and 'leaves' not in old.name.lower():continue
   width,height=old.size[:];alpha.scale(width,height)
   rgba=array('f',[0])*(width*height*4);mask=array('f',[0])*(width*height*4)
   old.pixels.foreach_get(rgba);alpha.pixels.foreach_get(mask)
   for index in range(width*height):rgba[index*4+3]=mask[index*4]
   packed=bpy.data.images.new(old.name+'_rgba',width,height,alpha=True)
   packed.pixels.foreach_set(rgba);packed.file_format='PNG';packed.pack()
   for material in bpy.data.materials:
    if not material.use_nodes:continue
    for node in material.node_tree.nodes:
     if node.type=='TEX_IMAGE' and node.image==old:node.image=packed
 bpy.ops.object.select_all(action='DESELECT')
 for o in meshes:
  o.select_set(True)
  bpy.context.view_layer.objects.active=o
  o.location.x=0; o.location.y=0
  polygons=sum(max(1,len(p.vertices)-2) for p in o.data.polygons)
  if polygons>budget:
   dec=o.modifiers.new('runtime triangle budget','DECIMATE');dec.ratio=budget/polygons
   bpy.ops.object.modifier_apply(modifier=dec.name)
  # A small bevel is already present in the scanned source; preserve its UVs.
 for image in bpy.data.images:
  if image.size[0]>1024:image.scale(1024,1024)
 bpy.ops.export_scene.gltf(filepath=str(OUT/(asset+'.glb')),
   export_format='GLB',use_selection=True,export_animations=False,
   export_image_format='AUTO',export_extras=False)
 path=OUT/(asset+'.glb')
 data=path.read_bytes();length=struct.unpack_from('<I',data,12)[0]
 document=json.loads(data[20:20+length]);binary=data[20+length:]
 for material in document.get('materials',[]):
  if material.get('alphaMode')=='BLEND':
   material['alphaMode']='MASK';material['alphaCutoff']=.35;material['doubleSided']=True
 payload=json.dumps(document,separators=(',',':')).encode();payload+=b' '*((-len(payload))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,20+len(payload)+len(binary))+struct.pack('<I4s',len(payload),b'JSON')+payload+binary)
 print('EXPORTED',asset,[(o.name,len(o.data.polygons)) for o in meshes],flush=True)
