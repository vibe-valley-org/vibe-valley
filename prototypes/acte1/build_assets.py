import bpy, math, json
from mathutils import Vector
from pathlib import Path
P=Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mat=bpy.data.materials.new('Palette_mate');mat.use_nodes=True
nodes=mat.node_tree.nodes;nodes.clear();out=nodes.new('ShaderNodeOutputMaterial');bs=nodes.new('ShaderNodeBsdfPrincipled');vc=nodes.new('ShaderNodeVertexColor');vc.layer_name='Color';bs.inputs['Roughness'].default_value=.82;mat.node_tree.links.new(vc.outputs['Color'],bs.inputs['Base Color']);mat.node_tree.links.new(bs.outputs[0],out.inputs['Surface'])
colors={'cloud':(244,241,234),'beige':(222,207,181),'ink':(11,16,38),'gold':(255,197,61),'lime':(198,255,0)}
def color(o,c):
 a=o.data.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
 for x in a.data:x.color_srgb=tuple(channel / 255 for channel in colors[c]) + (1,)
 o.data.materials.append(mat)
def box(n,loc,dim,c,b=.04):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=n;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if b:
  m=o.modifiers.new('Biseau','BEVEL');m.width=b;m.segments=1;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=m.name)
 color(o,c);return o
def cyl(n,loc,r,h,c,vertices=12):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=h,location=loc);o=bpy.context.object;o.name=n;color(o,c);return o
def sphere(n,loc,scale,c):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,location=loc);o=bpy.context.object;o.name=n;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);color(o,c);return o
def export(name,fn,at):
 bpy.ops.object.select_all(action='DESELECT');before=set(bpy.context.scene.objects);fn();objs=sorted(set(bpy.context.scene.objects)-before, key=lambda obj: obj.name)
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.convert(target='MESH');bpy.ops.object.join();o=bpy.context.object;o.name=name
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True);bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
 o.data.calc_loop_triangles();tris=len(o.data.loop_triangles)
 bpy.ops.export_scene.gltf(filepath=str(P/(name+'.glb')),export_format='GLB',use_selection=True,export_yup=True)
 o.location=at
 return {'name':name,'triangles':tris,'materials':len(o.data.materials)}
def bureau():
 box('Socle',(0,0,.1),(3.8,3.8,.2),'cloud');box('Plateau',(0,0,.9),(2.6,1.3,.18),'beige')
 for x in [-1,1]:box('Pied',(x,0,.5),(.18,1,.8),'ink')
 box('Ecran',(0,-.32,1.45),(1.4,.16,.9),'ink');box('Affichage',(0,-.22,1.45),(1.17,.05,.68),'lime');box('Clavier',(0,.43,1.02),(.9,.35,.08),'cloud');box('Tour',(1.38,-.55,.55),(.5,.75,.9),'ink');box('Etiquette',(1.38,-.15,.66),(.26,.06,.24),'gold')
def rack():
 box('Socle',(0,0,.1),(3.8,3.8,.2),'cloud');box('Armoire',(0,0,1.55),(1.7,1.2,2.7),'ink')
 for i in range(5):
  box('Module',(0,.63,.58+i*.43),(1.42,.09,.33),'cloud');box('Voyant',(.48,.69,.58+i*.43),(.16,.05,.14),'lime')
 box('Toit',(0,0,2.96),(1.95,1.45,.2),'beige')
def hub():
 box('Socle',(0,0,.1),(3.8,3.8,.2),'cloud');box('Batiment',(0,0,1.05),(2.8,2.1,1.85),'cloud');box('Toit',(0,0,2.06),(3.0,2.3,.2),'beige');box('Porte',(0,1.08,.88),(1.6,.1,1.36),'ink');box('Colis',(0,1.18,.85),(.6,.12,.58),'gold');cyl('Antenne',(0,0,2.47),.13,.7,'ink');sphere('Signal',(0,0,2.9),(.3,.3,.3),'lime')
def bean():
 box('Socle',(0,0,.1),(3.8,3.8,.2),'cloud');sphere('Pouf',(0,0,.65),(1.15,.85,.55),'beige');sphere('Dossier',(0,-.45,1.06),(.85,.45,.65),'gold')
def agent():
 sphere('Capsule',(0,0,.72),(.34,.34,.72),'cloud');cyl('Bord du chapeau',(0,0,1.32),.39,.06,'ink');cyl('Chapeau',(0,0,1.45),.28,.22,'gold')
def carton():
 box('Carton',(0,0,.32),(.62,.60,.64),'gold');box('Bande',(0,0,.65),(.12,.6,.03),'cloud',.01)
stats=[]
for n,fn,at in [('bld_bureau_agent_a',bureau,(-6,3,0)),('bld_rack_gpu_a',rack,(-2,3,0)),('bld_hub_distribution_a',hub,(2,3,0)),('bld_bean_bag_a',bean,(6,3,0)),('chr_agent_capsule_a',agent,(-2,-3,0)),('prop_carton_a',carton,(2,-3,0))]:stats.append(export(n,fn,at))
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=True;scene.world.color=(.5,.5,.5)
bpy.ops.object.light_add(type='AREA',location=(0,4,15));light=bpy.context.object;light.data.energy=2600;light.data.size=12
bpy.ops.object.camera_add(location=(14,20,20));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=22;scene.camera=cam
scene.render.resolution_x=1400;scene.render.resolution_y=800;scene.render.resolution_percentage=50;scene.render.image_settings.file_format='PNG';scene.render.filepath=str(P/'apercu_acte1.png');scene.view_settings.view_transform='AgX'
bpy.ops.wm.save_as_mainfile(filepath=str(P/'acte1_collection_v1.blend'));(P/'statistiques.json').write_text(json.dumps(stats,indent=2));bpy.ops.render.render(write_still=True)
