// hole.ispc -- a Schwarzschild black hole. Every pixel integrates null geodesics (r_s = 1) through a volumetric disc.
#include "common.isph"
struct HoleP { Cam cam; float t; int W,H,frame,spp; float eps; /* r_cam-1 when hovering at the horizon */ int hover; float disc; float doppler; float rout; float gain; float skygain; float turb; float stars; float shutter; float vel[3]; const float *sky; int sw,sh; float skyrot; float dens; float heat; float expo; float plan[4]; float sun; float fine; float pad; float wave[3],wavea[3]; float jet,jetfront,jett,jetw; float *occ; float jettail,jethead; };
// noise periodic in y
static inline float npy(vec3 p,uniform int per,uniform int salt){
  float fx=floor(p.x),fy=floor(p.y),fz=floor(p.z); int ix=(int)fx,iy=(int)fy,iz=(int)fz+salt*131; float x=p.x-fx,y=p.y-fy,z=p.z-fz; iy=iy%per; iy=iy<0?iy+per:iy; int iy1=iy+1==per?0:iy+1;
  float u=x*x*(3-2*x),v=y*y*(3-2*y),w=z*z*(3-2*z);
  float a=mix(grd(lat3(ix,iy,iz),x,y,z),grd(lat3(ix+1,iy,iz),x-1,y,z),u), b=mix(grd(lat3(ix,iy1,iz),x,y-1,z),grd(lat3(ix+1,iy1,iz),x-1,y-1,z),u);
  float c=mix(grd(lat3(ix,iy,iz+1),x,y,z-1),grd(lat3(ix+1,iy,iz+1),x-1,y,z-1),u), d=mix(grd(lat3(ix,iy1,iz+1),x,y-1,z-1),grd(lat3(ix+1,iy1,iz+1),x-1,y-1,z-1),u);
  return mix(mix(a,b,v),mix(c,d,v),w); }
static inline float discnoise(float r,float ph,float y,uniform int salt){ // streaks sheared along the orbit
  float n=0; float u=ph*(1.0f/TAU); float lr=r*1.35f;
  float w=npy(V3(lr*0.6f,u*6,y*0.7f),6,salt+9); lr+=w*0.55f;
  n+=0.50f*npy(V3(lr*1.0f,u*9,y),9,salt); n+=0.32f*npy(V3(lr*2.7f,u*17,y*1.3f),17,salt+1); n+=0.22f*npy(V3(lr*6.3f,u*34,y*1.7f),34,salt+2); n+=0.17f*npy(V3(lr*14.0f,u*62,y*2.0f),62,salt+3); n+=0.11f*npy(V3(lr*31.0f,u*118,y*2.5f),118,salt+4); return n; }
static inline vec3 skyc(const uniform HoleP &p,vec3 d,float px){ // baked galaxy panorama + analytic point stars (stretched into arcs by the lens)
  float th=atan2(d.z,d.x)*(1.0f/TAU)+0.5f+p.skyrot; th=th-floor(th); float v=acos(clamp(d.y,-1.0f,1.0f))*(1.0f/PI); float fx=th*p.sw-0.5f,fy=clamp(v*p.sh-0.5f,0.0f,p.sh-1.001f); int ix=(int)floor(fx),iy=(int)fy; float a=fx-ix,b=fy-iy; int x0=ix<0?ix+p.sw:ix; x0=x0>=p.sw?x0-p.sw:x0; int x1=x0+1>=p.sw?0:x0+1; int o0=(iy*p.sw+x0)*3,o1=(iy*p.sw+x1)*3,o2=o0+p.sw*3,o3=o1+p.sw*3; vec3 c;
  #pragma ignore warning(perf)
  c.x=mix(mix(p.sky[o0],p.sky[o1],a),mix(p.sky[o2],p.sky[o3],a),b);
  #pragma ignore warning(perf)
  c.y=mix(mix(p.sky[o0+1],p.sky[o1+1],a),mix(p.sky[o2+1],p.sky[o3+1],a),b);
  #pragma ignore warning(perf)
  c.z=mix(mix(p.sky[o0+2],p.sky[o1+2],a),mix(p.sky[o2+2],p.sky[o3+2],a),b); c=c*p.skygain;
  vec3 ad=vabs(d); int face; float m,s,t; if(ad.x>ad.y&&ad.x>ad.z){ face=d.x>0?0:1; m=ad.x; s=d.y; t=d.z; } else if(ad.y>ad.z){ face=d.y>0?2:3; m=ad.y; s=d.x; t=d.z; } else { face=d.z>0?4:5; m=ad.z; s=d.x; t=d.y; } s=s/m; t=t/m;
  for(uniform int L=0;L<2;L++){ uniform float G=L==0?46.0f:120.0f; float gx=(s+1)*G,gy=(t+1)*G; int cx=(int)floor(gx),cy=(int)floor(gy); uint h=lat3(cx,cy,face*7+L*50+1); float u=u01(h*0x9E3779B1U); float dx=gx-cx-(0.15f+0.7f*u01(h<<9)),dy=gy-cy-(0.15f+0.7f*u01(hashu(h))); float rad=max(px*G*1.1f,0.012f*(L==0?1.0f:1.6f)); float r2=(dx*dx+dy*dy)/(rad*rad);
    if(r2<9){ float b2=pow(u,L==0?34.0f:16.0f)*(L==0?60.0f:7.0f); c=c+blackbody(3200.0f+13000.0f*u01(hashu(h+5))*u01(hashu(h+6)))*(p.stars*b2*exp(-r2)*min(1.0f,sqr(0.012f/rad*1.2f)+0.15f)); } }
  return c; }
static inline vec3 trace(const uniform HoleP &p,vec3 x,vec3 v,float jit,float pxa,varying float &tau1,varying float &tau2){ // x: position, v: coordinate velocity with E=1
  vec3 hv=cross(x,v); float h2=dot(hv,hv), Lz=hv.y; vec3 col=V3(0); float T=1; float Tj=1; vec3 a=x*(-1.5f*h2/(sqr(dot(x,x))*length(x))); bool esc=false; int nc=0; tau1=0; tau2=0; uniform float rin=2.9f; uniform float tm=p.t; float seg=jit;
  uniform float P=9.0f; uniform float f1=fract(tm/P), f2=fract(tm/P+0.5f); uniform float w1=1-abs(2*f1-1), w2=1-w1; uniform float t1=(f1-0.5f)*P,t2=(f2-0.5f)*P; uniform int s1=(int)floor(tm/P)*2, s2=(int)floor(tm/P+0.5f)*2+1; uniform float wn=1/sqrt(w1*w1+w2*w2);
  for(uniform int i=0;i<420;i++){ float r2=dot(x,x); float r=sqrt(r2); if(r<1.003f&&dot(x,v)<0) break; if(r>30.0f&&dot(x,v)>0){ esc=true; break; }
    float dt=0.075f*r*(1-0.45f*smooth(4.0f,1.4f,r)); bool ins=false; float hh=0;
    if(p.disc>0){ float R=sqrt(x.x*x.x+x.z*x.z); hh=0.055f*R*(0.55f+0.45f*smooth(rin,6.0f,R)); float ay=abs(x.y); 
      if(R>rin*0.93f&&R<p.rout*1.06f){ float vy=abs(v.y)+1e-3f; if(ay<2.5f*hh){ ins=true; dt=min(dt,max(0.42f*hh/max(vy,0.10f),0.035f*R*p.fine)); dt=min(dt,0.16f*R); } else { float dy=(ay-2.4f*hh)/vy; dt=min(dt,max(dy,0.03f*R)); } }
      else if(R>=p.rout*1.06f&&ay<4*hh) dt=min(dt,max(R-p.rout,0.25f)); 
      if(ins){ float sr=sat(jit); vec3 q=x+v*(dt*sr); R=sqrt(q.x*q.x+q.z*q.z); float ph=atan2(q.z,q.x); float y=q.y/hh; float Om=sqrt(0.5f/(R*R*R)); // Keplerian shear, two cross-faded noise epochs
          float n=(w1*discnoise(R,ph-Om*t1*p.turb,y,s1)+w2*discnoise(R,ph-Om*t2*p.turb,y,s2))*wn; float env=smooth(rin*0.95f,rin*1.22f,R)*(1-smooth(p.rout*0.55f,p.rout*1.03f,R)); float gap=1-0.55f*exp(-sqr((R-6.9f)*2.6f))-0.4f*exp(-sqr((R-9.4f)*3.4f));
          float den=exp(-y*y*0.9f)*env*gap*max(0.0f,0.40f+2.9f*n); den=den*den*1.45f+den*0.12f; 
          if(den>0.002f){ float g=sqrt(max(1-1.5f/R,0.02f))/max(1+Om*Lz,0.15f); // exact redshift+Doppler for circular orbits
            float Tm=p.heat*pow(rin/R,0.72f)*(0.80f+0.45f*sat(0.5f+n)); float gd=mix(1.0f,g,p.doppler); vec3 em=blackbody(Tm*gd); float I=p.gain*pow(rin/R,2.1f)*pow(gd,3.2f)*(0.25f+1.6f*sqr(sat(0.42f+1.5f*n))); for(uniform int wv=0;wv<3;wv++) if(p.wavea[wv]>0){ float dw=R-p.wave[wv]; float ws=dw>0?exp(-sqr(dw*5.0f)):(0.35f*exp(-sqr(dw*0.62f))+0.65f*exp(-sqr(dw*2.6f))); I*=1+p.wavea[wv]*ws; em=mix(em,V3(0.62f,0.88f,1.50f),sat(ws*p.wavea[wv]*0.12f)*smooth(8.0f,3.5f,R)); }
            float k=den*p.dens*dt/hh*0.30f; float A=exp(-k); int ci=q.y*v.y<0?nc+1:nc; if(ci<=1) tau1+=k; else if(ci==2) tau2+=k; col=col+em*(I*T*(1-A)); T*=A; Tj*=exp(-2.6f*k); if(T<0.01f) break; } } }
    // The jet follows the field lines psi = r^k (1-|cos th|), k = 3/4, that thread the horizon: rho = sqrt(2 psi) names a line, and a line rises as R = rho z^(5/8).
    // Light comes from ridges of a noise field that is carried along those lines and wound up by the rotation of the hole; low down they are spread out like a funnel,
    // higher up they are squeezed into one beam.
    if(p.jet>0){ float ay=abs(x.y); float R=sqrt(x.x*x.x+x.z*x.z); if(ay<p.jetfront+3&&ay>0.10f&&R<1.1f+0.95f*ay){ float wz=pow(max(ay,0.45f),0.625f); float rc=p.jetw*wz;
        if(R<4.0f*rc) dt=min(dt,0.42f*rc); else { float vp=(x.x*v.x+x.z*v.z)/R; if(vp<0) dt=min(dt,max((R-3.6f*rc)/max(-vp,0.05f),0.42f*rc)); if(R<1.25f*wz) dt=min(dt,0.085f*wz); }
        vec3 q=x+v*(dt*jit); ay=abs(q.y); R=sqrt(q.x*q.x+q.z*q.z); float rq=sqrt(R*R+ay*ay); wz=pow(max(ay,0.45f),0.625f); rc=p.jetw*wz; float rho=sqrt(max(2*pow(rq,0.75f)*(1-ay/rq),0.0f)); 
        if(rho<1.45f){ float sg=q.y>0?1.0f:-1.0f; float lz=log(ay+0.35f); float gr=max(1-1/rq,0.0f); float ct=-sg*v.y/length(v); float bm=1/sqr(1-0.45f*ct);
          float amp=p.jet*bm*smooth(p.jetfront,p.jetfront*0.70f-0.4f,ay)*smooth(p.jettail*0.66f-0.3f,p.jettail+0.02f,ay)*exp(-ay*0.028f)/(1+0.040f*ay); float hd=exp(-sqr((ay-p.jetfront*0.80f)/(0.5f+0.09f*p.jetfront)))*p.jethead;
          float tw=sg*(2.9f*lz-1.9f*p.jett); float cs; float sn; sincos(tw,&sn,&cs); float iw=rho/max(R,1e-4f); float fx=(q.x*cs+q.z*sn)*iw; float fz=(q.z*cs-q.x*sn)*iw; float zz=1.35f*lz-1.5f*p.jett+(q.y>0?0.0f:7.0f);
          float n0=pnoise(V3(fx*2.6f,fz*2.6f,zz*0.8f)); fx+=0.10f*n0; fz+=0.10f*pnoise(V3(fx*2.6f+9.0f,fz*2.6f,zz*0.8f)); float n1=pnoise(V3(fx*5.2f+3.0f,fz*5.2f,zz)); float n2=pnoise(V3(fx*11.0f,fz*11.0f+5.0f,zz*1.6f)); float f1=pow(1-abs(n1),14.0f); float f2=pow(1-abs(n2),12.0f);
          float col1=smooth(0.6f,4.2f,ay); float env=exp(-rho*rho*mix(2.0f,9.5f,col1)); float kn=0.55f+0.9f*sat(0.5f+1.1f*pnoise(V3(pow(ay,0.75f)*0.55f-p.jett*2.4f+(q.y>0?0.0f:3.7f),2.5f,7.5f)));
          float fil=(0.85f*f1+0.55f*f2*(0.4f+f1))*env*gr*smooth(0.15f,0.9f,ay); vec3 fc=mix(V3(0.24f,0.50f,1.42f),V3(0.50f,0.34f,1.30f),sat(0.5f+0.9f*n0));
          float d2=sqr(rho/p.jetw); float sp=(exp(-d2*1.15f)+0.17f*exp(-d2*0.22f))*gr*sqr(smooth(0.8f,4.6f,ay))*max(0.42f+0.85f*f1+0.55f*f2+0.45f*n1,0.05f);
          vec3 e=fc*(fil*(0.85f+0.9f*hd)*kn+0.020f*env*gr*col1)+V3(0.80f,0.93f,1.28f)*(4.6f*sp*(kn*kn*1.15f+0.12f+2.4f*hd)); col=col+e*(amp*T*Tj*dt/wz); } } }
    if(p.plan[3]>0){ vec3 q=x-UV3(p.plan); float b=dot(q,v)/dot(v,v); float tt=clamp(-b,0.0f,dt); vec3 c=q+v*tt; if(dot(c,c)<sqr(p.plan[3])){ vec3 n=normalize(c); float li=0.02f+0.9f*max(dot(n,normalize(V3(0)-UV3(p.plan))),0.0f); vec3 alb=mix(V3(0.05f,0.12f,0.30f),V3(0.35f,0.33f,0.28f),smooth(-0.05f,0.25f,fbm(n*3.0f,4))); alb=mix(alb,V3(0.9f),smooth(0.05f,0.35f,fbm(n*5.0f+V3(3.0f),5))); float rim=pow(1-abs(dot(n,normalize(v))),3.0f); col=col+(alb*(li*2.4f)+V3(0.25f,0.5f,1.0f)*(rim*1.4f*(0.1f+li)))*V3(1.0f,0.78f,0.55f)*T; T=0; break; } }
    // velocity Verlet on the exact Schwarzschild null-geodesic orbit equation
    vec3 v2=v+a*(0.5f*dt); float y0=x.y; x=x+v2*dt; if(y0*x.y<0) nc++; float q2=dot(x,x); a=x*(-1.5f*h2*rsqrt(q2)/(q2*q2)); v=v2+a*(0.5f*dt); }
  if(esc&&T>0.01f){ vec3 d=normalize(v); col=col+skyc(p,d,pxa)*T; }
  return col; }
export void hole_tile(const uniform HoleP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[]){
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H; uniform float pxa=2.0f/(p.H*p.cam.focal);
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float o1=0; float o2=0; float r00=u01(hashu((uint)(y*p.W+x)*0x9E3779B1U+(uint)(p.frame*64)*0x7F4A7C15U));
    // light that circled the hole once or twice arrives in rings a few pixels wide: those pixels get many more rays
    int ns=p.spp; { vec3 d0=camray(p.cam,((x+0.5f)*2.0f/p.W-1)*asp,1-(y+0.5f)*2.0f/p.H); uniform vec3 cp=UV3(p.cam.pos); uniform float cr=length(cp); uniform float ff=p.hover?sqrt(p.eps/(1+p.eps)):sqrt(1-1/cr); uniform float rr=p.hover?1+p.eps:cr; float ca=dot(d0,cp)*(1/cr); float b=sqrt(max(1-ca*ca,0.0f))*rr/ff; uniform float pb=1.3f*pxa*rr/ff; uniform int s2=max(p.spp,min(p.spp*6,32)), s1=max(p.spp,min(p.spp*2,16)); if(b>2.592f-pb&&b<2.624f+pb) ns=s2; else if(b>2.56f-pb&&b<2.78f+pb) ns=s1; }
    for(int s=0;s<ns;s++){ float ju=(s+r00)/ns; float jx=fract(ign(x,y,p.frame)+0.754877666f*s), jy=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s); jx=(jx<0.5f?sqrt(2*jx)-1:1-sqrt(2-2*jx))*0.8f+0.5f; jy=(jy<0.5f?sqrt(2*jy)-1:1-sqrt(2-2*jy))*0.8f+0.5f;
      float sx=((x+jx)*2.0f/p.W-1)*asp, sy=1-(y+jy)*2.0f/p.H; vec3 d=camray(p.cam,sx,sy); vec3 c=V3(0); float tA=0; float tB=0; float jt=fract(ign(x+31.0f,y+11.0f,p.frame)+0.618034f*s);
      vec3 pos=UV3(p.cam.pos)+UV3(p.vel)*((jt-0.5f)*p.shutter);
      if(p.hover){ // static observer a hair above the horizon: only a shrinking cone of sky survives
        uniform vec3 up=normalize(UV3(p.cam.pos)); uniform float r=1+p.eps, f=sqrt(p.eps/r); float ca=dot(d,up); vec3 tg=d-up*ca; float sa=length(tg); tg=tg*(1/max(sa,1e-9f)); float b=sa*r/f; if(ca>0&&b<2.5975f||p.eps>0.5f){ vec3 v=up*ca+tg*(sa/f); c=trace(p,up*r,v,ju,pxa,tA,tB); } }
      else { float r=length(pos); vec3 up=pos*(1/r); float f=sqrt(1-1/r); float ca=dot(d,up); vec3 tg=d-up*ca; vec3 v=up*ca+tg*(1/f); c=trace(p,pos,v,ju,pxa,tA,tB); }
      float l=max(c.x,max(c.y,c.z)); c=c*(1/(1+l*0.03f)); acc=acc+c; o1+=exp(-tA); o2+=exp(-tB); }
    acc=acc*(1.0f/ns); int i=y*p.W+x; if(p.occ!=NULL){ p.occ[i]=o1*(1.0f/ns); p.occ[N+i]=o2*(1.0f/ns); } out[i]+=acc.x; out[N+i]+=acc.y; out[2*N+i]+=acc.z; } }
