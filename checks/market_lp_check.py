import numpy as np, scipy.sparse as sp
from scipy.optimize import linprog
# 3 regions, 5 uses, 2 tiers; checks feasibility of clearing and signs of price duals (same structure as ap_market_clear)
n,U,K=3,5,2
dem=np.array([1000.,3000.,2000.]); seg=np.array([.45,.15,.2,.1,.1]); tf=[1,.15]; tw=[1,.8]
qaMax=np.array([5000.,500.,0.]); qsMax=np.array([0.,0.,800.])
ca=np.full(n,2600.); cs=np.full(n,3400.); wtp=np.array([1,1.02,1.05,1.4,.95])*2900
dist=np.array([[0,900,1500],[900,0,800],[1500,800,0]])*1.0
ship=30+0.15*dist; mand=300; openm=np.array([0,1,0,1,0],bool)
nx=n*n; ny=n*U*K
iqa=np.arange(n); iqs=n+iqa; ixa=2*n+np.arange(nx); ixs=2*n+nx+np.arange(nx)
iya=2*n+2*nx+np.arange(ny); iys=iya[-1]+1+np.arange(ny); isl=iys[-1]+1; N=isl+1
f=np.zeros(N); f[iqa]=ca; f[iqs]=cs; f[ixa]=ship.flatten('F'); f[ixs]=ship.flatten('F')
Dt=np.zeros((n,U,K)); W=np.zeros((n,U,K))
for k in range(K):
    for u in range(U): Dt[:,u,k]=dem*seg[u]*tf[k]; W[:,u,k]=wtp[u]*tw[k]
f[iya]=-W.flatten('F'); f[iys]=-W.flatten('F'); f[isl]=1e5
lb=np.zeros(N); ub=np.full(N,np.inf); ub[iqa]=qaMax; ub[iqs]=qsMax
for r in range(n): ub[ixa[r+r*n]]=0; ub[ixs[r+r*n]]=0
ubys=np.full((n,U,K),np.inf); ubys[:,~openm,:]=0; ub[iys]=ubys.flatten('F')
rr,uu,kk=np.meshgrid(np.arange(n),np.arange(U),np.arange(K),indexing='ij')
lin=(rr+uu*n+kk*n*U).flatten('F'); rrf=rr.flatten('F')
fr,to=np.meshgrid(np.arange(n),np.arange(n),indexing='ij'); linx=(fr+to*n).flatten('F'); frf=fr.flatten('F'); tof=to.flatten('F')
rows=np.r_[rrf,n+rrf,np.arange(n),n+np.arange(n),tof,frf,n+tof,n+frf]
cols=np.r_[iya[lin],iys[lin],iqa,iqs,ixa[linx],ixa[linx],ixs[linx],ixs[linx]]
vals=np.r_[np.ones(ny),np.ones(ny),-np.ones(n),-np.ones(n),-np.ones(nx),np.ones(nx),-np.ones(nx),np.ones(nx)]
Aeq=sp.csr_matrix((vals,(rows,cols)),shape=(2*n,N))
Ai=sp.csr_matrix((np.ones(2*ny),(np.r_[np.arange(ny),np.arange(ny)],np.r_[iya,iys])),shape=(ny,N))
Ai=sp.vstack([Ai,sp.csr_matrix((-np.ones(n+1),(np.zeros(n+1),np.r_[iqs,isl])),shape=(1,N))])
bi=np.r_[Dt.flatten('F'),-mand]
res=linprog(f,A_ub=Ai,b_ub=bi,A_eq=Aeq,b_eq=np.zeros(2*n),bounds=list(zip(lb,ub)),method='highs')
x=res.x
# scipy eqlin.marginals = d obj/d beq; MATLAB lambda.eqlin is its negative, giving prices
print('status',res.status,'qa',x[iqa].round(0),'qs',x[iqs].round(0),'slack',x[isl].round(1))
print('price(MATLAB lambda.eqlin)=',(-res.eqlin.marginals[:n]).round(0),' art',(-res.eqlin.marginals[n:]).round(0))
print('mandate dual(MATLAB ineqlin) =',(-res.ineqlin.marginals[-1]).round(0),'CNY/t')
