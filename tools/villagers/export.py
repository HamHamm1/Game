# 36k triangles, matte cloth, one GLB.
import struct,json
import sys,os,bpy
w=sys.argv[1]; OUT=os.path.join(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/npc/'),'villager_'+w+'.glb'); bpy.ops.wm.open_mainfile(filepath=os.path.abspath(w+'.blend'))
m=[o for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices)>1000][0]
bpy.context.view_layer.objects.active=m; d=m.modifiers.new('d','DECIMATE'); n=len(m.data.polygons); d.ratio=36000/n
while m.modifiers[0]!=d: bpy.ops.object.modifier_move_up(modifier='d')
bpy.ops.object.modifier_apply(modifier='d'); print('tris',n,len(m.data.polygons),[a.name for a in bpy.data.actions])
for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=m: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=90,export_animations=True)
b=open(OUT,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); m=j['materials'][0]
m.pop('extensions',None); j.pop('extensionsUsed',None); m['pbrMetallicRoughness'].update(metallicFactor=0,roughnessFactor=.88)
m['emissiveFactor']=[.35]*3
q=json.dumps(j,separators=(',',':')).encode(); q+=b' '*(-len(q)%4); r=b[20+l:]
open(OUT,'wb').write(struct.pack('<4sII',b'glTF',2,20+len(q)+len(r))+struct.pack('<I4s',len(q),b'JSON')+q+r)
