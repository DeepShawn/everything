// city.ispc -- an endless night city that can be rolled into a tube around the camera, then recurses into a fractal.
#include "common.isph"
#define PITCH 8.0f
struct CityP { Cam cam,camA,camB; float endl; float t; int W,H,frame,spp; float shutter; float kappa; float hscale; float hmax; float fog; float flash; float pulse; float pulsew; float speed; float morph; float rain; float wave; float wavek; float neon; float glow; float expo; float twist; float seam; float fogcol[3]; float skyh; float shrink; float flp[3]; };
struct Bld { float h,h1,h2,a,b,s1,s2,tw,kind; uint id; };
static inline void tocity(const uniform CityP &p,vec3 w,vec3 &c,float &sc){
  float X=w.x,Y=w.y; sc=1; if(p.kappa>1e-6f){ uniform float R=1/p.kappa; float dy=R-w.y; float rho=sqrt(w.x*w.x+dy*dy); X=R*atan2(w.x,dy); Y=(2*R*w.y-w.x*w.x-w.y*w.y)/(R+rho); sc=min(1.0f,max(rho,0.02f)*p.kappa); }
  if(p.twist!=0) X=X+p.twist*w.z; if(p.wave>0) Y=Y-p.wave*sin(p.wavek*w.z-p.t*3.0f)*cos(X*0.03f); c=V3(X,Y,w.z); }
static inline Bld bld(const uniform CityP &p,int ix,int iz){ Bld b; uint h=lat2(ix,iz); b.id=h; float r1=u01(h*0x9E3779B1U),r2=u01(hashu(h)),r3=u01(hashu(h+1)),r4=u01(hashu(h+2)),r5=u01(hashu(h+3));
  float n=0.5f+0.5f*vnoise(V2(ix*0.23f+3.1f,iz*0.19f)); float near=exp(-sqr((ix+0.5f)*0.16f)); float hh=5+16*r1*r1+(26*n*n*n+12*near)*(0.35f+r2)+(r3>0.93f?26.0f*r4:0.0f); 
  float ph=(iz+0.5f)*PITCH; hh*=1+p.pulse*exp(-sqr((ph-p.pulsew)*0.045f)); hh=min(hh*p.hscale,p.hmax*(0.55f+0.45f*r2)); b.h=hh; b.a=1.75f+0.95f*r3; b.b=1.75f+0.95f*r4; b.h1=hh*(0.45f+0.3f*r5); b.h2=hh*(0.80f+0.12f*r1); b.s1=r2<0.55f?0.80f-0.18f*r4:1.0f; b.s2=b.s1*(r5<0.6f?0.62f:0.9f); b.kind=r5; b.tw=(r4>0.86f&&hh>18)?0.028f:0.0f; return b; }
static inline float box3(float x,float y,float z,float a,float h,float b){ float qx=abs(x)-a,qy=y-h,qz=abs(z)-b; return sqrt(sqr(max(qx,0.0f))+sqr(max(qy,0.0f))+sqr(max(qz,0.0f)))+min(max(qx,max(qy,qz)),0.0f); }
static inline float menger(vec3 q,float s,uniform int it){ // recursive cuts in a unit-ish block
  float d=-1e9f; float k=s; for(uniform int i=0;i<it;i++){ float ax=abs(q.x*k-2*floor(q.x*k*0.5f+0.5f)),ay=abs(q.y*k-2*floor(q.y*k*0.5f+0.5f)),az=abs(q.z*k-2*floor(q.z*k*0.5f+0.5f)); float rx=abs(1-3*ax),ry=abs(1-3*ay),rz=abs(1-3*az); float c=(min(max(rx,ry),min(max(ry,rz),max(rz,rx)))-1)/(3*k); d=max(d,c); k*=3; } return d; }
static inline float mapc(const uniform CityP &p,vec3 c,Bld b,int ix,int iz){ float x=c.x-(ix+0.5f)*PITCH,z=c.z-(iz+0.5f)*PITCH,y=c.y; float d;
  if(b.kind>0.90f){ float r=sqrt(x*x+z*z)-b.a*0.98f; float qy=y-b.h; d=sqrt(sqr(max(r,0.0f))+sqr(max(qy,0.0f)))+min(max(r,qy),0.0f); }
  else { float X=x,Z=z; if(b.tw>0){ float a=y*b.tw; rot(X,Z,a); } d=min(box3(X,y,Z,b.a,b.h1,b.b),min(box3(X,y,Z,b.a*b.s1,b.h2,b.b*b.s1),box3(X,y,Z,b.a*b.s2,b.h,b.b*b.s2))); if(b.kind<0.22f&&b.h>16) d=min(d,box3(x,y,z,0.07f,b.h*1.16f,0.07f)); }
  if(p.morph>0){ float m=menger(V3(c.x*0.125f,c.y*0.125f+0.5f,c.z*0.125f),1.0f,4)*8.0f; d=max(d-1.35f*p.morph,m-(1-p.morph)*1.6f); }
  return d; }
static inline float win(float u,float v,float fu,float fv,uint id,float lit,vec3 &col){ // filtered window grid
  float gu=u*2.1f,gv=v*2.6f; int iu=(int)floor(gu),iv=(int)floor(gv); uint h=lat3(iu,iv,(int)(id&0xFFFF)); float r=u01(h),r2=u01(hashu(h)); uint fh=lat2(iv,(int)(id>>7&0xFFFF)); float fl=u01(fh); float on=r<lit*(fl<0.14f?1.9f:1.0f)?1.0f:0.0f; if(fl>0.965f) on=0;
  float wu=fu*2.1f,wv=fv*2.6f; float mu=sat((0.36f-abs(gu-iu-0.5f))/max(wu,0.04f)+0.5f),mv=sat((0.30f-abs(gv-iv-0.5f))/max(wv,0.04f)+0.5f); float k=smooth(1.6f,0.5f,max(wu,wv)); float m=mix(0.17f*lit*(0.4f+1.6f*u01(hashu(id+77))),on*mu*mv*(0.35f+1.5f*r2),k);
  float tc=u01(h<<11); col=tc<0.60f?V3(1.0f,0.66f,0.33f):(tc<0.82f?V3(1.0f,0.88f,0.70f):V3(0.55f,0.78f,1.0f)); col=mix(V3(1.0f,0.74f,0.46f),col,k); return m; }
static inline vec3 neonc(uint h){ float r=u01(h); return r<0.28f?V3(0.10f,0.75f,1.0f):(r<0.50f?V3(1.0f,0.12f,0.55f):(r<0.68f?V3(1.0f,0.55f,0.12f):(r<0.85f?V3(0.45f,0.25f,1.0f):V3(0.15f,1.0f,0.65f)))); }
static inline vec3 fogc(const uniform CityP &p,vec3 c){ float n=0.5f+0.5f*vnoise(V2(c.x*0.021f+7.0f,c.z*0.021f)); vec3 g=mix(V3(1.0f,0.42f,0.16f),V3(0.34f,0.36f,1.0f),smooth(0.30f,0.75f,n)); return g*exp(-max(c.y,0.0f)*0.075f)*1.0f+UV3(p.fogcol)*0.55f; }
static inline float cars(const uniform CityP &p,float x,float z,float w,vec3 &col,float foot){ // x across the road (−1.3..1.3)
  float s=x>0?1.0f:-1.0f; float ax=abs(x); float lane=ax<0.62f?0.34f:0.92f; float L=5.2f; float ln=floor(ax<0.62f?0.0f:1.0f); float q=(z*s-p.t*p.speed*(8.0f+3.0f*ln)+w*37.0f)/L; float iq=floor(q); uint h=lat3((int)iq,(int)(w*3)+(int)ln*7,s>0?1:2); float r=u01(h); float dz=(q-iq-(0.25f+0.5f*r))*L; float dx=ax-lane; float sx=max(0.075f,foot*0.7f),sz=max(0.10f,foot*0.7f); float e=exp(-sqr(dx/sx)*0.7f-sqr(dz/sz)*0.7f)*(0.075f/sx)*(0.10f/sz)*16.0f+0.35f*exp(-sqr(dx*2.6f)-sqr(dz*0.9f)); 
  float on=u01(hashu(h))<0.72f?1.0f:0.0f; col=s>0?V3(1.0f,0.10f,0.045f):V3(1.0f,0.86f,0.66f); return e*on+0.05f; }
static inline vec3 march(const uniform CityP &p,vec3 ro,vec3 rd,float tmax,uniform int steps,uniform bool prim,float jit,uniform float px,float &hitk,vec3 &hp,vec3 &hn,float &refl,vec3 &trans,float &tlen){
  float t=0.02f+jit*0.5f; vec3 col=V3(0); float T=1; hitk=0; refl=0; vec3 c; float sc; float lastd=1;
  for(uniform int i=0;i<steps;i++){ vec3 w=ro+rd*t; tocity(p,w,c,sc); int ix=(int)floor(c.x*(1/PITCH)),iz=(int)floor(c.z*(1/PITCH)); if(p.seam>0){ int m=(int)p.seam; ix=((ix+m)%(2*m)+2*m)%(2*m)-m; float X0=c.x-floor(c.x*(1/PITCH))*PITCH; c.x=ix*PITCH+X0; }
    Bld b=bld(p,ix,iz); float d=mapc(p,c,b,ix,iz); float fx=c.x-ix*PITCH,fz=c.z-iz*PITCH; float db=min(min(fx,PITCH-fx),min(fz,PITCH-fz))+1.25f*(1-p.morph)+0.02f; float dg=c.y; float s=min(min(d,db),dg); if(c.y>p.hmax*1.2f+3) s=max(s,c.y-p.hmax*1.2f); float lim=0.0012f*t+0.004f;
    float st=max(s*sc*0.92f,lim*0.6f); float rhof=p.fog*exp(-max(c.y,0.0f)*0.050f)+p.fog*0.10f; float a=exp(-rhof*st); vec3 fgc=fogc(p,c)*p.glow; if(p.flash>0.002f){ vec3 fl=UV3(p.flp)-c; fgc=fgc+V3(0.55f,0.66f,1.2f)*(p.flash*0.75f*2600.0f/(2600.0f+dot(fl,fl))); } col=col+fgc*(T*(1-a)); T*=a;
    if(d<lim&&d<=dg){ hitk=1; break; } if(dg<lim){ hitk=2; break; } t+=st; if(t>tmax||T<0.012f) break; }
  trans=V3(T); tlen=t; if(hitk==0){ hp=c; if(t<tmax&&T>0.012f){ col=col+fogc(p,c)*(T*p.glow*0.8f); trans=V3(0); } return col; } 
  hp=c; int ix=(int)floor(c.x*(1/PITCH)),iz=(int)floor(c.z*(1/PITCH)); Bld b=bld(p,ix,iz); float foot=t*px; vec3 e=V3(0);
  if(hitk==1){ uniform float ee=0.02f; float d0=mapc(p,c,b,ix,iz); vec3 n=normalize(V3(mapc(p,c+V3(ee,0,0),b,ix,iz)-d0,mapc(p,c+V3(0,ee,0),b,ix,iz)-d0,mapc(p,c+V3(0,0,ee),b,ix,iz)-d0)); hn=n; float lx=c.x-(ix+0.5f)*PITCH,lz=c.z-(iz+0.5f)*PITCH; float u=abs(n.x)>abs(n.z)?c.z:c.x; if(b.kind>0.90f) u=atan2(lx,lz)*b.a; float sl=1/max(abs(n.y),0.0f+1e-3f); 
    float cosv=max(abs(dot(rd,n)),0.08f); if(abs(n.y)<0.6f){ vec3 wc; float lit=0.18f+0.45f*sqr(u01(hashu(b.id+9))); float m=win(u,c.y,foot/cosv,foot*1.2f,b.id,lit,wc); e=wc*(m*1.9f);
        // LED edges, crowns and media walls
        float r=u01(hashu(b.id+21)); vec3 nc=neonc(hashu(b.id+33)); if(r<0.26f){ float ex=min(abs(abs(lx)-b.a),abs(abs(lz)-b.b)); float cor=max(abs(abs(lx)-b.a),abs(abs(lz)-b.b)); e=e+nc*(p.neon*5.0f*smooth(0.16f+foot,0.03f,cor)); } if(r>0.70f){ float cr=smooth(b.h*0.95f,b.h*0.985f,c.y); e=e+nc*(p.neon*2.4f*cr); }
        if(r>0.40f&&r<0.50f&&c.y>b.h*0.35f&&c.y<b.h*0.72f){ float q=fbm(V3(u*0.9f,c.y*0.5f-p.t*1.1f,p.t*0.35f+u01(b.id)*50),3); vec3 mc=mix(nc,neonc(hashu(b.id+55)),smooth(-0.2f,0.25f,q)); float ln=0.6f+0.4f*sin(c.y*22.0f); e=e+mc*(p.neon*(0.45f+2.4f*sat(q+0.25f))*ln); } }
    else { float bl=0.5f+0.5f*sin(p.t*3.0f+u01(b.id)*TAU); if(b.h>22) e=e+V3(1.0f,0.06f,0.03f)*(2.0f*bl*bl*smooth(0.5f,0.05f,sqrt(lx*lx+lz*lz))); e=e+UV3(p.fogcol)*0.05f; }
    float fr=0.05f+0.75f*pow(1-cosv,5.0f); refl=abs(n.y)<0.6f?fr:0.02f; vec3 amb=mix(V3(1.0f,0.45f,0.20f)*0.16f*exp(-c.y*0.10f),UV3(p.fogcol)*0.12f,0.5f); e=e+amb*(0.10f+0.25f*max(n.y,0.0f)); if(p.flash>0.002f){ vec3 fl=UV3(p.flp)-c; float fd=dot(fl,fl); e=e+V3(0.62f,0.74f,1.25f)*(p.flash*(0.012f+1.15f*max(dot(n,fl)*rsqrt(fd),0.0f)*5200.0f/(5200.0f+fd))); }
    if(p.morph>0){ float ed=abs(menger(V3(c.x*0.125f,c.y*0.125f+0.5f,c.z*0.125f)+n*0.012f,1.0f,4)*8.0f); vec3 gc=mix(V3(1.0f,0.50f,0.14f),V3(0.25f,0.55f,1.0f),smooth(-0.3f,0.3f,vnoise(V2(c.x*0.05f,c.z*0.03f)))); e=mix(e,e*0.35f+gc*(1.9f*sqr(smooth(0.085f,0.0f,ed))),p.morph); } }
  else { hn=V3(0,1,0); float fx=c.x-floor(c.x*(1/PITCH)+0.5f)*PITCH,fz=c.z-floor(c.z*(1/PITCH)+0.5f)*PITCH; vec3 cc; float w1=floor(c.x*(1/PITCH)+0.5f),w2=floor(c.z*(1/PITCH)+0.5f); 
    if(abs(fx)<1.35f){ float k=cars(p,fx,c.z,w1,cc,foot); e=e+cc*(k*2.6f); } if(abs(fz)<1.35f){ float k=cars(p,fz,c.x,w2+100,cc,foot); e=e+cc*(k*2.2f); } 
    float lx=abs(abs(fx)-1.5f),lz2=c.z-floor(c.z*0.5f+0.5f)*2.0f; float lamp=exp(-sqr(lx*1.6f)-sqr(lz2*1.1f)); e=e+V3(1.0f,0.58f,0.25f)*(0.35f*lamp); refl=0.10f+0.55f*pow(1-abs(rd.y),4.0f); refl*=0.45f+0.55f*smooth(-0.2f,0.25f,vnoise(V2(c.x*0.8f,c.z*0.8f))); }
  col=col+e*T; return col; }
export void city_tile(const uniform CityP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[],uniform float mv[]){
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H,px=2.0f/(p.H*p.cam.focal);
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float t0=0;
    for(uniform int s=0;s<p.spp;s++){ float jx=fract(ign(x,y,p.frame)+0.754877666f*s),jy=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s); jx=(jx<0.5f?sqrt(2*jx)-1:1-sqrt(2-2*jx))*0.8f+0.5f; jy=(jy<0.5f?sqrt(2*jy)-1:1-sqrt(2-2*jy))*0.8f+0.5f; 
      vec3 rd=camray(p.cam,((x+jx)*2.0f/p.W-1)*asp,1-(y+jy)*2.0f/p.H); vec3 ro=UV3(p.cam.pos); float tl; float hk,rf; vec3 hp,hn,tr; vec3 c=march(p,ro,rd,420.0f,260,true,ign(x+5.0f,y+71.0f,p.frame+s),px,hk,hp,hn,rf,tr,tl); if(s==0) t0=tl; if(p.endl>0){ float ax=max(dot(rd,UV3(p.cam.f)),0.0f); c=c+V3(1.0f,0.74f,0.42f)*(p.endl*(70.0f*pow(ax,2600.0f*p.shrink)+9.0f*pow(ax,300.0f*p.shrink)+1.3f*pow(ax,44.0f*p.shrink)+0.16f*pow(ax,6.0f*p.shrink))*2.2f); }
      if(hk>0&&rf>0.03f&&p.kappa<0.004f){ vec3 n=hn; if(hk>1.5f){ n=normalize(n+V3(vnoise(V2(hp.x*3.1f,hp.z*3.1f))*0.030f,0,vnoise(V2(hp.x*3.1f+9.0f,hp.z*3.1f))*0.030f)); } vec3 r=reflect(rd,n); float k2,r2; vec3 p2,n2,t2; float tl2; vec3 c2=march(p,hp+hn*0.05f,r,90.0f,44,false,0.5f,px*6.0f,k2,p2,n2,r2,t2,tl2); c=c+c2*(tr*rf); }
      if(hk==0){ // storm deck lit from below
        if(p.kappa<0.0005f&&rd.y>0.01f){ float tt=(p.skyh-ro.y)/rd.y; vec3 q=ro+rd*tt; float n=fbm(V3(q.x*0.010f,q.z*0.010f,p.t*0.05f),5); float cl=smooth(-0.35f,0.5f,n); vec3 sk=(V3(0.42f,0.20f,0.16f)*0.30f+UV3(p.fogcol)*0.35f)*(0.35f+0.9f*cl)+V3(0.75f,0.82f,1.3f)*(p.flash*(0.25f+2.2f*cl*cl)); c=c+sk*tr*exp(-tt*0.0016f); } }
      float l=max(c.x,max(c.y,c.z)); acc=acc+c*(1/(1+l*0.05f)); }
    acc=acc*(p.expo/p.spp); int i=y*p.W+x; out[i]+=acc.x; out[N+i]+=acc.y; out[2*N+i]+=acc.z; float vx,vy; vec3 rd=camray(p.cam,((x+0.5f)*2.0f/p.W-1)*asp,1-(y+0.5f)*2.0f/p.H); motionv(p.camA,p.camB,UV3(p.cam.pos)+rd*t0,p.W,p.H,vx,vy); mv[i]=vx; mv[N+i]=vy; } }
