# Reshapes and repaints the base into `haruki` (as he is, but for the eyes), `uncle`, `girl`, `granny`, `boy`, `trader`, `teacher` or `wanderer`.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from base import *; import numpy as np, bmesh
from PIL import Image; from scipy.ndimage import gaussian_filter; from scipy.sparse import coo_matrix
from regions import regions
who=sys.argv[1]; b,T,R=regions(); P=b['P']; N=2048
m,a=load(SRC); me=m.data
hb=a.matrix_world@a.data.bones['Head'].head_local; print('head',hb[:],'neck',(a.matrix_world@a.data.bones['neck'].head_local)[:])
# The eyes are drawn by the game (person.gdshader), sharp at any distance: here only closed skin.
from scipy.ndimage import map_coordinates
EC=((-.038,1.5505),(.0256,1.5505)); fr_=(P[...,1]<-.02)&~b['bad']
for (ex,ez),rx,rz in zip(((-.037,1.551),(.026,1.551)),(.015,.018),(.0075,.0075)): R[fr_&(((P[...,0]-ex)/rx)**2+((P[...,2]-ez)/rz)**2<1)]=2
zone=np.zeros((N,N))
for ex,ez in EC: zone=np.maximum(zone,1-np.clip((np.sqrt(((P[...,0]-ex)/.0185)**2+((P[...,2]-ez-.0015)/.0115)**2)-.85)/.25,0,1))
zone*=(P[...,1]<-.02)&(R!=4); lum=T.mean(-1); ok=fr_&(zone==0)&(R==2)&(lum>.45)&(np.abs(P[...,2]-1.545)<.06)
gx=((P[...,0]+.1)*1000); gz=((P[...,2]-1.45)*1000); H=np.zeros((200,200,4)); i_=(np.clip(gz[ok],0,199).astype(int),np.clip(gx[ok],0,199).astype(int))
np.add.at(H,i_,np.c_[T[ok],np.ones(ok.sum())]); H=np.stack([gaussian_filter(H[...,c],7) for c in range(4)],-1); H=H[...,:3]/np.maximum(H[...,3:],1e-6)
q=zone>0; fill=np.stack([map_coordinates(H[...,c],[gz[q],gx[q]],order=1,mode='nearest') for c in range(3)],-1); T=T.copy(); T[q]=T[q]*(1-zone[q][:,None])+fill*zone[q][:,None]
bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-3); 
uvl=bm.loops.layers.uv[0]; bm.verts.ensure_lookup_table(); n=len(bm.verts); reg=np.zeros((n,6))
for v in bm.verts:
    for l in v.link_loops:
        u=l[uvl].uv; reg[v.index,R[min(N-1,max(0,int((1-u[1])*N))),min(N-1,max(0,int(u[0]*N)))]]+=1
ed=np.array([[e.verts[0].index,e.verts[1].index] for e in bm.edges]); bm.to_mesh(me); bm.free()
if me.has_custom_normals:
    bpy.context.view_layer.objects.active=m; m.select_set(True); bpy.ops.mesh.customdata_custom_splitnormals_clear()
for p in me.polygons: p.use_smooth=True
reg/=np.maximum(reg.sum(1,keepdims=True),1)
A=coo_matrix((np.ones(len(ed)*2),(np.r_[ed[:,0],ed[:,1]],np.r_[ed[:,1],ed[:,0]])),shape=(n,n)).tocsr(); deg=np.asarray(A.sum(1)).clip(1)
def smooth(w,k):
    for _ in range(k): w=.5*w+.5*(A@w)/(deg if w.ndim>1 else deg[:,0])
    return w
co=np.empty(n*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)*.01
sm=lambda x,lo,hi: (lambda t:t*t*(3-2*t))(np.clip((x-lo)/(hi-lo),0,1))
g=lambda x,c,s: np.exp(-((x-c)/s)**2)
# A lock of the fringe lay across one eye and was one piece with the face. There the face is made
# like its other side, mirrored: first its shape, then its colours. Above it the hair ends in points.
from mathutils.bvhtree import BVHTree
MX=-.0062; li_=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li_); tr=li_.reshape(-1,3); bvh=BVHTree.FromPolygons(co.tolist(),tr.tolist())
def frontof(x,z): h=bvh.ray_cast((x,-.5,z),(0,1,0))[0]; return h[1] if h else np.nan
def edge_(x): return np.interp(x,[-.070,-.063,-.057,-.050,-.040,-.028,-.016,-.008],[1.536,1.545,1.556,1.5645,1.5685,1.570,1.568,1.569])
x,y,z=co.T; near=np.where((x>-.072)&(x<-.006)&(z>1.535)&(z<1.580)&(y<-.02))[0]; W_=np.zeros(n); W_[near]=(sm(x,-.070,-.061)*(1-sm(x,-.016,-.007))*sm(z,1.535,1.541)*(1-sm(z-edge_(x),-.001,.006)))[near]
for i in near:
    if W_[i]<=0: continue
    f0,f1=frontof(x[i],z[i]),frontof(2*MX-x[i],z[i])
    if f0==f0 and f1==f1: co[i,1]+=W_[i]*(f1+.3*max(0,y[i]-f0)-y[i])
v0,v1,v2=(co[tr[:,k]] for k in range(3)); back_=(np.cross(v1-v0,v2-v0)[:,1]>0)&(W_[tr].min(1)>.35)     # the underside of that lock
bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.where(back_)[0]],context='FACES_ONLY'); bm.to_mesh(me); bm.free(); print('underside',back_.sum())
li_=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li_)
X,Z=P[...,0],P[...,2]; F_=np.zeros((420,420,3)); D_=np.full((420,420),9.); q=(P[...,1]<-.02)&~b['bad']&(np.abs(X)<.1)&(Z>1.48)&(Z<1.68); pz=((Z[q]-1.47)*2000).astype(int); px_=((X[q]+.105)*2000).astype(int); o_=np.argsort(-P[...,1][q]); F_[pz[o_],px_[o_]]=T[q][o_]; D_[pz[o_],px_[o_]]=0
from scipy.ndimage import distance_transform_edt
F_=F_[tuple(distance_transform_edt(D_>1,return_distances=False,return_indices=True))]
ph_=(X+.5*(Z-1.56))/.0105; lock=np.abs((ph_%1)-.62)/np.where((ph_%1)<.62,.62,.38); edge=edge_(X)-.0035+.0075*lock*np.interp(X,[-.057,-.050],[0,1])
isl=fr_&(X<-.009)&(X>-.064)&(Z>1.541)&(Z<1.585); dn_=isl&(Z<edge)&(X>-.0585); up_=isl&(Z>=edge)&(Z<1.580)
up_|=fr_&(((X-.0605)/.010)**2+((Z-1.5525)/.0085)**2<1)&(R!=4)&(P[...,1]>-.062)
hc=np.median(T[(R==4)&(Z>1.6)],axis=0); str_=.9+.5*gaussian_filter(np.random.default_rng(5).random(4000),1.2)[np.clip((X+.45*(Z-1.58)+.1)*9000,0,3999).astype(int)]
new=up_&(R!=4); T[new]=(hc*str_[...,None])[new]; R[up_]=4
T[dn_]=np.stack([map_coordinates(F_[...,c],[(Z[dn_]-1.47)*2000-.5,(2*MX-X[dn_]+.105)*2000-.5],order=1) for c in range(3)],-1)*(1-.18*np.exp(-(edge[dn_]-Z[dn_])/.0035))[:,None]; R[dn_]=2
x,y,z=co.T
u2=np.c_[np.clip((x+.1)/.2,0,1),np.clip((z-1.45)/.2,0,1)]; far=y>-.02; u2[far]=np.where((z[far]>1.60)[:,None],[.5,1.],np.c_[(x[far]>0)*1.,u2[far,1]])     # where on the face: for the shader
me.uv_layers.new(name='face').data.foreach_set('uv',u2[li_].ravel()); me.uv_layers.active_index=0
x,y,z=co.T; w=smooth(reg,4); hair=smooth(w[:,4],3)*sm(z,1.36,1.44); coat=smooth(np.maximum(w[:,0],w[:,3]),6); d=np.zeros_like(co)
head=sm(z,1.42,1.50); arm=sm(np.abs(x),.155,.20)*sm(z,.70,.80)*(1-sm(z,1.36,1.42))
C=np.array([-.004,.012,1.57]); FX=-.006
EY=[(-.037,1.551),(.024,1.551)]
front=sm(-y,.03,.05)
def beardf(x,y,z):
    ax=np.abs(x-FX); top=1.468+.055*sm(ax,.028,.060); mous=g(z,1.499,.006)*(1-sm(ax,.024,.032))
    lips=np.exp(-((z-1.485)/.0075)**2-(ax/.026)**4)
    return np.clip(np.maximum((1-sm(z,top-.004,top+.006))*sm(z,1.436,1.450),mous),0,1)*(1-lips)*sm(-y,-.045,-.02)
if who=='uncle':
    torso=sm(z,.80,.95)*(1-sm(z,1.30,1.42))*(1-arm)
    bell=g(z,1.03,.17)*(1-arm)
    k=1+.10*torso+.17*bell; d[:,0]+=x*(k-1); d[:,1]+=(y-.0)*(k-1)*1.0 - .045*bell*sm(-y,-.02,.08)
    d[:,0]+=np.sign(x)*arm*.035; legs=(1-sm(z,.80,.92))*sm(z,.12,.25); cx=np.sign(x)*.09
    d[:,0]+=(x-cx)*.10*legs+np.sign(x)*.012*legs; d[:,1]+=y*.10*legs
    neck=g(z,1.42,.05)*(np.abs(x)<.09); d[:,0]+=x*.16*neck; d[:,1]+=(y-hb[1])*.10*neck
    jaw=g(z,1.485,.045)*sm(z,1.42,1.45)*(1-hair); d[:,0]+=(x-FX)*.15*jaw
    nose=g(z,1.515,.014)*g(x-FX,0,.02)*front; d[:,0]+=(x-FX)*.18*nose; d[:,1]-=.003*nose
    bd=beardf(x,y,z)*(1-hair)*w[:,2]; nn=np.empty(n*3); me.vertices.foreach_get('normal',nn); nn=nn.reshape(-1,3); d+=nn*(bd*(.006+.005*g(z,1.455,.02)))[:,None]; d[:,2]-=bd*.010*g(z,1.452,.02)
    d[:,0]+=x*.05*head
    hv=co-C; r=np.linalg.norm(hv,axis=1); lim=np.where(z>1.60,.112,.100); over=np.clip(r-lim,0,None)*hair
    d-=hv/np.maximum(r,1e-4)[:,None]*(over*.80)[:,None]
if who in('girl','teacher'):
    up=(1-head)*sm(z,1.05,1.25); d[:,0]+=-x*.12*up*1.0; d[:,1]+=-(y)*.08*up
    waist=g(z,1.06,.09)*(1-arm); d[:,0]+=-x*.10*waist; d[:,1]+=-y*.08*waist
    d[:,0]+=-np.sign(x)*arm*.018*(1-up)
    # wide trousers, softer hem
    pn=smooth(np.maximum(w[:,1],w[:,2]*0),3)*(z<.72); L_=np.sign(x); cx=np.zeros(n); cy=np.zeros(n)
    for sgn in(-1,1):
        q=(L_==sgn)&(z<.7)&(w[:,1]>.5)
        for lo in np.arange(.05,.72,.03):
            r_=q&(z>=lo)&(z<lo+.06); t_=(L_==sgn)&(z>=lo)&(z<lo+.03)
            if r_.any(): cx[t_]=x[r_].mean(); cy[t_]=y[r_].mean()
    rad=np.hypot(x-cx,y-cy)+1e-4; want=.088+.018*sm(-z,-.55,-.12)+.006*np.sin(np.arctan2(y-cy,x-cx)*7+z*3)*sm(-z,-.6,-.2)
    k=pn*sm(-z,-.70,-.42)*np.clip(want-rad,0,None)/rad; d[:,0]+=(x-cx)*k*np.where((x-cx)*L_<0,.55,1); d[:,1]+=(y-cy)*k
    d[:,2]-=pn*sm(-z,-.24,-.13)*.055
    hm=coat*(1-arm)*(1-sm(z,.78,1.0)); d[:,0]+=hm*x*.16; d[:,1]+=hm*y*.18
    ff=(1-hair); jaw=g(z,1.475,.04)*sm(z,1.42,1.45)*ff; d[:,0]-=(x-FX)*.15*jaw
    ck=g(z,1.515,.03)*g(np.abs(x-FX),.055,.03)*ff; d[:,0]-=(x-FX)*.04*ck
    d[:,2]+=.005*g(z,1.452,.018)*front*ff
    nose=g(z,1.515,.016)*g(x-FX,0,.018)*front; d[:,0]-=(x-FX)*.25*nose; d[:,1]+=.004*nose
    for ex,ez in EY:
        q=np.exp(-(((x-ex)/.020)**2+((z-ez)/.013)**2))*front; d[:,0]+=(x-ex)*(.20 if who=='girl' else .10)*q; d[:,2]+=(z-ez)*(.32 if who=='girl' else .12)*q
    lp=np.exp(-((z-1.485)/.012)**2-((x-FX)/.03)**2)*front; d[:,0]-=(x-FX)*.16*lp; d[:,1]-=.0025*lp
    # hair falls down the back, the tuft on top goes
    hv=co-C; r=np.linalg.norm(hv,axis=1); over=np.clip(r-.122,0,None)*hair*(z>1.66); d-=hv/r[:,None]*over[:,None]*.9
    back=smooth((w[:,4]>.5).astype(float),2)*sm(y,-.035,.0)*sm(z,1.40,1.42); low=(1.60-z).clip(0); drop=back*low*2.0; d[:,2]-=drop
    d[:,1]+=back*(sm(low,.0,.12)*.030+sm(low,.08,.2)*.028); d[:,0]+=back*x*sm(low,.02,.14)*.10
def legs_at():           # the middle of the nearer leg, measured slice by slice
    hs=np.arange(.08,.56,.03); best=np.full(n,9.); cx=np.zeros(n); cy=np.zeros(n)
    for sg in(-1,1):
        mid=[]
        for h in hs:
            q=co[(np.abs(z-h)<.02)&(x*sg>.004)]; lo_,hi_=np.percentile(q[:,:2],[3,97],axis=0); mid.append((lo_+hi_)/2)
        mid=np.array(mid); mid[1:-1]=(mid[:-2]+mid[1:-1]*2+mid[2:])/4
        qx=np.interp(z,hs,mid[:,0]); qy=np.interp(z,hs,mid[:,1]); r_=np.hypot(x-qx,y-qy); c=r_<best
        cx[c]=qx[c]; cy[c]=qy[c]; best[c]=r_[c]
    return cx,cy
if who=='teacher':       # a longer face, hair held close
    d[:,2]-=.006*g(z,1.455,.022)*front*ff; d[:,0]-=(x-FX)*.05*g(z,1.505,.03)*ff
    hv=co-C; r=np.linalg.norm(hv,axis=1); top=hair*sm(z,1.60,1.64); d-=hv/np.maximum(r,1e-4)[:,None]*(np.clip(r-.116,0,None)*top*.8)[:,None]
    d[:,0]-=back*x*sm(low,.03,.10)*.42
if who=='trader':
    torso=sm(z,.95,1.1)*(1-sm(z,1.34,1.43))*(1-arm); d[:,0]+=x*.05*torso; d[:,0]+=np.sign(x)*arm*.016
    belly=g(z,1.02,.10)*(1-arm); d[:,1]-=.022*belly*sm(-y,-.02,.08); d[:,0]+=x*.05*belly
    neck=g(z,1.42,.05)*(np.abs(x)<.09); d[:,0]+=x*.10*neck
    ff=1-hair; jaw=g(z,1.470,.030)*sm(z,1.42,1.45)*ff; d[:,0]+=(x-FX)*.13*jaw
    nose=g(z,1.518,.016)*g(x-FX,0,.02)*front; d[:,0]+=(x-FX)*.26*nose; d[:,1]-=.005*nose
    for ex,ez in EY:
        q=np.exp(-(((x-ex)/.022)**2+((z-ez)/.012)**2))*front; d[:,2]-=(z-ez)*.18*q
    lp=np.exp(-((z-1.485)/.011)**2-((x-FX)/.032)**2)*front; d[:,0]+=(x-FX)*.14*lp; d[:,2]+=.006*lp*np.clip(np.abs(x-FX)/.026,0,1)**2
    hv=co-C; r=np.linalg.norm(hv,axis=1); lim=np.where(z>1.60,.106,.098); d-=hv/np.maximum(r,1e-4)[:,None]*(np.clip(r-lim,0,None)*hair*.9)[:,None]     # cropped
if who=='wanderer':
    up=(1-head)*(1-arm)*sm(z,1.0,1.25); d[:,0]-=x*.035*up; d[:,0]-=np.sign(x)*arm*.008
    hm=coat*(1-arm)*(1-sm(z,.78,1.0)); d[:,0]+=hm*x*.12; d[:,1]+=hm*y*.14         # the coat flares
    cx,cy=legs_at(); rad=np.hypot(x-cx,y-cy)+1e-4; calf=(reg[:,5]<.3)*(1-sm(z,.38,.43))*sm(z,.095,.13)      # leg wraps
    want=np.interp(z,[.08,.14,.22,.34,.43],[.040,.041,.050,.062,.066]); k=calf*(want/rad-1)*(rad>want); d[:,0]+=(x-cx)*k; d[:,1]+=(y-cy)*k
    nk=g(z,1.405,.026)*(np.abs(x)<.13)*(1-hair); nv=co-np.array([0,.012,0]); nr=np.hypot(nv[:,0],nv[:,1])+1e-4; d[:,0]+=nv[:,0]/nr*.016*nk; d[:,1]+=nv[:,1]/nr*.016*nk      # a cloth round the neck
    ff=1-hair; jaw=g(z,1.472,.032)*sm(z,1.42,1.45)*ff; d[:,0]-=(x-FX)*.05*jaw
    nose=g(z,1.518,.016)*g(x-FX,0,.018)*front; d[:,0]-=(x-FX)*.12*nose; d[:,1]-=.003*nose
    for ex,ez in EY:       # sleepy
        q=np.exp(-(((x-ex)/.022)**2+((z-ez)/.012)**2))*front; d[:,2]-=(z-ez)*.20*q
    hv=co-C; r=np.linalg.norm(hv,axis=1); back=hair*sm(y,-.01,.03)*(1-sm(z,1.52,1.58)); d[:,2]-=back*.035; d[:,1]+=back*.010         # long at the neck
if who=='granny':
    up=(1-head)*sm(z,1.05,1.25); d[:,0]-=x*.10*up
    bell=g(z,.98,.16)*(1-arm); d[:,0]+=x*.13*bell; d[:,1]+=y*.12*bell
    d[:,0]+=np.sign(x)*arm*.010
    ff=1-hair; jaw=g(z,1.475,.035)*sm(z,1.42,1.45)*ff; d[:,0]-=(x-FX)*.07*jaw
    jowl=g(z,1.478,.02)*g(np.abs(x-FX),.040,.018)*ff*front; d[:,0]+=(x-FX)*.07*jowl; d[:,2]-=.004*jowl
    ck=g(z,1.520,.016)*g(np.abs(x-FX),.042,.020)*ff*front; d[:,1]-=.004*ck
    nose=g(z,1.515,.014)*g(x-FX,0,.018)*front; d[:,0]-=(x-FX)*.06*nose
    for ex,ez in EY:       # eyes narrowed by smiling
        q=np.exp(-(((x-ex)/.022)**2+((z-ez)/.012)**2))*front; d[:,2]-=(z-ez)*.30*q
    lp=np.exp(-((z-1.485)/.011)**2-((x-FX)/.03)**2)*front; d[:,2]+=.010*lp*np.clip(np.abs(x-FX)/.026,0,1)**2; d[:,1]+=.002*lp
    # a cloth over the hair: no locks, one smooth round
    hv=co-C; r=np.linalg.norm(hv,axis=1); top=hair*sm(z,1.555,1.59); d-=hv/np.maximum(r,1e-4)[:,None]*(np.where(r>.110,r-.110,(r-.110)*.35)*top*.94)[:,None]
if who=='boy':
    up=(1-head)*(1-arm)*sm(z,.85,1.2); d[:,0]-=x*.10*up; d[:,0]-=np.sign(x)*arm*.022
    belly=g(z,1.04,.10)*(1-arm); d[:,1]-=.018*belly*sm(-y,-.02,.08)
    cx,cy=legs_at(); rad=np.hypot(x-cx,y-cy)+1e-4; calf=(reg[:,5]<.3)*(1-sm(z,.455,.475))*sm(z,.095,.13)
    an=np.arctan2(y-cy,x-cx); want=np.interp(z,[.08,.14,.22,.34,.47],[.033,.033,.040,.050,.050])*(1+np.interp(z,[.15,.32,.45],[0,.16,0])*np.sin(an)); k=calf*(want/rad-1); d[:,0]+=(x-cx)*k; d[:,1]+=(y-cy)*k
    hem=smooth(np.maximum(w[:,1],0),2)*g(z,.505,.045)*(z>.47); d[:,0]+=(x-cx)*.16*hem; d[:,1]+=(y-cy)*.16*hem
    ff=1-hair; jaw=g(z,1.470,.035)*sm(z,1.42,1.45)*ff; d[:,0]-=(x-FX)*.10*jaw; d[:,2]+=.010*g(z,1.447,.018)*front*ff
    ck=g(z,1.505,.018)*g(np.abs(x-FX),.046,.022)*ff; d[:,0]+=(x-FX)*.12*ck; d[:,1]-=.005*ck*front
    nose=g(z,1.515,.017)*g(x-FX,0,.018)*front; d[:,0]-=(x-FX)*.32*nose; d[:,1]+=.007*nose; d[:,2]+=.003*nose
    for ex,ez in EY:
        q=np.exp(-(((x-ex)/.021)**2+((z-ez)/.014)**2))*front; d[:,0]+=(x-ex)*.26*q; d[:,2]+=(z-ez)*.42*q
    lp=np.exp(-((z-1.485)/.012)**2-((x-FX)/.03)**2)*front; d[:,0]-=(x-FX)*.18*lp
co2=co+smooth(d,2)
if who=='boy':           # a child's head on a child's body (the game makes all of it smaller)
    k=sm(z,1.405,1.47)[:,None]*np.maximum(head,hair)[:,None]; piv=np.array([0,hb[1],1.425]); co2=co2+(co2-piv)*.27*k; co2[:,2]-=.030*k[:,0]
if who in('girl','teacher'):   # whatever was pulled along with the hair is hair
    e0=co[ed[:,0]]-co[ed[:,1]]; bmv=drop; hp=vhair=None
    vu=np.zeros((n,2)); lo=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',lo); uvd=np.empty(len(lo)*2); me.uv_layers[0].data.foreach_get('uv',uvd); uvd=uvd.reshape(-1,2); vu[lo]=uvd
    good=np.where((w[:,4]>.98)&(z>1.56)&(y>.05))[0]; tri=lo.reshape(-1,3)
    mv=np.linalg.norm(co2-co,axis=1); pull=(mv[tri].max(1)-mv[tri].min(1)); mean=mv[tri].mean(1)
    bad=np.where(((pull>.005)|(mean>.010))&(drop[tri].max(1)>.004)&(z[tri].min(1)>1.38)&(y[tri].mean(1)>-.04))[0]; print('refaced',len(bad),len(good))
    src=uvd.reshape(-1,3,2)[np.where(np.isin(tri,good).all(1))[0]]; rg=np.random.default_rng(1)
    uvt=uvd.reshape(-1,3,2); uvt[bad]=src[rg.integers(0,len(src),len(bad))]; me.uv_layers[0].data.foreach_set('uv',uvt.ravel())
_=0; me.vertices.foreach_set('co',(co2*100).ravel()); me.update()
# --- colours
def tint(mask,rgb,contrast=1.0,top=1.55):
    L=T.mean(-1); ref=np.median(L[mask]); q=np.clip((L/ref)**contrast,.25,top)
    return np.clip(np.array(rgb)*q[...,None],0,1)
O=T.copy(); rng=np.random.default_rng(3); X,Y,Z=P[...,0],P[...,1],P[...,2]
S={'haruki':{},
   'uncle':{0:((.40,.27,.17),.9),1:((.20,.21,.17),1),3:((.20,.25,.33),.8),5:((.30,.20,.12),1),4:((.47,.46,.44),.55)},
   'girl':{0:((.60,.30,.31),.8),1:((.25,.20,.24),1),3:((.86,.80,.66),.8),5:((.45,.25,.16),1),4:((.17,.095,.065),.8)},
   'trader':{0:((.40,.15,.11),.85),1:((.21,.20,.19),1),3:((.70,.62,.46),.7),5:((.34,.24,.15),1),4:((.10,.08,.07),.6)},
   'teacher':{0:((.42,.33,.47),.75),1:((.15,.17,.25),1),3:((.66,.52,.24),.8),5:((.26,.17,.14),1),4:((.085,.065,.07),.8)},
   'wanderer':{0:((.17,.33,.31),.85),1:((.20,.18,.17),1),3:((.62,.30,.14),.8),5:((.40,.30,.18),1),4:((.20,.15,.12),.75)},
   'granny':{0:((.62,.60,.56),.7),1:((.27,.24,.27),1),3:((.62,.46,.22),.8),5:((.34,.24,.17),1),4:((.50,.49,.48),.5)},
   'boy':{0:((.60,.43,.20),.75),1:((.19,.25,.33),.9),3:((.62,.20,.15),.8),5:((.42,.27,.16),1),4:((.13,.085,.065),.9)}}[who]
eye=(Y<hb[1]-.035)&(Z>1.555)&(Z<1.592)&(np.abs(X)<.055)   # keep the eyes
for k,(c,p) in S.items():
    mk=(R==k)
    s=gaussian_filter(mk.astype(np.float32),1.0)[...,None]; O=O*(1-s)+tint(R==k,c,p,1.12 if k==4 else 1.55)*s
if who in('uncle','granny','trader'):
    skin=(R==2)[...,None]; O=np.where(skin,np.clip(O*np.array([.90,.84,.78] if who!='trader' else [.86,.77,.69]),0,1),O)
    noise=gaussian_filter(rng.random((N,N)),.8); noise=(noise-noise.min())/np.ptp(noise)
    def line(pts,wd,st):
        global O
        q=np.zeros((N,N))
        for (x0,z0),(x1,z1) in zip(pts[:-1],pts[1:]):
            t=np.clip(((X-x0)*(x1-x0)+(Z-z0)*(z1-z0))/((x1-x0)**2+(z1-z0)**2),0,1); q=np.maximum(q,np.exp(-(((X-x0-t*(x1-x0))**2+(Z-z0-t*(z1-z0))**2)/wd**2)))
        q*=(Y<-.02)*(R==2)*st; O=O*(1-q[...,None]*np.array([.45,.6,.65]))
    for sg in(-1,1) if who!='trader' else():
        f=lambda dx,zz:(FX+sg*dx,zz)
        line([f(.018,1.520),f(.027,1.508),f(.033,1.494)],.0016,.8); line([f(.020,1.538),f(.032,1.535),f(.042,1.539)],.0014,.55); line([f(.022,1.533),f(.033,1.529),f(.044,1.532)],.0014,.35)
        for q in(-.006,0,.006): line([f(.052,1.549+q*.5),f(.061,1.548+q*1.4)],.0010,.5)
    if who!='trader': line([(-.02,1.588),(.0,1.590),(.02,1.588)],.0012,.45); line([(-.012,1.597),(.02,1.598)],.0012,.35)
    beard=beardf(X,Y,Z)*(R==2)*(who=='uncle')
    O=O*(1-.95*beard[...,None])+(np.array([.50,.49,.46])*(.55+.75*noise[...,None]))*.95*beard[...,None]
if who in('girl','teacher'):
    lips=np.exp(-((Z-1.485)/.007)**2-((X-FX)/.024)**4)*(Y<-.03)*(R!=4); O=O*(1-.35*lips[...,None])+np.array([.78,.30,.28])*.35*lips[...,None]
    ch=np.exp(-((Z-1.522)/.012)**2-((np.abs(X-FX)-.042)/.014)**2)*(Y<-.0)*(R==2); O=O*(1-.18*ch[...,None])+np.array([.90,.45,.40])*.18*ch[...,None]
lu=T.mean(-1); lu=np.clip(lu/np.median(lu[R==0]),.45,1.5)[...,None]
if who=='trader':
    for sg in(-1,1):
        line([(FX+sg*.018,1.520),(FX+sg*.028,1.507),(FX+sg*.034,1.492)],.0015,.6)
        for q in(-.004,.004): line([(FX+sg*.053,1.549+q*.5),(FX+sg*.062,1.548+q*1.5)],.0010,.5)
    # a moustache, and a chin not shaved since the last village
    mo=np.clip(g(Z,1.4995-.10*np.abs(X-FX),.0042)*(1-sm(np.abs(X-FX),.024,.031))*1.3,0,1)*(Y<-.03)*(R==2); mo=(mo*(.55+.6*noise))[...,None]
    O=O*(1-mo)+np.array([.10,.08,.07])*mo
    st=beardf(X,Y,Z)*(R==2)*np.clip(noise*1.5-.25,0,1); O=O*(1-.45*st[...,None])+np.array([.16,.15,.15])*.45*st[...,None]
    # a carrier's coat: pale collar, a band of waves at the hem, a round mark on the back
    pale=np.array([.80,.75,.64])*np.clip(lu,.6,1.12)
    def lay(q,c=pale,k=.92):
        global O
        q=gaussian_filter((q&(R==0)).astype(np.float32),1.0)[...,None]*k; O=O*(1-q)+c*q
    body=np.abs(X)<.19; u=np.where(np.abs(Y)>np.abs(X)*.6,X,Y)
    zig=np.abs(((u/.050)%1)-.5)*.044
    lay((np.abs(Z-.865-zig)<.0055)&body); lay((np.abs(Z-.842)<.004)&body)
    rr=np.hypot(X-.0,Z-1.235); back_=Y>.03
    lay(back_&(np.abs(rr-.072)<.0075)); lay(back_&(np.hypot(X,Z-1.235)<.072)&((np.abs(X)+np.abs(Z-1.235))<.050)&((np.abs(X)+np.abs(Z-1.235))>.026)); lay(back_&((np.abs(X)+np.abs(Z-1.235))<.012))
    lay((Z>1.395)&(np.abs(X)<.11)&(Y<.10),np.array([.13,.11,.12])*np.clip(lu,.6,1.3))
    # a twisted cloth round the head
    band=Z-(1.612+.10*np.clip(Y+.06,-.02,.16)*-1); th=np.arctan2(X-C[0],-(Y-C[1]))
    q=gaussian_filter(((np.abs(band)<.0125)&((R==4)|(R==2))).astype(np.float32),1.0)[...,None]; tw=(((th*1.9+band*55)%1)<.30)[...,None]
    O=O*(1-q)+np.where(tw,np.array([.30,.38,.55]),np.array([.86,.84,.78]))*(1-.35*(np.abs(band)/.0125)[...,None]**2)*q
if who=='teacher':
    # arrow feathers on the coat, pleats down the wide trousers
    u=np.where(np.abs(Y)>np.abs(X)*.8,X,Y); col=np.floor(u/.030); fu=np.abs((u/.030)%1-.5)*2; ph=((Z+fu*.016)/.056+.5*(col%2))%1
    arr=gaussian_filter((((ph<.5)&(fu<.90))&(R==0)).astype(np.float32),.8)[...,None]; O=O*(1-.85*arr)+np.array([.76,.71,.74])*np.clip(lu,.5,1.12)*.85*arr
    th=np.arctan2(Y,np.abs(X)-.09); pl=np.exp(-((((th/(2*np.pi)*14)%1)-.5)/.09)**2)*(R==1)*(Z<.80); O=O*(1-.42*pl[...,None])
    inn=gaussian_filter(((R==0)&(Z>1.395)&(np.abs(X)<.085)&(Y<.0)).astype(np.float32),1)[...,None]; O=O*(1-inn)+np.array([.84,.82,.78])*np.clip(lu,.6,1.1)*inn
if who=='wanderer':
    # overlapping waves on the lower coat, thinning out upwards; a gourd-yellow cloth at the neck; bound legs
    u=np.where(np.abs(Y)>np.abs(X)*.8,X,Y); rw=.036; rh=.018; best=np.zeros((N,N)); inkd=np.zeros((N,N),bool)
    row=np.floor(Z/rh)
    for k_ in(0,1):                # the nearer row hides the one above
        rr_=row-k_; c0=(rr_*rh); cu=(np.round(u/rw-.5*(rr_%2))+.5*(rr_%2))*rw; q=np.hypot(u-cu,(Z-c0)); hit=(q<rw*.56)&~inkd
        ring=(np.abs(q-rw*.50)<.0022)|(np.abs(q-rw*.33)<.0018)|(np.abs(q-rw*.16)<.0018); best=np.where(hit,ring,best); inkd|=hit
    fade=np.clip((1.02-Z)/.16,0,1)+np.clip((Z-1.24)/.5,0,0)
    q=gaussian_filter((best*(R==0)*(np.abs(X)<.21)).astype(np.float32),.7)*np.clip(fade,0,1); O=O*(1-.8*q[...,None])+np.array([.72,.76,.66])*np.clip(lu,.55,1.1)*.8*q[...,None]
    nc=gaussian_filter((((Z>1.372+.25*np.clip(Y-.02,0,.1)+.30*(np.abs(X-.004)-.05).clip(-.05,.03)*(Y<0)+.004*np.sin(X*130))&(Z<1.440)&(np.abs(X)<.125)&(R!=4))).astype(np.float32),1.2)[...,None]
    fold=(.95+.05*np.sin(Z*260+X*90+Y*50)+.04*np.sin(X*230-Z*120))[...,None]; O=O*(1-nc)+np.array([.66,.47,.17])*fold*np.clip(lu,.8,1.1)*nc
    lg=gaussian_filter(((Z<.425)&(Z>.07)&(R==1)).astype(np.float32),1.2)[...,None]; l1=T.mean(-1); l1=np.clip(l1/np.median(l1[R==1]),.7,1.25)[...,None]
    th=np.arctan2(Y,np.abs(X)-.09); w_=np.abs(((Z/.030+th/(2*np.pi))%1)-.5); O=O*(1-lg)+np.array([.58,.52,.41])*l1*(1-.42*np.exp(-(w_/.07)**2))[...,None]*lg
if who=='granny':
    for sg in(-1,1):
        line([(FX+sg*.027,1.478),(FX+sg*.031,1.468)],.0013,.25); line([(FX+sg*.040,1.505),(FX+sg*.045,1.492),(FX+sg*.045,1.480)],.0018,.18)
    for i in(-2,-1,1,2): line([(FX+i*.006,1.4945),(FX+i*.007,1.500)],.0008,.35)
    lu=T.mean(-1); lu=np.clip(lu/np.median(lu[R==0]),.45,1.5)[...,None]
    # a quilted indigo waistcoat over pale sleeves; where the arm is, by distance to its bones
    AR=np.zeros((N,N),bool)
    for sd in('Left','Right'):
        q=[np.array((a.matrix_world@a.data.bones[sd+t].head_local)[:]) for t in('Arm','ForeArm','Hand')]
        for p0,p1 in zip(q[:-1],q[1:]):
            t=np.clip(((P-p0)@(p1-p0))/((p1-p0)@(p1-p0)),0.12,1)[...,None]; AR|=np.linalg.norm(P-p0-t*(p1-p0),axis=-1)<.135
    vest=gaussian_filter(((R==0)&~(AR&(np.abs(X)>np.where(X<0,np.where(Y>.03,.135+.035*(Z<1.08),.160),.172)+.016*(Z<1.16)))).astype(np.float32),1.2)[...,None]
    u=np.where(np.abs(Y)>np.abs(X),X,Y); quilt=np.minimum(np.abs(((u+Z)/.034)%1-.5),np.abs(((u-Z)/.034)%1-.5))
    V=np.array([.19,.23,.34])*lu*(1-.28*np.exp(-(quilt/.07)**2))[...,None]; O=O*(1-vest)+V*vest
    sl=((R==0)[...,None]*(1-vest)); st=(np.abs((Z/.026)%1-.5)<.10)[...,None]*sl; O=O*(1-.35*st)+np.array([.36,.38,.46])*lu*.35*st
    inn=gaussian_filter(((R==4)&(Z<1.447)&(Z>1.3)).astype(np.float32),1)[...,None]; O=O*(1-inn)+np.array([.14,.16,.24])*inn
    # the cloth on the head, white spots on faded blue
    cloth=gaussian_filter(((Z>1.606-.50*np.clip(Y+.045,0,.13))&((R==4)|(Z>1.64)|(Y>.03))).astype(np.float32),1.2)[...,None]
    th=np.arctan2(X-C[0],-(Y-C[1])); ph=Z/.024; row=np.floor(ph); du=((th*.11/.026+.5*(row%2))%1-.5)*.026; dv=(ph%1-.5)*.024
    dot=np.clip(1.6-np.hypot(du,dv)/.0035,0,1)[...,None]; soft=np.clip(gaussian_filter(T.mean(-1),6)/.10,.85,1.12)[...,None]
    O=O*(1-cloth)+(np.array([.40,.50,.60])*(1-dot)+np.array([.88,.87,.82])*dot)*soft*cloth
if who=='boy':
    sk=np.median(T[(R==2)&(Z>.9)&(Z<1.45)],axis=0); lu=T.mean(-1); lu=np.clip(lu/np.median(lu[R==1]),.7,1.3)
    leg=gaussian_filter(((Z<.468)&(Z>.05)&(R==1)).astype(np.float32),1.2)[...,None]; O=O*(1-leg)+np.clip(sk*(.93+.07*lu[...,None]),0,1)*leg
    hemc=(np.exp(-((Z-.482)/.006)**2)*(R==1))[...,None]; O=O*(1-.45*hemc)
    st=(np.abs(((Z-1.0)/.085)%1-.5)<.16)*(R==0); O=O*(1-st[...,None]*.9)+np.array([.90,.84,.70])*np.clip(T.mean(-1)/np.median(T.mean(-1)[R==0]),.45,1.12)[...,None]*st[...,None]*.9
    ch=np.exp(-((Z-1.515)/.013)**2-((np.abs(X-FX)-.042)/.015)**2)*(Y<0)*(R==2); O=O*(1-.28*ch[...,None])+np.array([.92,.45,.38])*.28*ch[...,None]
    px_,pz_=X-FX-.043,Z-1.507; c_,s_=np.cos(.45),np.sin(.45); pu,pv=px_*c_+pz_*s_,-px_*s_+pz_*c_      # a plaster on the cheek
    pl=((np.abs(pu)<.0125)&(np.abs(pv)<.0042)&(Y<0)&(R==2)).astype(np.float32); pl=gaussian_filter(pl,.8)[...,None]; O=O*(1-pl)+np.array([.93,.87,.76])*pl
O=np.clip(O,0,1)
if who=='girl':
    br=np.exp(-((Z-1.5755)/.0035)**2)*(np.abs(X-.03)<.03)*(Y<-.04)*(R==4); O=O*(1-.0*br[...,None])
Image.fromarray((O*255).astype(np.uint8)).save(f'{who}.png')
def free_corner(O8,size):    # somewhere in the picture that no face uses
    from scipy.ndimage import uniform_filter
    fr=uniform_filter(b['bad'].astype(np.float32),size+8); fr[:40]=fr[-40:]=0; fr[:,:40]=fr[:,-40:]=0
    cy_,cx_=np.unravel_index(np.argmax(fr),fr.shape); print('free',fr.max(),cx_,cy_); return cx_,cy_
if who=='teacher':        # round spectacles and a ribbon that holds the hair
    from mathutils import Matrix,Vector
    O8=np.asarray(Image.open(f'{who}.png')).copy(); cx_,cy_=free_corner(O8,48); O8[cy_-24:cy_+24,cx_-24:cx_]=(58,44,34); O8[cy_-24:cy_+24,cx_:cx_+24]=(150,46,44); Image.fromarray(O8).save(f'{who}.png')
    bm=bmesh.new(); bm.from_mesh(me); uvl=bm.loops.layers.uv[0]; dl=bm.verts.layers.deform.verify(); hi=m.vertex_groups['Head'].index
    def tube(pts,rad,side,closed=False,seg=6):
        pts=[Vector(p)*100 for p in pts]; k=len(pts); rings=[]
        for i,p in enumerate(pts):
            t=(pts[(i+1)%k]-pts[i-1] if closed else pts[min(i+1,k-1)]-pts[max(i-1,0)]).normalized(); a_=t.cross(Vector((0,0,1)) if abs(t.z)<.9 else Vector((0,1,0))).normalized(); b_=t.cross(a_)
            rings.append([bm.verts.new(p+(a_*math.cos(j*2*math.pi/seg)+b_*math.sin(j*2*math.pi/seg))*rad*100) for j in range(seg)])
        for q in rings:
            for v in q: v[dl][hi]=1
        for i in range(k if closed else k-1):
            for j in range(seg):
                f=bm.faces.new((rings[i][j],rings[i][(j+1)%seg],rings[(i+1)%k][(j+1)%seg],rings[(i+1)%k][j])); f.smooth=True
                for l in f.loops: l[uvl].uv=((cx_+side*12)/N,1-cy_/N)
    import math
    q=co2[(np.abs(co2[:,0]-FX)<.07)&(np.abs(co2[:,2]-1.546)<.02)]; fy=q[:,1].min(); yy=fy-.003; print('face front',fy); cz=1.546; rad=.0215
    lens=[(-.0365,cz),(.0245,cz)]
    for ex,ez in lens: tube([(ex+rad*math.cos(t),yy+.5*abs(ex+rad*math.cos(t)-FX)**2*9,ez+rad*.94*math.sin(t)) for t in np.linspace(0,2*math.pi,22,endpoint=False)],.0014,-1,True)
    tube([(-.0155,yy,cz+.003),(-.006,yy-.002,cz+.007),(.0035,yy,cz+.003)],.0014,-1)
    for sg,ex in((-1,-.0365-rad),(1,.0245+rad)): 
        y0=yy+4.5*abs(ex-FX)**2; q=co2[(hair<.2)&(np.abs(co2[:,2]-cz)<.014)&(np.abs(co2[:,1]+.035)<.02)&(co2[:,0]*sg>0),0]; hx=np.abs(q).max() if len(q) else .07; print('temple',hx); tube([(ex,y0,cz+.004),(sg*(hx+.002),-.045,cz+.005),(sg*(hx-.002),-.005,cz+.003)],.0013,-1)
    bz=1.545; byy=co2[(np.abs(co2[:,0])<.02)&(np.abs(co2[:,2]-bz)<.012),1].max()      # a bow at the back of the head
    for cen,rr,tilt in(((0,byy+.008,bz),(.013,.011,.014),0),((-.040,byy+.006,bz+.006),(.034,.010,.021),.30),((.040,byy+.006,bz+.006),(.034,.010,.021),-.30),((-.020,byy+.005,bz-.046),(.012,.005,.040),.28),((.020,byy+.005,bz-.046),(.012,.005,.040),-.28)):
        rot=Matrix.Translation([c*100 for c in cen])@Matrix.Rotation(tilt,4,'Y')@Matrix.Diagonal([r*100 for r in rr]+[1])
        new=bmesh.ops.create_uvsphere(bm,u_segments=14,v_segments=10,radius=1,matrix=rot)['verts']
        for v in new: v[dl][hi]=1
        for f in {f for v in new for f in v.link_faces}:
            f.smooth=True
            for l in f.loops: l[uvl].uv=((cx_+12)/N,1-cy_/N)
    bm.to_mesh(me); bm.free()
if who=='wanderer':       # a straw hat slung on the back, its cord under the neck cloth
    import math
    from mathutils import Matrix,Vector
    O8=np.asarray(Image.open(f'{who}.png')).copy(); cx_,cy_=free_corner(O8,96); yy,xx=np.mgrid[0:96,0:96]
    q=(.80+.13*np.sin(yy*1.35)+.06*np.sin(xx*1.1+yy*.25)+.04*rng.standard_normal((96,96)))[...,None]*np.array([.70,.55,.31]); q[88:]=np.array([.30,.20,.12]); O8[cy_-48:cy_+48,cx_-48:cx_+48]=np.clip(q*255,0,255); Image.fromarray(O8).save(f'{who}.png')
    bm=bmesh.new(); bm.from_mesh(me); uvl=bm.loops.layers.uv[0]; dl=bm.verts.layers.deform.verify(); hi=m.vertex_groups['Spine'].index
    byy=co2[(np.abs(co2[:,0])<.10)&(np.abs(co2[:,2]-1.26)<.10),1].max(); print('back',byy); SEG=40
    M=Matrix.Translation(Vector((0,byy-.004,1.235))*100)@Matrix.Rotation(math.radians(-90-7),4,'X')@Matrix.Scale(100,4)
    def ring(r,h): 
        q=[bm.verts.new(M@Vector((r*math.cos(i*2*math.pi/SEG),r*math.sin(i*2*math.pi/SEG),h))) for i in range(SEG)]
        for v in q: v[dl][hi]=1
        return q
    prof=[(.006,.088),(.05,.074),(.10,.050),(.15,.025),(.198,.002),(.202,-.002),(.196,-.004),(.10,.040),(.006,.076)]; rs=[ring(*p) for p in prof]
    for a0 in range(len(rs)-1):
        for i in range(SEG):
            f=bm.faces.new((rs[a0][i],rs[a0][(i+1)%SEG],rs[a0+1][(i+1)%SEG],rs[a0+1][i])); f.smooth=True
            for l,(rr,ii) in zip(f.loops,((a0,i),(a0,i+1),(a0+1,i+1),(a0+1,i))):
                t_=abs(ii/SEG*8%2-1); l[uvl].uv=((cx_-44+88*t_)/N,1-(cy_+(43 if a0==4 else -44+80*prof[rr][0]/.202))/N)
    for q in(rs[0],rs[-1]):
        f=bm.faces.new(q if q is rs[-1] else list(reversed(q)))
        for l in f.loops: l[uvl].uv=(cx_/N,1-(cy_+42)/N)
    bmesh.ops.recalc_face_normals(bm,faces=list({f for q in rs for v in q for f in v.link_faces}))
    bm.to_mesh(me); bm.free()
if who=='granny':         # a bun at the nape, in the colour of her own hair
    q=(R==4)&(Z>1.50)&(Z<1.56)&(Y>.02)
    vs=np.median(O[q],axis=0); O8=np.asarray(Image.open(f'{who}.png')).copy()
    # a free corner of the picture for it: strands wound round
    cx_,cy_=free_corner(O8,64)
    yy,xx=np.mgrid[0:64,0:64]; wind=.95+.07*np.sin(yy*.9+2*np.sin(xx*.2))+.05*rng.standard_normal((64,64))
    O8[cy_-32:cy_+32,cx_-32:cx_+32]=np.clip(vs*wind[...,None]*255,0,255); Image.fromarray(O8).save(f'{who}.png')
    bm=bmesh.new(); bm.from_mesh(me); uvl=bm.loops.layers.uv[0]; dl=bm.verts.layers.deform.verify(); hi=m.vertex_groups['Head'].index
    from mathutils import Matrix
    for cen,rr in((( -.002,.098,1.497),(.043,.036,.040)),):
        rot=Matrix.Translation([c*100 for c in cen])@Matrix.Rotation(.5,4,'X')@Matrix.Diagonal([r*100 for r in rr]+[1])
        new=bmesh.ops.create_uvsphere(bm,u_segments=28,v_segments=18,radius=1,matrix=rot)['verts']; inv=rot.inverted()
        for v in new: v[dl][hi]=1
        for f in {f for v in new for f in v.link_faces}:
            f.smooth=True
            for l in f.loops:
                c=inv@l.vert.co; l[uvl].uv=((cx_+(.5+.45*c.x-.5)*58)/N,1-(cy_+(.45*c.z)*58)/N)
    bm.to_mesh(me); bm.free()
im=bpy.data.images.load(os.path.abspath(f'{who}.png'))   # colour and glow: the base lights itself with its own colours
for q in me.materials[0].node_tree.nodes:
    if q.type=='TEX_IMAGE': q.image=im
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f'{who}.blend'))
