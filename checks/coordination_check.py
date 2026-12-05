# Replicates the cross-regional coordination of ap_coord_backup: two receiving regions share the import pool and spare processing
import numpy as np
from scipy.optimize import linprog
exec(open('grid_lp_v3_check.py').read().split('H=336')[0])
np.random.seed(5)
H=336; hod=np.arange(H)%24
def region(peak,wind,ks):
    load=peak*np.minimum(1,0.90+0.08*np.sin(2*np.pi*(hod-10)/24))
    cfw=np.maximum(0.02,wind+0.02*np.random.randn(H)); cfs=np.maximum(0,np.sin(np.pi*(hod-8)/8))*((hod>=8)&(hod<=16))*0.15
    return dict(load=load,cfw=cfw,cfs=cfs,Kw=0.9*peak,Ksol=0.6*peak,storMW=0.05*peak,storMWh=0.2*peak,Ks=ks,inv=0,
                hMW=0.1*peak,hE=0.3*0.1*peak*H,line=0.15*peak)
R=[region(30000,0.06,3000), region(20000,0.12,1500)]
pool=4000.0   # MW, remaining support of the grid area
Sj=900*1000/8760*H; a=np.array([0.9,0.6])   # reach factors of one supplying region to the two receiving regions
def F(k,ship,imp):
    g=R[k]
    out=grid(H,g['load'],g['cfw'],g['cfs'],g['Kw'],g['Ksol'],g['storMW'],g['storMWh'],imp,g['Ks'],0,0,ship,hMW=g['hMW'],hE=g['hE'])
    lamS=out['sigma']  # unused
    return out
def evalF(k,ship,imp):
    g=R[k]
    import scipy
    o1=grid(H,g['load'],g['cfw'],g['cfs'],g['Kw'],g['Ksol'],g['storMW'],g['storMWh'],imp,g['Ks'],0,0,ship,hMW=g['hMW'],hE=g['hE'])
    d=1.0
    o2=grid(H,g['load'],g['cfw'],g['cfs'],g['Kw'],g['Ksol'],g['storMW'],g['storMWh'],imp,g['Ks'],0,0,ship+d*1000,hMW=g['hMW'],hE=g['hE'])
    return o1['F'], max((o1['F']-o2['F'])/(1000*d),0), o1['sigImp']
# Proportional allocation
line=np.array([R[0]['line'],R[1]['line']])
imp0=np.minimum(line,pool*line/line.sum()); y0=Sj*a/a.sum()
ship0=a*y0
F0=sum(evalF(k,ship0[k],imp0[k])[0] for k in range(2))
# Cutting-plane coordination: variables y1,y2,z1,z2,t1,t2
cuts=[];rhs=[]
ship=ship0.copy(); imp=imp0.copy(); best=np.inf
for it in range(8):
    vals=[evalF(k,ship[k],imp[k]) for k in range(2)]
    UB=sum(v[0] for v in vals); best=min(best,UB)
    for k,(Fk,sk,uk) in enumerate(vals):
        row=np.zeros(6); row[4+k]=-1; row[k]=-sk*a[k]; row[2+k]=-uk
        cuts.append(row); rhs.append(-(Fk+sk*ship[k]+uk*imp[k]))
    A=np.array([[1,1,0,0,0,0],[0,0,1,1,0,0]]+cuts); b=np.array([Sj,pool]+rhs)
    res=linprog(np.r_[1e-6,1e-6,1e-6,1e-6,1,1],A_ub=A,b_ub=b,bounds=[(0,None),(0,None),(0,line[0]),(0,line[1]),(0,None),(0,None)],method='highs')
    LB=res.fun; x=res.x; ship=a*x[:2]; imp=x[2:4]
    print('iteration %d upper bound %.0f lower bound %.0f'%(it+1,best,LB))
    if (best-LB)/best<1e-3: break
print('required capacity: proportional %.0f MW; coordinated %.0f MW; saving %.0f MW'%(F0,best,F0-best))
