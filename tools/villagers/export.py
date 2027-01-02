# 36k triangles, matte cloth, one GLB.
import struct,json
import sys,os,bpy
w=sys.argv[1]; OUT=os.path.join(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/npc/'),'villager_'+w+'.glb'); bpy.ops.wm.open_mainfile(filepath=os.path.abspath(w+'.blend'))
m=[o for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices)>1000][0]
bpy.context.view_layer.objects.active=m
import bmesh
bm=bmesh.new(); bm.from_mesh(m.data); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3]); bm.to_mesh(m.data); bm.free(); n=len(m.data.polygons)
# The face keeps three times as many as the rest.
import numpy as np
co=np.empty(len(m.data.vertices)*3); m.data.vertices.foreach_get('co',co); co=co.reshape(-1,3)*.01; li=np.empty(n*3,int); m.data.polygons.foreach_get('vertices',li)
c=co[li.reshape(-1,3)].mean(1); face=(c[:,1]<-.02)&(c[:,2]>1.43)&(c[:,2]<1.66)&(np.abs(c[:,0])<.09); F=min(face.sum(),9000); m.data.vertices.foreach_set('select',np.zeros(len(co),bool)); m.data.edges.foreach_set('select',np.zeros(len(m.data.edges),bool))
for part,want in((~face,36000-F),(face,F)):
    c=np.empty(len(m.data.vertices)*3); m.data.vertices.foreach_get('co',c); c=c.reshape(-1,3)*.01; li=np.empty(len(m.data.polygons)*3,int); m.data.polygons.foreach_get('vertices',li); c=c[li.reshape(-1,3)].mean(1)
    sel=(c[:,1]<-.02)&(c[:,2]>1.43)&(c[:,2]<1.66)&(np.abs(c[:,0])<.09); sel=sel if part is face else ~sel
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
    m.data.polygons.foreach_set('select',sel); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.decimate(ratio=min(1,want/sel.sum())); bpy.ops.object.mode_set(mode='OBJECT')
print('tris',n,len(m.data.polygons),[a.name for a in bpy.data.actions])
for o in list(bpy.data.objects):
    if o.type=='MESH' and o!=m: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=90,export_animations=True)
b=open(OUT,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); m=j['materials'][0]
m.pop('extensions',None); j.pop('extensionsUsed',None); m['pbrMetallicRoughness'].update(metallicFactor=0,roughnessFactor=.88)
m['emissiveFactor']=[.35]*3
q=json.dumps(j,separators=(',',':')).encode(); q+=b' '*(-len(q)%4); r=b[20+l:]
open(OUT,'wb').write(struct.pack('<4sII',b'glTF',2,20+len(q)+len(r))+struct.pack('<I4s',len(q),b'JSON')+q+r)
