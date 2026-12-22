// deep.ispc -- Mandelbrot at any depth in plain doubles: perturbation around one high-precision orbit,
// rebasing (Zhuoran 2021) so it never glitches, and a table of bilinear approximations to leap thousands of steps at once.
#include "common.isph"
struct BLA { double ax,ay,bx,by; double r2; int l; int pad; };
struct DeepP { const uniform double *uniform Z; int M; const uniform BLA *uniform T; const uniform int64 *uniform lev; int nlev; int maxit; double bail2; };
static inline void iterate(const uniform DeepP &p,double cx,double cy,float &mu,float &de,float &an){
  double dx=0,dy=0,gx=0,gy=0; int m=0; int n=0; double zx=0,zy=0; bool esc=false; double qx=1e9d,qy=1e9d; int qn=16; uniform bool wide=p.maxit<20000; const uniform double *uniform Z=p.Z;
  cwhile(n<p.maxit){
    double d2=dx*dx+dy*dy; bool jumped=false;
    if(m>0){ // largest table entry that starts here and is still linear
      int k=m-1; int lv=(k==0)?p.nlev-1:min((int)count_trailing_zeros((int)k),p.nlev-1); 
      int bi=-1; int idx=0; bool go=true; cwhile(lv>=3&&go){ idx=(int)((k>>lv)); int64 o=p.lev[lv]+idx; if(((int64)(idx+1)<<lv)+1<=p.M&&d2<p.T[o].r2){ bi=lv; go=false; double ax=p.T[o].ax,ay=p.T[o].ay,bx=p.T[o].bx,by=p.T[o].by; double nx=ax*dx-ay*dy+bx*cx-by*cy,ny=ax*dy+ay*dx+bx*cy+by*cx; dx=nx;dy=ny; double hx=ax*gx-ay*gy+bx,hy=ax*gy+ay*gx+by; gx=hx;gy=hy; m+=1<<lv; n+=1<<lv; jumped=true; } else lv--; } }
    if(!jumped){ double X=Z[2*m],Y=Z[2*m+1]; double fx=X+dx,fy=Y+dy; // full z
      double hx=2*(fx*gx-fy*gy)+1,hy=2*(fx*gy+fy*gx); gx=hx;gy=hy; double sx=2*X+dx,sy=2*Y+dy; double nx=sx*dx-sy*dy+cx,ny=sx*dy+sy*dx+cy; dx=nx;dy=ny; m++; n++; }
    double X=Z[2*m],Y=Z[2*m+1]; zx=X+dx; zy=Y+dy; double z2=zx*zx+zy*zy; if(z2>p.bail2){ esc=true; break; } if(wide){ if(abs(zx-qx)+abs(zy-qy)<1e-13d) break; if(n>=qn){ qx=zx;qy=zy;qn=2*n; } } if(z2<dx*dx+dy*dy||m>=p.M){ dx=zx;dy=zy;m=0; } }
  if(esc){ float lz=0.5f*log((float)(zx*zx+zy*zy)); mu=(float)n+1-log(lz)*(1/0.69314718f); double gg=gx*gx+gy*gy; double ux=(zx*gx+zy*gy),uy=(zy*gx-zx*gy); an=atan2((float)(uy/ (abs(ux)+abs(uy)+1e-300d)),(float)(ux/(abs(ux)+abs(uy)+1e-300d))); de=(float)(sqrt((zx*zx+zy*zy)/gg)*(double)lz/sqrt(cx*cx+cy*cy)); } // distance to the set in units of the current radius
  else { mu=-1; de=0; an=0; } }
// log-polar strip: column = angle, row = ln(radius)
export void deep_row(const uniform DeepP &p,uniform double ox,uniform double oy,uniform double lnr,uniform int W,uniform float mu[],uniform float de[],uniform float an[]){ uniform double r=exp(lnr); foreach(x=0...W){ float s,c; float th=(x+0.5f)*(TAU/W); double S=sin((double)th),C=cos((double)th); float a,b,g; iterate(p,ox+r*C,oy+r*S,a,b,g); b=b*(float)(sqrt((ox+r*C)*(ox+r*C)+(oy+r*S)*(oy+r*S))/r); mu[x]=a;de[x]=b;an[x]=g; } }
// plain picture (for scouting locations)
export void deep_pic(const uniform DeepP &p,uniform double rad,uniform int W,uniform int H,uniform int y,uniform float mu[],uniform float de[],uniform float an[]){ foreach(x=0...W){ double cx=((x+0.5f)*2.0f/W-1)*((float)W/H)*rad,cy=(1-(y+0.5f)*2.0f/H)*rad; float a,b,g; iterate(p,cx,cy,a,b,g); mu[x]=a;de[x]=b;an[x]=g; } }
