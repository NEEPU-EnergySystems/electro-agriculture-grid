# Replicates ap_grid_lp (with hydropower and import duals) and checks feasibility, the effect of hydropower, import duals against finite differences,
# the rise of required capacity in summer heat and drought, and the stricter of winter and summer events
import numpy as np, scipy.sparse as sp
from scipy.optimize import linprog
np.random.seed(3)
mMeOH=6*32.042/162.141; mCO2=44.010/32.042; mH2=3*2.016/32.042; Y=0.9
eH2=49.6; eChain=mH2*eH2+mCO2*0.12+0.2; eBS=1.3
uNormal=.85; uEly=.6; minLoad=.4; bioOver=1.1; tankH=72
avF=.92; cF=6e5; cImp=500; cGen=1; cBp=50; cBi=20; cBs=300; etaC=etaD=.95; socEnd=.3
def grid(H, load, cfw, cfs, Kw, Ksol, storMW, storMWh, impCap, Ks, spareP, inv, ship, hMW=0, hE=0):
    kM=Y/mMeOH; sr=Ks*1000/8760; mBmax=sr*bioOver/kM; mBmin=minLoad*sr/kM
    PeMax=sr/kM*eChain/uEly; tankC=tankH*sr/kM; kB=eBS*kM
    o={}; n=0
    def add(name,k):
        nonlocal n; o[name]=np.arange(n,n+k); n+=k
    for nm,k in [('F',1),('gF',H),('gR',H),('ch',H),('dis',H),('soc',H),('imp',H),('pe',H),('mB',H),('sM',H),('uns',H),('gH',H),('Bp',1),('Bi',1),('Bs',1)]:
        add(nm,k)
    N=n; lb=np.zeros(N); ub=np.full(N,np.inf)
    ub[o['gR']]=cfw*Kw+cfs*Ksol; ub[o['ch']]=storMW; ub[o['dis']]=storMW; ub[o['soc']]=storMWh
    ub[o['imp']]=impCap; ub[o['pe']]=PeMax; ub[o['mB']]=mBmax; lb[o['mB']]=min(mBmin,mBmax); ub[o['sM']]=tankC
    ub[o['gH']]=hMW
    ub[o['Bp']]=spareP; ub[o['Bi']]=inv; ub[o['Bs']]=ship; ub[o['uns']]=0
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
        r+=[nI]*(H+3); c+=list(o['mB'])+[o['Bp'][0],o['Bi'][0],o['Bs'][0]]; v+=[-kM]*H+[-1,-1,-1]
        b+=[-uNormal*sr*H]; nI+=1
    A=sp.csr_matrix((v,(r,c)),shape=(nI,N))
    f=np.zeros(N); f[o['F']]=cF; f[o['imp']]=cImp; f[o['gF']]=cGen; f[o['gH']]=0.5*cGen
    f[o['Bp']]=cBp; f[o['Bi']]=cBi; f[o['Bs']]=cBs
    res=linprog(f,A_ub=A,b_ub=b,A_eq=Aeq,b_eq=beq,bounds=list(zip(lb,ub)),method='highs')
    if res.status!=0: return dict(status=res.status)
    x=res.x
    lamI=-res.upper.marginals[o['imp']]
    nb=(lamI>1e-9).sum()
    return dict(status=0,F=x[o['F']][0],sigImp=(lamI.sum()+cImp*nb)/cF,
                sigma=-res.upper.marginals[o['Bp']][0]/cF, hydro=x[o['gH']].sum())
H=336; hE_=np.arange(H); hod=hE_%24
peak=30000
# Winter: cold wave, low wind and sun
loadW=peak*np.minimum(1,0.90+0.08*np.sin(2*np.pi*(hod-10)/24))
cfwW=np.maximum(0.02,0.08+0.02*np.random.randn(H)); cfsW=np.maximum(0,np.sin(np.pi*(hod-8)/8))*((hod>=8)&(hod<=16))*0.15
# Summer: heat load, calm wind, higher solar, irrigation surge
irr=0.04*peak*1.6
loadS=peak*np.minimum(1.1,0.88+0.10*np.sin(2*np.pi*(hod-9)/24))+irr
cfwS=np.maximum(0.02,0.10+0.03*np.random.randn(H)); cfsS=np.maximum(0,np.sin(np.pi*(hod-6)/12))*((hod>=6)&(hod<=18))*0.65
Kw,Ksol,stor=0.9*peak,0.8*peak,0.05*peak
hydroMW=0.3*peak
Ks=1500  # kt per year
spare=800*1000/8760*H; inv=15/365*600*1000
imp=0.10*peak
base=dict(Kw=Kw,Ksol=Ksol,storMW=stor,storMWh=4*stor,Ks=Ks,inv=inv,ship=0)
w0=grid(H,loadW,cfwW,cfsW,impCap=imp,spareP=spare,hMW=0,hE=0,**base)
w1=grid(H,loadW,cfwW,cfsW,impCap=imp,spareP=spare,hMW=hydroMW,hE=0.30*hydroMW*H,**base)
print('winter: without hydro F=%.0f MW; with hydro F=%.0f MW (hydro output %.0f MWh)'%(w0['F'],w1['F'],w1['hydro']))
assert w1['F']<=w0['F']+1e-6
# Import dual against finite difference
d=200
w2=grid(H,loadW,cfwW,cfsW,impCap=imp+d,spareP=spare,hMW=hydroMW,hE=0.30*hydroMW*H,**base)
fd=(w1['F']-w2['F'])/d
print('import dual sigImp=%.3f MW/MW, finite difference %.3f'%(w1['sigImp'],fd))
# Summer: normal and drought inflow, reduced takeover feedstock
dr=0.25
s0=grid(H,loadS,cfwS,cfsS,impCap=imp,spareP=spare*0.5,hMW=hydroMW,hE=0.60*hydroMW*H,**base)
s1=grid(H,loadS+irr*0.5,cfwS,cfsS,impCap=imp,spareP=spare*0.5*(1-dr),hMW=hydroMW,hE=0.60*(1-0.9*dr)*hydroMW*H,**base)
print('summer: normal F=%.0f MW; heat and drought F=%.0f MW'%(s0['F'],s1['F']))
assert s1['F']>=s0['F']-1e-6
print('stricter of the two events F=%.0f MW (%s)'%(max(w1['F'],s1['F']),'summer' if s1['F']>w1['F'] else 'winter'))
# Without takeover
s1nb=grid(H,loadS+irr*0.5,cfwS,cfsS,impCap=imp,spareP=0,hMW=hydroMW,hE=0.60*(1-0.9*dr)*hydroMW*H,**{**base,'inv':0})
print('takeover in summer heat and drought %.0f MW; in winter %.0f MW'%(s1nb['F']-s1['F'],
      grid(H,loadW,cfwW,cfsW,impCap=imp,spareP=0,hMW=hydroMW,hE=0.30*hydroMW*H,**{**base,'inv':0})['F']-w1['F']))
# Takeover slope (with takeover cost correction) against finite difference
def sig_fd(dsp):
    a=grid(H,loadW,cfwW,cfsW,impCap=imp,spareP=spare*0.3,hMW=hydroMW,hE=0.30*hydroMW*H,**base)
    b=grid(H,loadW,cfwW,cfsW,impCap=imp,spareP=spare*0.3+dsp,hMW=hydroMW,hE=0.30*hydroMW*H,**base)
    lam=a['sigma']*cF
    return (lam+cBp*(lam>1e-9))/cF, (a['F']-b['F'])/dsp
print('takeover: corrected dual %.5f MW/t, finite difference %.5f MW/t'%sig_fd(500))
