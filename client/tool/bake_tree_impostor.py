"""Blender: four orthographic views of the real tree for distant impostors."""
import bpy
import math
import json
from array import array
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/resources/models/tree_small_02.glb'))
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
points=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
low=Vector([min(p[i] for p in points) for i in range(3)]);high=Vector([max(p[i] for p in points) for i in range(3)])
center=(low+high)*.5;size=max(high-low)*1.08
world=bpy.data.worlds.new('ambient sky');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.72,.85,1);world.node_tree.nodes['Background'].inputs[1].default_value=.7;bpy.context.scene.world=world
sun=bpy.data.lights.new('sun','SUN');sun.energy=2;sun.angle=.06
light=bpy.data.objects.new('sun',sun);bpy.context.collection.objects.link(light);light.rotation_euler=(.5,-.4,-.6)
camera=bpy.data.cameras.new('impostor camera');camera.type='ORTHO';camera.ortho_scale=size
cam=bpy.data.objects.new('impostor camera',camera);bpy.context.collection.objects.link(cam)
scene=bpy.context.scene;scene.camera=cam;scene.render.engine='CYCLES';scene.cycles.samples=8;scene.render.film_transparent=True
pixels=384;scene.render.resolution_x=pixels;scene.render.resolution_y=pixels;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA'
scene.view_settings.view_transform='Standard';scene.view_settings.look='None'
atlas=array('f',[0])*(pixels*pixels*4*4)
for index in range(4):
 angle=index*math.pi/2
 cam.location=center+Vector((math.sin(angle)*size*2,-math.cos(angle)*size*2,0))
 cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath='/tmp/p106-tree-impostor-'+str(index)+'.png'
 bpy.ops.render.render(write_still=True)
 image=bpy.data.images.load(scene.render.filepath,check_existing=False)
 sample=array('f',[0])*(pixels*pixels*4);image.pixels.foreach_get(sample)
 for row in range(pixels):
  start=(row*pixels*4+index*pixels)*4
  atlas[start:start+pixels*4]=sample[row*pixels*4:(row+1)*pixels*4]
output=bpy.data.images.new('tree impostor atlas',pixels*4,pixels,alpha=True);output.pixels.foreach_set(atlas)
output.file_format='PNG';output.filepath_raw=str(ROOT/'assets/resources/textures/tree_impostor.png');output.save()
(ROOT/'assets/resources/tree_impostor.json').write_text(json.dumps({'frameScale':size/(high.z-low.z),'columns':4,'triangles':2})+'\n')
