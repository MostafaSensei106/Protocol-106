"""Blender: a larger photographic ground tile with rotated, blended detail."""
import bpy
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_plane_add(size=2)
plane=bpy.context.object
material=bpy.data.materials.new('blended photographic forest floor');material.use_nodes=True
nodes=material.node_tree.nodes;nodes.clear();links=material.node_tree.links
uv=nodes.new('ShaderNodeTexCoord')
image=bpy.data.images.load(str(ROOT/'assets/resources/materials/forest_floor/albedo.jpg'))
samples=[]
for scale,rotation,offset in [(8,0,(0,0,0)),(5.7,.71,(.37,.19,0)),(10.2,-.43,(.11,.53,0))]:
 mapping=nodes.new('ShaderNodeMapping');mapping.inputs['Scale'].default_value=(scale,scale,1);mapping.inputs['Rotation'].default_value=(0,0,rotation);mapping.inputs['Location'].default_value=offset
 links.new(uv.outputs['UV'],mapping.inputs['Vector'])
 tex=nodes.new('ShaderNodeTexImage');tex.image=image;links.new(mapping.outputs['Vector'],tex.inputs['Vector']);samples.append(tex)
noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=5.3;noise.inputs['Detail'].default_value=3;links.new(uv.outputs['UV'],noise.inputs['Vector'])
mix=nodes.new('ShaderNodeMixRGB');links.new(noise.outputs['Fac'],mix.inputs[0]);links.new(samples[0].outputs['Color'],mix.inputs[1]);links.new(samples[1].outputs['Color'],mix.inputs[2])
noise2=nodes.new('ShaderNodeTexNoise');noise2.inputs['Scale'].default_value=2.7;noise2.inputs['Detail'].default_value=2;links.new(uv.outputs['UV'],noise2.inputs['Vector'])
mix2=nodes.new('ShaderNodeMixRGB');links.new(noise2.outputs['Fac'],mix2.inputs[0]);links.new(mix.outputs[0],mix2.inputs[1]);links.new(samples[2].outputs['Color'],mix2.inputs[2])
emission=nodes.new('ShaderNodeEmission');links.new(mix2.outputs[0],emission.inputs['Color']);out=nodes.new('ShaderNodeOutputMaterial');links.new(emission.outputs[0],out.inputs['Surface'])
plane.data.materials.append(material)
target=bpy.data.images.new('forest ground macro',4096,4096,alpha=False)
bake=nodes.new('ShaderNodeTexImage');bake.image=target;nodes.active=bake
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=1
bpy.ops.object.bake(type='EMIT',margin=8)
scene.render.image_settings.file_format='JPEG';scene.render.image_settings.quality=92
scene.view_settings.view_transform='Standard';scene.view_settings.look='None'
target.save_render(str(ROOT/'assets/resources/materials/forest_floor/albedo_macro.jpg'),scene=scene)
