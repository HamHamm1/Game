import bpy,os
NPC=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/assets/npc/')
SRC=NPC+'../../../originals/npc/villager_walk_fixed.glb'     # the owner's villager, the base of every body
def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=p)
    return [o for o in bpy.data.objects if o.type=='MESH' and o.data.shape_keys is None and len(o.data.vertices)>1000][0],[o for o in bpy.data.objects if o.type=='ARMATURE'][0]

def over_picture(tuv,tri,val,N):     # values of the vertices laid out like the texture; True where no face is
    import numpy as np; from scipy.ndimage import distance_transform_edt
    P=np.full((N,N,val.shape[1]),np.nan,np.float32); px=np.stack([tuv[...,0]*N-.5,(1-tuv[...,1])*N-.5],-1)
    for t in range(len(tri)):
        p=px[t]; x0,y0=np.maximum(np.floor(p.min(0)-1).astype(int),0); x1,y1=np.minimum(np.ceil(p.max(0)+1).astype(int),N-1)
        if x1<x0 or y1<y0: continue
        X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); a_,b_,c_=p; d=(b_[0]-a_[0])*(c_[1]-a_[1])-(c_[0]-a_[0])*(b_[1]-a_[1])
        if abs(d)<1e-9: continue
        u=((X-a_[0])*(c_[1]-a_[1])-(c_[0]-a_[0])*(Y-a_[1]))/d; v=((b_[0]-a_[0])*(Y-a_[1])-(X-a_[0])*(b_[1]-a_[1]))/d
        k=(u>=-.02)&(v>=-.02)&(u+v<=1.02)
        if k.any(): P[Y[k],X[k]]=np.stack([1-u-v,u,v],-1)[k]@val[tri[t]]
    bad=np.isnan(P[...,0]); ix=distance_transform_edt(bad,return_distances=False,return_indices=True); return P[tuple(ix)],bad
