# The six pictures of the female shorts (2026-12-23): the owner's cloth re-laid into the layout of shorts_layout.npz, plain
# and with the glutes painted (bright = worked, dim = helping), about 10 s.
#   shorts_bake.py OUT [mix .85] [jpeg quality 88]       -> OUT/FemaleStretchShorts*_basecolor.jpg
# The glute zones are the garment's own ST_GluteMask_L/R (made in the .blend from the muscles under the cloth).
# shorts_unwrap.py made the layout; a new garment mesh needs both again.
import os, sys
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); from pictures import rd,wr
OUT=sys.argv[1]; A_MIX=float(sys.argv[2]) if len(sys.argv)>2 else .85; Q=int(sys.argv[3]) if len(sys.argv)>3 else 88
Z=np.load(HERE+'/shorts_layout.npz'); N=2048; SRC=rd(HERE+'/../../../SourceExports/stretch-1223/textures/athletic+shorts+3d+model_basecolor.jpg').astype(np.float32)/255; S=SRC.shape[0]
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4); srgb=lambda x:np.where(x<=.0031308,12.92*x,1.055*np.clip(x,0,None)**(1/2.4)-.055)
def tris(pt):
    st=np.r_[0,np.cumsum(pt)[:-1]]; return np.vstack([np.c_[st[f],st[f]+k-2,st[f]+k-1] for k in range(3,pt.max()+1) for f in [np.where(pt>=k)[0]]])
def islands(lv,uv,pt):
    _,ix=np.unique(np.c_[lv,np.round(uv*1e5).astype(np.int64)],axis=0,return_inverse=True); ix=ix.ravel(); f=np.repeat(np.arange(len(pt)),pt); lab=np.arange(len(pt))
    for _ in range(500):
        m=np.full(ix.max()+1,len(pt)); np.minimum.at(m,ix,lab[f]); l2=np.full(len(pt),len(pt)); np.minimum.at(l2,f,m[ix])
        if (l2==lab).all(): break
        lab=l2
    return lab
U=np.zeros((N,N,2),np.float32); TINY=np.zeros((N,N),bool); ML=np.zeros((N,N),np.float32); MR=ML.copy(); best=np.full((N,N),-9.,np.float32)
for nm in ('MUSQ_Shorts_Liner','MUSQ_Shorts'):
    new,old,lv,pt=[Z[nm+k] for k in ('_new','_old','_lv','_pt')]; L,R=Z[nm+'_L'],Z[nm+'_R']; T=tris(pt); P=np.c_[new[:,0]*N-.5,(1-new[:,1])*N-.5]; lab=islands(lv,new,pt); cn=np.bincount(lab,minlength=len(pt)); tiny=np.repeat(cn[lab]<10,pt)
    for t in T:
        a,b,d=P[t]; lo=np.floor(P[t].min(0)).astype(int)-1; hi=np.ceil(P[t].max(0)).astype(int)+2; D=(b[0]-a[0])*(d[1]-a[1])-(d[0]-a[0])*(b[1]-a[1])
        if abs(D)<1e-7: D=1e-7
        gx,gy=np.meshgrid(np.arange(max(lo[0],0),min(hi[0],N)),np.arange(max(lo[1],0),min(hi[1],N))); w1=((gx-a[0])*(d[1]-a[1])-(d[0]-a[0])*(gy-a[1]))/D; w2=((b[0]-a[0])*(gy-a[1])-(gx-a[0])*(b[1]-a[1]))/D; w0=1-w1-w2; m=np.minimum(np.minimum(w0,w1),w2)
        # texels whose centre is inside, and those less than a texel outside (edges); the most inside triangle wins
        size=max(1e-3,np.sqrt(abs(D))); i=(m*size>-1.0)&(m>best[gy,gx]) if abs(D)>1e-6 else np.zeros_like(m,bool)
        if not i.any(): continue
        w=np.stack([w0[i],w1[i],w2[i]],1); w=np.clip(w,0,None); w/=w.sum(1,keepdims=True); yy,xx=gy[i],gx[i]; best[yy,xx]=m[i]; U[yy,xx]=w@old[t]; TINY[yy,xx]=tiny[t[0]]; ML[yy,xx]=w@L[lv[t]]; MR[yy,xx]=w@R[lv[t]]
cov=best>-9; print('covered',cov.mean().round(3))
x=(U[...,0]%1)*S-.5; y=(1-(U[...,1]%1))*S-.5
# average of 2x2 source texels around the point (the new texel is about 1.4 source texels wide)
def bil(x,y):
    x0=np.floor(x).astype(int); y0=np.floor(y).astype(int); fx=(x-x0)[...,None]; fy=(y-y0)[...,None]; g=lambda a,b:SRC[np.clip(b,0,S-1),np.clip(a,0,S-1)]; return (g(x0,y0)*(1-fx)+g(x0+1,y0)*fx)*(1-fy)+(g(x0,y0+1)*(1-fx)+g(x0+1,y0+1)*fx)*fy
F=sum(bil(x+dx,y+dy) for dx,dy in ((-.4,-.4),(.4,-.4),(-.4,.4),(.4,.4)))/4; F[~cov]=0
# the crumpled slivers of the garment sit on white or black spots of the owner's picture: plain fabric there
med=np.median(SRC[::8,::8].reshape(-1,3),0); odd=TINY&(np.abs(F-med).max(-1)>.10); print('slivers evened out, texels',odd.sum()); F[odd]=med
# grow every piece outward so distant (smaller) versions of the picture keep its own colour at the edges
idx=np.where(cov,np.arange(N*N).reshape(N,N),-1)
for _ in range(24):
    if (idx>=0).all(): break
    for ax,s in ((0,1),(0,-1),(1,1),(1,-1)):
        r=np.roll(idx,s,ax); idx=np.where(idx<0,r,idx)
far=idx<0; idx=np.where(far,0,idx); F=F.reshape(-1,3)[idx]; ML=ML.ravel()[idx]; MR=MR.ravel()[idx]; mean=np.median(SRC[::8,::8].reshape(-1,3),0); F[far]=mean; ML[far]=MR[far]=0; print('left plain',far.mean().round(3),'fabric',(mean*255).round(1))
wr(OUT+'/FemaleStretchShorts_basecolor.jpg',F*255+.5,Q); FL=lin(F); lum=FL@np.array([.2126,.7152,.0722]); det=np.clip(lum/np.median(lum[cov]),.35,1.6)**.5
MAIN=np.array([1.0,.0648,.0103]); SUB=np.array([.3549,.0276,.0085])
for name,paint,l,r in (('Glutes',MAIN,1,1),('GlutesR',MAIN,0,1),('GlutesDim',SUB,1,1),('GlutesDimR',SUB,0,1),('GlutesDimL',SUB,1,0)):
    m=np.clip(ML*l+MR*r,0,1)*A_MIX; C=FL*(1-m[...,None])+(paint*det[...,None])*m[...,None]; wr(f'{OUT}/FemaleStretchShorts{name}_basecolor.jpg',srgb(np.clip(C,0,1))*255+.5,Q)
