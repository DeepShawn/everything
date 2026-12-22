// nova.ispc -- the bang. A self-similar fireball in expanding coordinates: Rayleigh-Taylor fingers, dust, light shafts, shock ring.
#include "common.isph"
struct NovaP { Cam cam; int W,H,frame,steps; float R,heat,gain,dust,core,shaft; float ring,ringR,ringW; float ringn[3]; float spin,t,fine; };
static noinline float pn(vec3 p){ return pnoise(p); }
static inline float rdg(vec3 p){ return 1-abs(pn(p)); }
struct NS { float em,ab,hot; float sh; };
static inline NS field(const uniform NovaP &p,vec3 q,float pix){
  NS o; float r=length(q); vec3 d=q/max(r,1e-5f); float s=r/p.R;
  vec3 w=d+V3(pn(d*1.6f+V3(3.1f,0,p.t*0.3f)),pn(d*1.6f+V3(0,17.0f,p.t*0.3f)),pn(d*1.6f+V3(0,p.t*0.3f,31.0f)))*0.50f;
  float f1=rdg(w*1.9f+V3(s*0.35f)); float f2=rdg(w*5.3f+d*(s*1.4f)+V3(5.0f)); f1=f1*f1; float lobe=f1*(0.55f+0.45f*f2);
  float rs=0.46f+0.54f*lobe; float x=s-rs; float front=x>0?exp(-sqr(x*(1/0.035f))):exp(x*(1/0.17f));
  if(front<0.004f&&s>0.5f){ o.em=0;o.ab=0;o.hot=0;o.sh=0; return o; }
  float f3=rdg(w*13.0f+d*(s*3.1f)+V3(1.7f)); float f4=rdg(w*31.0f+d*(s*6.0f)+V3(9.2f)); f4=mix(0.75f,f4,p.fine);
  float v2=f2*f2; v2=v2*v2; v2=v2*v2; float v3=f3*f3; v3=v3*v3*v3; float v4=f4*f4*f4; float fil=v2*(0.30f+0.70f*v3)+0.55f*v3*v4*f1;
  o.em=front*(0.045f+3.2f*fil); o.ab=front*(0.25f+2.6f*sqr(1-f2)+1.4f*(1-v3)*(1-v2)); o.hot=sat(1.15f-0.95f*s)*0.55f+0.75f*fil*front;
  // light escaping between the fingers
  float gap=sat(1-1.25f*lobe-0.35f*v2); o.sh=gap*gap*gap*(0.4f+0.6f*(1-f3)*3.0f)*exp(-1.9f*s)/(s*s+0.010f); return o; }
export void nova_tile(const uniform NovaP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float c[]){
  uniform int N=p.W*p.H; uniform vec3 ro=UV3(p.cam.pos); uniform vec3 rn=UV3(p.ringn);
  foreach_tiled(y=y0...y1,x=x0...x1){
    float sx=(2*(x+0.5f)-p.W)/p.H,sy=(p.H-2*(y+0.5f))/p.H; vec3 rd=camray(p.cam,sx,sy);
    float Rm=p.R*1.10f; vec3 roV=ro; float b=dot(roV,rd),cc=dot(ro,ro)-Rm*Rm; float h=b*b-cc; vec3 L=V3(0); float T=1; vec3 Tc=V3(1.0f);
    float tr=1e9f; vec3 rc=V3(0); if(p.ring>0){ float dn=dot(rd,rn); float tt=-dot(ro,rn)/dn; if(tt>0){ vec3 q=roV+rd*tt; float r=length(q); float k=(r-p.ringR)/p.ringW; vec3 e=q/max(r,1e-4f); float a=0.55f+0.45f*pn(e*9.0f+V3(p.t*2))+0.35f*pn(e*41.0f+V3(p.t*3)); float g=k>0?exp(-k*k*5):exp(k*0.42f)*(0.86f+0.14f*cos(k*3.1f))*0.8f; tr=tt; rc=V3(0.62f,0.80f,1.25f)*(p.ring*g*a*a/(0.25f+abs(dn))); } }
    if(h>0){ float sq=sqrt(h); float ta=max(-b-sq,0.02f),tb=-b+sq; if(tb>ta){
      uniform int n=p.steps; float dt=(tb-ta)/n; float j=fract(ign(x,y,p.frame)+0.0f); float t=ta+dt*j; bool rd_=false;
      for(uniform int i=0;i<n;i++){ if(!rd_&&t>tr){ L=L+rc*Tc; rd_=true; }
        vec3 q=roV+rd*t; NS f=field(p,q,0); float k=dt/p.R; float r2=dot(q,q)/(p.R*p.R);
        vec3 e=blackbody(1300.0f+p.heat*f.hot)*(f.em*p.gain*(0.25f+1.1f*f.hot)); e=e+V3(0.80f,0.90f,1.12f)*(f.sh*p.shaft); e=e+V3(0.9f,0.95f,1.1f)*(p.core*exp(-r2*70.0f)*22.0f);
        vec3 a=V3(0.80f,1.0f,1.35f)*(f.ab*p.dust*9.0f*k); L=L+e*Tc*k; Tc=Tc*vexp(a*-1.0f); if(Tc.x<0.006f) break; t+=dt; }
      if(!rd_) L=L+rc*Tc; } else L=L+rc; } else L=L+rc;
    int i=y*p.W+x; c[i]+=L.x; c[N+i]+=L.y; c[2*N+i]+=L.z; } }
// ---- hyperspace: three nested tubes of sheared turbulence, twisted by a vortex that winds up as we go
struct WarpT { int W,H,frame,spp; float t,gain,twist,spin,vx,vy,flow,core,shut; };
static inline float fil(vec3 q,uniform float pw){ return exp(-pw*abs(pn(q))); }
export void warp_tile(const uniform WarpT &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float c[]){
  uniform int N=p.W*p.H; uniform float ih=2.0f/p.H;
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 L=V3(0);
    for(uniform int s=0;s<p.spp;s++){ float j=fract(ign(x,y,p.frame)+0.618034f*s),jx=fract(ign(x+31.0f,y+7.0f,p.frame)+0.7549f*s)-0.5f,jy=fract(ign(x+3.0f,y+71.0f,p.frame)+0.5698f*s)-0.5f;
      float px=(x+0.5f+jx-0.5f*p.W)*ih-p.vx,py=(0.5f*p.H-(y+0.5f+jy))*ih-p.vy; float r=sqrt(px*px+py*py)+1e-4f,th=atan2(py,px); float tt=p.flow+(j-0.5f)*p.shut;
      for(uniform int k=0;k<3;k++){ uniform float R=0.55f+0.55f*k; float z=R/r; float a=th+p.twist*log(z+0.25f)*(1-0.18f*k)+p.spin*(1+0.35f*k); float ca,sa; sincos(a,&sa,&ca); float zz=z*0.55f+tt*(1.0f-0.12f*k);
        float wob=pn(V3(ca*1.3f,sa*1.3f,zz*0.55f+k*7.0f)); vec3 q=V3(ca*2.4f+wob*0.8f,sa*2.4f-wob*0.6f,zz*1.25f+k*13.0f);
        float mist=sat(0.30f+1.15f*pn(q)+0.60f*pn(q*V3(2.3f,2.3f,1.9f)+V3(4.0f))); mist=mist*mist*(3-2*mist); float f1=fil(V3(ca*5.5f+wob*1.4f,sa*5.5f+wob,zz*0.62f+k*5.0f),17.0f); float f2=fil(V3(ca*17.0f+wob*2.0f,sa*17.0f,zz*0.42f+k*9.0f),21.0f); float f3=fil(V3(ca*52.0f,sa*52.0f,zz*0.20f+k*3.0f),26.0f)*smooth(0.35f,0.75f,0.5f+0.5f*pn(V3(ca*9.0f,sa*9.0f,zz*1.3f+k*21.0f)));
        float dep=exp(-z*0.42f)*smooth(0.10f,0.45f,z); vec3 col=mix(V3(0.05f,0.17f,1.05f),V3(0.62f,0.10f,1.05f),sat(0.5f+1.3f*pn(q*0.6f+V3(8.0f)))); vec3 hot=mix(V3(0.55f,0.85f,1.35f),V3(1.45f,0.62f,0.28f),smooth(0.55f,0.95f,0.5f+0.6f*pn(V3(ca*3.0f,sa*3.0f,zz*0.3f+k*17.0f))));
        L=L+(col*(mist*0.55f)+hot*(mist*(f1*0.9f+f2*1.5f)+f3*0.75f))*(dep*(1-0.22f*k)); }
      L=L+V3(0.80f,0.92f,1.25f)*(p.core*(exp(-r*r*5200.0f)*26.0f+exp(-r*30.0f)*2.4f+0.020f/(r+0.03f)*exp(-r*2.6f))); }
    int i=y*p.W+x; float g=p.gain/p.spp; c[i]+=L.x*g; c[N+i]+=L.y*g; c[2*N+i]+=L.z*g; } }
