// deep.h -- reference orbit loader + bilinear approximation table
#pragma once
#include "engine.h"
#include "deep_ispc.h"
struct Deep { vector<D> Z; int M=0; vector<ispc::BLA> T; vector<int64_t> lev; ispc::DeepP p; D rad=0;
  bool load(const char*fn){ FILE*f=fopen(fn,"rb"); if(!f)return false; int m; if(fread(&m,4,1,f)!=1)return false; M=m; Z.resize(2*(M+1)); if(fread(Z.data(),16,M+1,f)!=(size_t)M+1)return false; fclose(f); memset(&p,0,sizeof p); p.Z=Z.data(); p.M=M; p.bail2=1e8; p.maxit=0; return true; }
  void table(D rmax,D eps=1e-7){ rad=rmax; lev.clear(); T.clear(); int n0=M-1; int nl=1; while((n0>>nl)>0)nl++; size_t tot=0; vector<int> cnt; for(int l=0;l<nl;l++){ lev.push_back(tot); int c=n0>>l; cnt.push_back(c); tot+=c; } T.resize(tot+1);
    for(int i=0;i<n0;i++){ ispc::BLA&b=T[i]; D x=Z[2*(i+1)],y=Z[2*(i+1)+1]; b.ax=2*x;b.ay=2*y;b.bx=1;b.by=0; D r=eps*sqrt(x*x+y*y); b.r2=r*r; b.l=1; }
    for(int l=1;l<nl;l++) for(int i=0;i<cnt[l];i++){ ispc::BLA&x=T[lev[l-1]+2*i],&y=T[lev[l-1]+2*i+1],&b=T[lev[l]+i]; b.ax=y.ax*x.ax-y.ay*x.ay;b.ay=y.ax*x.ay+y.ay*x.ax; b.bx=y.ax*x.bx-y.ay*x.by+y.bx;b.by=y.ax*x.by+y.ay*x.bx+y.by; D rx=sqrt(x.r2),ry=sqrt(y.r2),Ax=hypot(x.ax,x.ay),Bx=hypot(x.bx,x.by); D r=min(rx,max(0.0,(ry-Bx*rmax)/max(Ax,1e-300))); b.r2=r*r; b.l=1<<l; if(!(b.r2==b.r2)||!std::isfinite(b.ax+b.ay+b.bx+b.by))b.r2=0; }
    p.T=T.data(); p.lev=lev.data(); p.nlev=nl; } };
