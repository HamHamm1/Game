# Position and normal of every texel, so colours can be painted by place on the body.
from base import *; import numpy as np
from PIL import Image
m,a=load(SRC); [i.save_render('tex_texture_0.png') for i in bpy.data.images if i.size[0]]; me=m.data
n=len(me.vertices); co=np.empty(n*3); me.vertices.foreach_get('co',co); M=np.array(m.matrix_world); co=co.reshape(-1,3)@M[:3,:3].T+M[:3,3]
no=np.empty(n*3); me.vertices.foreach_get('normal',no); no=no.reshape(-1,3)
li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li); uv=np.empty(len(li)*2); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
tri=li.reshape(-1,3); tuv=uv.reshape(-1,3,2); N=2048
P=np.full((N,N,3),np.nan,np.float32); K=np.zeros((N,N,3),np.float32)
px=np.stack([tuv[...,0]*N-.5,(1-tuv[...,1])*N-.5],-1)
for t in range(len(tri)):
    p=px[t]; x0,y0=np.floor(p.min(0)-1).astype(int); x1,y1=np.ceil(p.max(0)+1).astype(int); x0=max(x0,0);y0=max(y0,0);x1=min(x1,N-1);y1=min(y1,N-1)
    if x1<x0 or y1<y0: continue
    X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1)); a_,b_,c_=p; d=(b_[0]-a_[0])*(c_[1]-a_[1])-(c_[0]-a_[0])*(b_[1]-a_[1])
    if abs(d)<1e-9: continue
    u=((X-a_[0])*(c_[1]-a_[1])-(c_[0]-a_[0])*(Y-a_[1]))/d; v=((b_[0]-a_[0])*(Y-a_[1])-(X-a_[0])*(b_[1]-a_[1]))/d
    k=(u>=-.02)&(v>=-.02)&(u+v<=1.02)
    if k.any():
        w=np.stack([1-u-v,u,v],-1)[k]; P[Y[k],X[k]]=w@co[tri[t]]; K[Y[k],X[k]]=w@no[tri[t]]
from scipy.ndimage import distance_transform_edt
bad=np.isnan(P[...,0]); ix=distance_transform_edt(bad,return_distances=False,return_indices=True); P=P[tuple(ix)]; K=K[tuple(ix)]
vuv=np.zeros((n,2)); vuv[li]=uv
np.savez('b.npz',P=P,K=K,bad=bad,co=co,no=no,vuv=vuv,tri=tri); print(co.min(0),co.max(0),bad.mean())
