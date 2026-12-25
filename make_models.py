# 3D modelleri üretir: python3 make_models.py
import numpy as np, json
V=lambda *a: np.array(a,float)
def sph(c,r): return (lambda p: np.linalg.norm(p-c,axis=-1)-r, np.array(c)-r, np.array(c)+r)
def ell(c,r):
    c,r=V(*c),V(*r)
    def f(p):
        k0=np.linalg.norm((p-c)/r,axis=-1); k1=np.linalg.norm((p-c)/r**2,axis=-1)
        return k0*(k0-1)/np.maximum(k1,1e-6)
    return (f,c-r,c+r)
def cone(a,b,ra,rb):
    a,b=V(*a),V(*b)
    def f(p):
        ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1)
        return np.linalg.norm(p-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
    m=max(ra,rb); return (f,np.minimum(a,b)-m,np.maximum(a,b)+m)
def rbox(c,h,r):
    c,h=V(*c),V(*h)
    def f(p):
        q=np.abs(p-c)-h+r
        return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
    return (f,c-h,c+h)
def torus(c,R,r,axis=1):
    c=V(*c)
    def f(p):
        q=p-c; o=[i for i in range(3) if i!=axis]
        x=np.sqrt(q[...,o[0]]**2+q[...,o[1]]**2)-R
        return np.sqrt(x*x+q[...,axis]**2)-r
    e=R+r; return (f,c-e,c+e)

def mesh(prims,k=0.04,res=0.022,cut=None):
    lo=np.min([p[1] for p in prims],0)-res*3; hi=np.max([p[2] for p in prims],0)+res*3
    ax=[np.arange(lo[i],hi[i]+res,res) for i in range(3)]
    P=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    def F(p):
        d=None
        for f,_,_ in prims:
            e=f(p)
            if d is None: d=e
            else:
                h=np.clip(.5+.5*(e-d)/k,0,1); d=e+(d-e)*h-k*h*(1-h)
        if cut: d=np.maximum(d,cut(p))
        return d
    D=F(P); S=D<0; n=np.array(D.shape)
    acc=np.zeros(tuple(n-1)+(3,)); cnt=np.zeros(tuple(n-1))
    crossings=[]
    for a in range(3):
        s0=[slice(None)]*3; s1=[slice(None)]*3; s0[a]=slice(0,-1); s1[a]=slice(1,None)
        d0,d1=D[tuple(s0)],D[tuple(s1)]
        ch=S[tuple(s0)]!=S[tuple(s1)]
        idx=np.argwhere(ch)
        t=d0[ch]/(d0[ch]-d1[ch])
        pt=lo+idx*res; pt[:,a]+=t*res
        o=[i for i in range(3) if i!=a]
        cells=[]
        for du,dv in ((0,0),(1,0),(1,1),(0,1)):
            c=idx.copy(); c[:,o[0]]-=du; c[:,o[1]]-=dv; cells.append(c)
        ok=np.all([np.all((c>=0)&(c<n-1),1) for c in cells],0)
        for c in cells:
            np.add.at(acc,tuple(c[ok].T),pt[ok]); np.add.at(cnt,tuple(c[ok].T),1)
        crossings.append(([c[ok] for c in cells],S[tuple(s0)][ch][ok]))
    used=cnt>0; ids=-np.ones(cnt.shape,int); ids[used]=np.arange(used.sum())
    verts=acc[used]/cnt[used][:,None]
    e=res*.3
    nrm=np.stack([F(verts+d)-F(verts-d) for d in np.eye(3)*e],-1)
    nrm/=np.maximum(np.linalg.norm(nrm,axis=1,keepdims=True),1e-9)
    tris=[]
    for cells,inside in crossings:
        q=np.stack([ids[tuple(c.T)] for c in cells],1)
        for tri in ((0,1,2),(0,2,3)):
            tris.append(q[:,tri])
    T=np.concatenate(tris)
    fn=np.cross(verts[T[:,1]]-verts[T[:,0]],verts[T[:,2]]-verts[T[:,0]])
    # Godot: ön yüz saat yönünde -> geometrik normal içeri bakmalı
    flip=np.einsum('ij,ij->i',fn,nrm[T].sum(1))>0
    T[flip]=T[flip][:,[0,2,1]]
    return verts.astype('<f4'),nrm.astype('<f4'),T.astype('<i4')


Q=1.7
def rgb(h): return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)])
L=V(-.45,.75,.5); L/=np.linalg.norm(L)
EYE=V(0,4,5.4)
def sm(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def shade(v,n,color,glow):
    base=rgb(color); d=n@L
    lit=sm(-.12,.08,d)*.7+sm(.55,.7,d)*.3
    c=base*V(.55,.45,.78)+(base*1.04-base*V(.55,.45,.78))*lit[:,None]
    view=EYE-v; view/=np.linalg.norm(view,axis=1,keepdims=True)
    rim=(1-np.clip((n*view).sum(1),0,1))**3
    c=c+rim[:,None]*V(1,.55,.45)*.5
    refl=2*(n@L)[:,None]*n-L
    c=c+(np.clip((refl*view).sum(1),0,1)**40*.25)[:,None]
    g=min(glow,1)
    return np.clip(c*(1-g)+base*1.25*g,0,1)
def split(v,col,t,flag):
    out=[]
    for i in range(0,len(t),20000):
        u,inv=np.unique(t[i:i+20000],return_inverse=True)
        out.append((flag,v[u],col[u],inv.reshape(-1,3)))
    return out
def rgba(c,a=1.0):
    return np.c_[c, np.full(len(c),a) if np.isscalar(a) else a]
def write(name,chunks):
    with open(f'Assets/{name}.bin','wb') as f:
        f.write(np.int32(len(chunks)).tobytes())
        for flag,v,col,t in chunks:
            f.write(np.uint8(flag).tobytes()); f.write(np.array([len(v),t.size],'<i4').tobytes())
            rec=np.zeros(len(v),dtype=[('p','<f4',3),('c','u1',4)])
            rec['p']=v; rec['c']=(col*255).astype(np.uint8)
            f.write(rec.tobytes()); f.write(t.astype('<u2').tobytes())
def save(name,parts,extra=()):
    chunks=[]
    for color,prims,*opt in parts:
        o=opt[0] if opt else {}
        v,n,t=mesh(prims,o.get('k',0.04),o.get('res',0.022)*Q,o.get('cut'))
        v=v.astype(float); n=n.astype(float)
        chunks+=split(v,rgba(shade(v,n,color,o.get('glow',0))),t,0)
        if o.get('line',True):
            chunks+=split(v+n*.016,rgba(np.tile(V(.09,.04,.17),(len(v),1))),t,1)
    write(name,chunks+list(extra))
def helmet():
    v,n,t=mesh([sph((0,1.83,0),.56)],res=.05); v=v.astype(float); n=n.astype(float)
    view=EYE-v; view/=np.linalg.norm(view,axis=1,keepdims=True)
    f=(1-np.abs((n*view).sum(1)))**2.2
    sp=sm(.95,.99,n@(V(-.5,.65,.57)/np.linalg.norm(V(-.5,.65,.57))))
    col=V(.65,.95,1)+(1-V(.65,.95,1))*sp[:,None]
    a=np.clip(.04+f*.75+sp*.85,0,1)
    # MonoGame önceden çarpılmış alfa kullanır
    return split(v,rgba(col*a[:,None],a),t,2)
WHITE,CORAL,NAVY,SKIN,HAIR,GOLD,CYAN,DARK='f4f1fa','ff6b4a','2b3470','ffc59b','17c3c9','ffc23d','5ff6ff','1c1b33'

def hero(name,run):
    hipL,hipR=(-.17,.72,0),(.17,.72,0)
    s,c=np.sin(run),np.cos(run)
    def leg(x,s,c):
        lift=max(c,0)
        return (x,.45+.04*lift,-.2*s), (x*1.1,.17+.34*lift+.05*max(-s,0),-.3*s+.3*lift)
    kl,fl=leg(-.19,s,c); kr,fr=leg(.19,-s,-c)
    el,hl=(-.56,.99,.2*s),(-.54,.9+.22*max(-s,0),.4*s)
    er,hr=(.56,.99,-.2*s),(.54,.9+.22*max(s,0),-.4*s)
    sL,sR=(-.33,1.17,0),(.33,1.17,0)
    boot=lambda f: [ell((f[0],f[1]-.04,f[2]-.05),(.16,.14,.22))]
    sole=lambda f: [ell((f[0],f[1]-.15,f[2]-.05),(.17,.06,.23))]
    parts=[
     (WHITE,[ell((0,1.02,0),(.34,.36,.27)),ell((0,.77,0),(.28,.18,.23)),
             cone(hipL,kl,.17,.14),cone(kl,fl,.14,.12),cone(hipR,kr,.17,.14),cone(kr,fr,.14,.12),
             cone(sL,el,.15,.12),cone(el,hl,.12,.11),cone(sR,er,.15,.12),cone(er,hr,.12,.11)]),
     (CORAL,boot(fl)+boot(fr)+[sph(hl,.14),sph(hr,.14)],{'k':.02}),
     (DARK,sole(fl)+sole(fr)),
     (CORAL,[sph(sL,.175),sph(sR,.175)]),
     (NAVY,[torus((0,.8,0),.27,.055),torus(tuple((np.array(kl))),.135,.03),torus(tuple(np.array(kr)),.135,.03)],{'k':.01}),
     (GOLD,[torus((0,1.33,0),.27,.07)]),
     # sırt roketi
     (NAVY,[rbox((0,1.03,.31),(.25,.27,.13),.11)],{'k':.02}),
     (CORAL,[cone((-.2,.92,.4),(-.2,1.2,.4),.11,.11),cone((.2,.92,.4),(.2,1.2,.4),.11,.11)],{'k':.01}),
     (GOLD,[cone((-.2,.84,.4),(-.2,.76,.4),.07,.1),cone((.2,.84,.4),(.2,.76,.4),.07,.1)],{'k':.01}),
     (CYAN,[ell((0,1.05,.45),(.06,.13,.03))],{'glow':1.6,'res':.012,'line':False}),
     # kafa
     (SKIN,[ell((0,1.76,-.01),(.37,.36,.35)),sph((-.36,1.74,0),.075),sph((.36,1.74,0),.075),sph((0,1.69,-.37),.04)],{'res':.018}),
     (HAIR,[ell((0,1.89,.06),(.41,.32,.37)),ell((0,1.74,.14),(.37,.3,.29)),
            cone((-.1,2.05,-.2),(.2,2.2,-.34),.14,.02),cone((-.22,2.0,-.2),(-.36,2.03,-.38),.11,.02),
            cone((.06,2.12,0),(.18,2.33,.08),.13,.01),cone((-.16,2.08,.08),(-.3,2.24,.2),.12,.01),
            cone((-.2,1.66,.3),(-.3,1.48,.34),.11,.02),cone((.04,1.62,.33),(.02,1.45,.4),.12,.02),cone((.22,1.67,.29),(.32,1.5,.33),.1,.02)],
      {'res':.018,'cut':lambda p: -np.maximum.reduce([p[...,2]+.19,np.abs(p[...,0])-.36,p[...,1]-1.93])}),
     (NAVY,[torus((0,1.94,.03),.39,.028)],{'res':.012}),
     (GOLD,[torus((-.15,2.02,-.34),.11,.035,axis=2),torus((.15,2.02,-.34),.11,.035,axis=2)],{'res':.012}),
     (CORAL,[ell((-.15,2.02,-.34),(.09,.09,.035)),ell((.15,2.02,-.34),(.09,.09,.035))],{'res':.01,'line':False}),
     ('ffffff',[ell((-.135,1.77,-.32),(.085,.1,.045)),ell((.135,1.77,-.32),(.085,.1,.045))],{'res':.009,'k':.005,'line':False}),
     ('1a8f9c',[ell((-.128,1.765,-.36),(.055,.07,.022)),ell((.128,1.765,-.36),(.055,.07,.022))],{'res':.007,'k':.003,'line':False}),
     (DARK,[ell((-.126,1.765,-.377),(.03,.042,.014)),ell((.126,1.765,-.377),(.03,.042,.014)),
            cone((-.22,1.895,-.32),(-.07,1.91,-.355),.018,.018),cone((.07,1.91,-.355),(.22,1.895,-.32),.018,.018),
            cone((-.085,1.6,-.335),(0,1.575,-.35),.014,.014),cone((0,1.575,-.35),(.085,1.6,-.335),.014,.014)],{'res':.006,'k':.003,'line':False}),
     ('ffffff',[sph((-.108,1.79,-.388),.014),sph((.148,1.79,-.388),.014)],{'res':.005,'k':.001,'line':False,'glow':.6}),
    ]
    save(name,parts,helmet())


for i in range(4): hero(f'hero{i}', i*np.pi/2)
# sahne nesneleri
save('mush',[('f3dcc0',[cone((0,0,0),(.15,1.4,0),.34,.2),cone((.15,1.4,0),(0,2.4,0),.2,.22)],{'res':.07,'k':.15}),
   ('ff5d8f',[ell((0,2.55,0),(1.35,.8,1.35))],{'res':.06,'cut':lambda p: 2.4-p[...,1]}),
   ('ffe9a8',[sph((-.7,3.05,.55),.2),sph((.5,3.2,.55),.17),sph((.95,2.8,-.3),.18),sph((-.3,3.3,-.35),.2),sph((.15,2.85,1.15),.2)],{'res':.04,'glow':.5,'line':False})])
save('tram',[('f6f3ff',[rbox((0,.85,0),(.95,.68,3.2),.55)],{'res':.06}),
   ('ff6b4a',[rbox((0,.55,0),(.99,.12,3.0),.1)],{'res':.035,'line':False}),
   ('2b3470',[rbox((0,1.02,0),(.97,.24,2.7),.16),rbox((0,1.05,3.17),(.66,.28,.06),.05)],{'res':.035,'k':.01,'line':False}),
   ('5ff6ff',[torus((-.55,.14,2.0),.28,.09),torus((.55,.14,2.0),.28,.09),torus((-.55,.14,-2.0),.28,.09),torus((.55,.14,-2.0),.28,.09)],{'res':.03,'glow':1.5,'line':False}),
   ('ffc23d',[sph((-.55,.55,3.16),.13),sph((.55,.55,3.16),.13)],{'res':.02,'glow':1.5,'line':False})])
save('rock',[('8a6fd6',[sph((0,.55,0),.6),sph((-.45,.35,.15),.4),sph((.45,.4,-.1),.45),sph((.1,.95,0),.35)],{'res':.04,'k':.08,
   'cut':lambda p: -np.minimum.reduce([np.linalg.norm(p-V(*c),axis=-1)-r for c,r in (((.25,.85,.55),.2),((-.45,.6,.5),.14),((.55,.35,.4),.13),((-.1,.3,.65),.12))])})])

def box(c,h,r=.03): return rbox(c,h,r)
def cube(c,h,color):
    c,h=V(*c),V(*h); out=[]
    for ax in range(3):
        for sg in (-1,1):
            u,w=(ax+1)%3,(ax+2)%3
            n=np.zeros(3); n[ax]=sg
            v=np.array([c+h*(n+np.eye(3)[u]*i+np.eye(3)[w]*j) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))])
            t=np.array([[0,1,2],[0,2,3]])
            if np.cross(v[1]-v[0],v[2]-v[0])@n>0: t=t[:,[0,2,1]]
            out+=split(v,rgba(np.tile(rgb(color)*(1 if ax==1 else .7),(4,1))),t,0)
    return out
def road(name,main):
    ch=cube((0,-.25,0),(3.6,.25,1.5),main)
    for x in (-1.15,1.15): ch+=cube((x,.02,0),(.045,.02,.8),'5ff6ff')
    for x in (-3.75,3.75): ch+=cube((x,.05,0),(.17,.15,1.45),'ff6b4a' if name=='road0' else 'ffc23d')
    write(name,ch)
road('road0','3a2f7d'); road('road1','4a3c99')
save('star',[('ffd23f',[cone((0,-.26,0),(0,0,0),.01,.22),cone((0,0,0),(0,.26,0),.22,.01)],{'res':.022,'k':.01,'glow':.55}),
   ('5ff6ff',[torus((0,0,0),.33,.02,axis=2)],{'res':.012,'glow':1,'line':False})])
def shard(c,h,r,color): return (color,[cone(c,(c[0]+h[0],c[1]+h[1],c[2]+h[2]),r,.03)],{'res':.03,'glow':.3})
save('spikes',[shard((0,0,0),(0,1.5,0),.34,'ff5d8f'),shard((-.45,0,.1),(-.35,.9,0),.24,'b77bff'),shard((.45,0,.05),(.3,1.0,0),.26,'35e0c8')])
save('planet',[('ffb27a',[sph((0,0,0),11)],{'res':.45,'line':False}),('ffe3b0',[torus((0,0,0),16.5,1.0)],{'res':.3,'glow':.4,'line':False})])
save('arch',[('f6f3ff',[torus((0,.4,0),5.0,.27,axis=2)],{'res':.07}),('5ff6ff',[torus((0,.4,0),4.55,.09,axis=2)],{'res':.045,'glow':1,'line':False})])
