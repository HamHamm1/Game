# Position and normal of every texel, so colours can be painted by place on the body.
from base import *; import numpy as np
from PIL import Image
m,a=load(SRC); [i.save_render('tex_texture_0.png') for i in bpy.data.images if i.size[0]]; me=m.data
n=len(me.vertices); co=np.empty(n*3); me.vertices.foreach_get('co',co); M=np.array(m.matrix_world); co=co.reshape(-1,3)@M[:3,:3].T+M[:3,3]
no=np.empty(n*3); me.vertices.foreach_get('normal',no); no=no.reshape(-1,3)
li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li); uv=np.empty(len(li)*2); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
tri=li.reshape(-1,3); tuv=uv.reshape(-1,3,2); N=2048
Q,bad=over_picture(tuv,tri,np.c_[co,no],N); P,K=Q[...,:3],Q[...,3:]
vuv=np.zeros((n,2)); vuv[li]=uv
np.savez('b.npz',P=P,K=K,bad=bad,co=co,no=no,vuv=vuv,tri=tri); print(co.min(0),co.max(0),bad.mean())
