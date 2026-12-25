# Reshapes and repaints the base into `uncle` or `girl`.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from base import *; import numpy as np, bmesh
from PIL import Image; from scipy.ndimage import gaussian_filter; from scipy.sparse import coo_matrix
from regions import regions
who=sys.argv[1]; b,T,R=regions(); P=b['P']; N=2048
m,a=load(SRC); me=m.data
hb=a.matrix_world@a.data.bones['Head'].head_local; print('head',hb[:],'neck',(a.matrix_world@a.data.bones['neck'].head_local)[:])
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
if who=='girl':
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
        q=np.exp(-(((x-ex)/.020)**2+((z-ez)/.013)**2))*front; d[:,0]+=(x-ex)*.20*q; d[:,2]+=(z-ez)*.32*q
    lp=np.exp(-((z-1.485)/.012)**2-((x-FX)/.03)**2)*front; d[:,0]-=(x-FX)*.16*lp; d[:,1]-=.0025*lp
    # hair falls down the back, the tuft on top goes
    hv=co-C; r=np.linalg.norm(hv,axis=1); over=np.clip(r-.122,0,None)*hair*(z>1.66); d-=hv/r[:,None]*over[:,None]*.9
    back=smooth((w[:,4]>.5).astype(float),2)*sm(y,-.035,.0)*sm(z,1.40,1.42); low=(1.60-z).clip(0); drop=back*low*2.0; d[:,2]-=drop
    d[:,1]+=back*(sm(low,.0,.12)*.030+sm(low,.08,.2)*.028); d[:,0]+=back*x*sm(low,.02,.14)*.10
co2=co+smooth(d,2)
if who=='girl':   # whatever was pulled along with the hair is hair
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
S={'uncle':{0:((.40,.27,.17),.9),1:((.20,.21,.17),1),3:((.20,.25,.33),.8),5:((.30,.20,.12),1),4:((.47,.46,.44),.55)},
   'girl':{0:((.60,.30,.31),.8),1:((.25,.20,.24),1),3:((.86,.80,.66),.8),5:((.45,.25,.16),1),4:((.17,.095,.065),.8)}}[who]
eye=(Y<hb[1]-.035)&(Z>1.555)&(Z<1.592)&(np.abs(X)<.055)   # keep the eyes
for k,(c,p) in S.items():
    mk=(R==k)
    if k==4: mk&=~((Y<-.03)&(((X+.037)/.015)**2+((Z-1.551)/.0075)**2<1.0)|(Y<-.03)&(((X-.026)/.018)**2+((Z-1.551)/.0075)**2<1.0))
    s=gaussian_filter(mk.astype(np.float32),1.0)[...,None]; O=O*(1-s)+tint(R==k,c,p,1.12 if k==4 else 1.55)*s
if who=='uncle':
    skin=(R==2)[...,None]; O=np.where(skin,np.clip(O*np.array([.90,.84,.78]),0,1),O)
    noise=gaussian_filter(rng.random((N,N)),.8); noise=(noise-noise.min())/np.ptp(noise)
    def line(pts,wd,st):
        global O
        q=np.zeros((N,N))
        for (x0,z0),(x1,z1) in zip(pts[:-1],pts[1:]):
            t=np.clip(((X-x0)*(x1-x0)+(Z-z0)*(z1-z0))/((x1-x0)**2+(z1-z0)**2),0,1); q=np.maximum(q,np.exp(-(((X-x0-t*(x1-x0))**2+(Z-z0-t*(z1-z0))**2)/wd**2)))
        q*=(Y<-.02)*(R==2)*st; O=O*(1-q[...,None]*np.array([.45,.6,.65]))
    for sg in(-1,1):
        f=lambda dx,zz:(FX+sg*dx,zz)
        line([f(.018,1.520),f(.027,1.508),f(.033,1.494)],.0016,.8); line([f(.020,1.538),f(.032,1.535),f(.042,1.539)],.0014,.55); line([f(.022,1.533),f(.033,1.529),f(.044,1.532)],.0014,.35)
        for q in(-.006,0,.006): line([f(.052,1.549+q*.5),f(.061,1.548+q*1.4)],.0010,.5)
    line([(-.02,1.588),(.0,1.590),(.02,1.588)],.0012,.45); line([(-.012,1.597),(.02,1.598)],.0012,.35)
    beard=beardf(X,Y,Z)*(R==2)
    O=O*(1-.95*beard[...,None])+(np.array([.50,.49,.46])*(.55+.75*noise[...,None]))*.95*beard[...,None]
if who=='girl':
    lips=np.exp(-((Z-1.485)/.007)**2-((X-FX)/.024)**4)*(Y<-.03)*(R!=4); O=O*(1-.35*lips[...,None])+np.array([.78,.30,.28])*.35*lips[...,None]
    ch=np.exp(-((Z-1.522)/.012)**2-((np.abs(X-FX)-.042)/.014)**2)*(Y<-.0)*(R==2); O=O*(1-.18*ch[...,None])+np.array([.90,.45,.40])*.18*ch[...,None]
O=np.clip(O,0,1)
if who=='girl':
    br=np.exp(-((Z-1.5755)/.0035)**2)*(np.abs(X-.03)<.03)*(Y<-.04)*(R==4); O=O*(1-.0*br[...,None])
Image.fromarray((O*255).astype(np.uint8)).save(f'{who}.png')
im=bpy.data.images.load(os.path.abspath(f'{who}.png'))   # colour and glow: the base lights itself with its own colours
for q in me.materials[0].node_tree.nodes:
    if q.type=='TEX_IMAGE': q.image=im
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(f'{who}.blend'))
