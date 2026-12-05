import numpy as np
rng=np.random.default_rng(0)
def init(sizes):
    W=[rng.standard_normal((sizes[l+1],sizes[l]))*np.sqrt(1/sizes[l]) for l in range(len(sizes)-1)]
    b=[np.zeros((sizes[l+1],1)) for l in range(len(sizes)-1)]
    return W,b
def fwd(W,b,X):
    A=[X]; a=X
    for l in range(len(W)):
        z=W[l]@a+b[l]; a=np.tanh(z) if l<len(W)-1 else z; A.append(a)
    return a,A
def bwd(W,A,dA):
    gW=[None]*len(W); gb=[None]*len(W)
    for l in range(len(W)-1,-1,-1):
        dZ=dA*(1-A[l+1]**2) if l<len(W)-1 else dA
        gW[l]=dZ@A[l].T; gb[l]=dZ.sum(1,keepdims=True); dA=W[l].T@dZ
    return gW,gb
nx,ny,m=7,4,5; W,b=init([nx,6,6,ny])
X=rng.standard_normal((nx,m)); Yt=rng.standard_normal((ny,m)); Dt=rng.standard_normal((m,2))
sy=np.array([1.3,0.7,1,1]); sx=np.abs(rng.standard_normal(nx))+0.5; delta=0.05; lam=0.5; kd=[2,4]; dS=np.array([1.2,0.8])
def loss(W,b):
    Yh,_=fwd(W,b,X); L=np.sum((Yh-Yt)**2)/(m*ny)
    for q,k in enumerate(kd):
        Xp=X.copy(); Xp[k]+=delta; Yp,_=fwd(W,b,Xp)
        dhat=(sy[0]*(Yp[0]-Yh[0])+sy[1]*(Yp[1]-Yh[1]))/(delta*sx[k])
        L+=lam*np.mean((dhat-Dt[:,q])**2)/dS[q]
    return L
def grad(W,b):
    Yh,ca=fwd(W,b,X); dYh=2*(Yh-Yt)/(m*ny); gW=[np.zeros_like(w) for w in W]; gb=[np.zeros_like(x) for x in b]
    for q,k in enumerate(kd):
        Xp=X.copy(); Xp[k]+=delta; Yp,cp=fwd(W,b,Xp)
        dhat=(sy[0]*(Yp[0]-Yh[0])+sy[1]*(Yp[1]-Yh[1]))/(delta*sx[k]); err=dhat-Dt[:,q]
        coef=lam*2*err/(m*dS[q])/(delta*sx[k])
        dYp=np.zeros((ny,m)); dYp[0]=coef*sy[0]; dYp[1]=coef*sy[1]
        dYh[0]-=coef*sy[0]; dYh[1]-=coef*sy[1]
        a,c=bwd(W,cp,dYp); gW=[x+y for x,y in zip(gW,a)]; gb=[x+y for x,y in zip(gb,c)]
    a,c=bwd(W,ca,dYh); gW=[x+y for x,y in zip(gW,a)]; gb=[x+y for x,y in zip(gb,c)]
    return gW,gb
gW,gb=grad(W,b); eps=1e-6; maxrel=0
for l in range(len(W)):
    for idx in [(0,0),(1,2),(W[l].shape[0]-1,W[l].shape[1]-1)]:
        Wp=[w.copy() for w in W]; Wp[l][idx]+=eps; Wm=[w.copy() for w in W]; Wm[l][idx]-=eps
        num=(loss(Wp,b)-loss(Wm,b))/(2*eps); rel=abs(num-gW[l][idx])/max(1e-8,abs(num)+abs(gW[l][idx]))
        maxrel=max(maxrel,rel)
print('MLP with dual-consistency loss, max relative error of analytic vs numerical gradient:', maxrel)
