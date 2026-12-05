# Replicates ap_grid_lp (own stock Bo separate from agricultural takeover) and checks the duration-stock-load-range relation:
# takeover leaves required firm capacity unchanged until usable stock runs out and acts beyond the theoretical critical duration
import numpy as np, scipy.sparse as sp
from scipy.optimize import linprog
np.random.seed(3)
mMeOH=6*32.042/162.141; mCO2=44.010/32.042; mH2=3*2.016/32.042; Y=0.9
eH2=49.6; eChain=mH2*eH2+mCO2*0.12+0.2; eBS=1.3
uNormal=.85; uEly=.6; bioOver=1.1
avF=.92; cF=6e5; cImp=500; cGen=1; cBp=50; cBi=20; cBs=300; etaC=etaD=.95; socEnd=.3
def grid(H,load,cfw,cfs,Kw,Ksol,storMW,storMWh,impCap,Ks,spareP,inv,ship,invOwn,minLoad=.4,tankH=72,hMW=0,hE=0):
    kM=Y/mMeOH; sr=Ks*1000/8760; mBmax=sr*bioOver/kM; mBmin=minLoad*sr/kM
    PeMax=sr/kM*eChain/uEly; tankC=tankH*sr/kM; kB=eBS*kM
    o={}; n=0
    def add(nm,k):
        nonlocal n; o[nm]=np.arange(n,n+k); n+=k
    for nm,k in [('F',1),('gF',H),('gR',H),('ch',H),('dis',H),('soc',H),('imp',H),('pe',H),('mB',H),('sM',H),('uns',H),('gH',H),('Bp',1),('Bi',1),('Bs',1),('Bo',1)]:
        add(nm,k)
    N=n; lb=np.zeros(N); ub=np.full(N,np.inf)
    ub[o['gR']]=cfw*Kw+cfs*Ksol; ub[o['ch']]=storMW; ub[o['dis']]=storMW; ub[o['soc']]=storMWh
    ub[o['imp']]=impCap; ub[o['pe']]=PeMax; ub[o['mB']]=mBmax; lb[o['mB']]=min(mBmin,mBmax); ub[o['sM']]=tankC
    ub[o['gH']]=hMW; ub[o['Bp']]=spareP; ub[o['Bi']]=inv; ub[o['Bs']]=ship; ub[o['Bo']]=invOwn; ub[o['uns']]=0
    soc0=.5*storMWh; sM0=.5*tankC; sMend=.3*tankC
    h=np.arange(H); r=[];c=[];v=[]
    r+=list(h)+list(h[1:])+list(h)+list(h); c+=list(o['soc'])+list(o['soc'][:-1])+list(o['ch'])+list(o['dis'])
    v+=[1]*H+[-1]*(H-1)+[-etaC]*H+[1/etaD]*H
    r+=list(H+h)+list(H+h[1:])+list(H+h)+list(H+h); c+=list(o['sM'])+list(o['sM'][:-1])+list(o['pe'])+list(o['mB'])
    v+=[1]*H+[-1]*(H-1)+[-1/eChain]*H+[1]*H
    Aeq=sp.csr_matrix((v,(r,c)),shape=(2*H,N)); beq=np.zeros(2*H); beq[0]=soc0; beq[H]=sM0
    r=[];c=[];v=[]
    for nm,val in [('gF',-1),('gR',-1),('gH',-1),('dis',-1),('ch',1),('imp',-1),('uns',-1),('pe',1),('mB',kB)]:
        r+=list(h); c+=list(o[nm]); v+=[val]*H
    r+=list(H+h)+list(H+h); c+=list(o['gF'])+[o['F'][0]]*H; v+=[1]*H+[-avF]*H
    r+=[2*H,2*H+1]+[2*H+2]*H; c+=[o['soc'][-1],o['sM'][-1]]+list(o['gH']); v+=[-1,-1]+[1]*H
    b=list(-load)+[0]*H+[-socEnd*storMWh,-sMend,hE]; nI=2*H+3
    if Ks>0:
        r+=[nI]*(H+4); c+=list(o['mB'])+[o['Bp'][0],o['Bi'][0],o['Bs'][0],o['Bo'][0]]; v+=[-kM]*H+[-1,-1,-1,-1]
        b+=[-uNormal*sr*H]; nI+=1
    A=sp.csr_matrix((v,(r,c)),shape=(nI,N))
    f=np.zeros(N); f[o['F']]=cF; f[o['imp']]=cImp; f[o['gF']]=cGen; f[o['gH']]=0.5*cGen
    f[o['Bp']]=cBp; f[o['Bi']]=cBi; f[o['Bs']]=cBs; f[o['Bo']]=0.5*cBi
    res=linprog(f,A_ub=A,b_ub=b,A_eq=Aeq,b_eq=beq,bounds=list(zip(lb,ub)),method='highs')
    return res.x[o['F']][0] if res.status==0 else np.nan
H0=336; hh=np.arange(H0); hod=hh%24; peak=30000
loadW=peak*np.minimum(1,0.90+0.08*np.sin(2*np.pi*(hod-10)/24))
cfwW=np.maximum(0.02,0.08+0.02*np.random.randn(H0)); cfsW=np.maximum(0,np.sin(np.pi*(hod-8)/8))*((hod>=8)&(hod<=16))*0.15
Kw,Ksol,stor=0.9*peak,0.8*peak,0.05*peak; imp=0.10*peak
Ks=5000; qs=Ks*uNormal; qa=3000; storeDays=11; invDays=11
for minLoad,tankH in [(.6,36),(.4,72),(.25,120)]:
  for su in [0.25,0.5,1.0]:
    own=su*storeDays*qs/365*1000; inv=su*invDays*qa/365*1000
    Tth=su*storeDays/(1-minLoad/uNormal)
    out=[]
    for d in [7,14,21,28,42]:
        H=24*d; idx=np.arange(H)%H0
        L,W,S=loadW[idx],cfwW[idx],cfsW[idx]
        kw=dict(Kw=Kw,Ksol=Ksol,storMW=stor,storMWh=4*stor,impCap=imp,minLoad=minLoad,tankH=tankH)
        F0=grid(H,L,W,S,Ks=0,spareP=0,inv=0,ship=0,invOwn=0,**kw)
        Fa=grid(H,L,W,S,Ks=Ks,spareP=0,inv=inv,ship=0,invOwn=own,**kw)
        Fo=grid(H,L,W,S,Ks=Ks,spareP=0,inv=0,ship=0,invOwn=own,**kw)
        Fb=grid(H,L,W,S,Ks=Ks,spareP=0,inv=0,ship=0,invOwn=0,**kw)
        out.append('%2dd dF=%5.0f agri=%5.0f own=%5.0f'%(d,Fa-F0,Fo-Fa,Fb-Fo))
    print('minLoad %.2f use %.2f T*=%4.1fd | '%(minLoad,su,Tth)+' | '.join(out))
