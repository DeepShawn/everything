// fractal.ispc -- one short formula, endless architecture.
#include "common.isph"
struct FracP { Cam cam,camA,camB; int W,H,frame,spp; int kind,iters; float par[8]; float sun[3]; float suncol[3]; float skyc[3]; float fogc[3]; float fog; float t; float expo; float eps; float maxd; float glow; float ao; float gold; float pal; float shaft; float lamp; float lampcol[3]; float endglow; float steps; float shadow; float edge; float rim[3]; float rimcol[3]; float zend; float open; const uniform float *uniform bg; float hue; int nw; float wr[10]; float wa[10]; float wp[30]; float wc[30]; float irid; };
static inline float de(const uniform FracP &p,vec3 q,vec3 &trap){ float d; trap=V3(1e9f);
  if(p.kind==0){ // pseudo-Kleinian: box fold + sphere inversion
    uniform vec3 C=UV3(p.par[0],p.par[1],p.par[2]); uniform float S=p.par[3]; float k=1; for(uniform int i=0;i<p.iters;i++){ q=V3(2*clamp(q.x,-C.x,C.x)-q.x,2*clamp(q.y,-C.y,C.y)-q.y,2*clamp(q.z,-C.z,C.z)-q.z); float r2=dot(q,q); float m=max(S/r2,1.0f); q=q*m; k*=m; q=q+UV3(p.par[4],p.par[5],p.par[6]); trap=vmin(trap,V3(abs(q.x),r2,abs(q.z))); }
    float rxy=sqrt(q.x*q.x+q.y*q.y); d=0.5f*max(rxy-p.par[7],abs(rxy*q.z)*rsqrt(dot(q,q)))/k; }
  else if(p.kind==1){ // Apollonian packing on a torus
    float s=1; float zz=q.z; for(uniform int i=0;i<p.iters;i++){ q=V3(-1+2*fract(0.5f*q.x+0.5f),-1+2*fract(0.5f*q.y+0.5f),-1+2*fract(0.5f*q.z+0.5f)); float r2=dot(q,q); trap=vmin(trap,V3(abs(q.x),r2,abs(q.z))); float k=p.par[0]/r2; q=q*k; s*=k; } d=0.25f*abs(q.y)/s; if(p.zend<1e5f) d=max(d,zz-p.zend); }
  else { // Mandelbox
    vec3 z=q; float dr=1; uniform float sc=p.par[0],mr=p.par[1]; for(uniform int i=0;i<p.iters;i++){ z=V3(2*clamp(z.x,-1.0f,1.0f)-z.x,2*clamp(z.y,-1.0f,1.0f)-z.y,2*clamp(z.z,-1.0f,1.0f)-z.z); float r2=dot(z,z); trap=vmin(trap,V3(abs(z.x),r2,abs(z.z))); float m=clamp(max(mr/r2,mr),0.0f,1.0f)/mr; z=z*(m*sc)+q; dr=dr*m*abs(sc)+1; } d=(length(z)-abs(sc-1))/dr-pow((float)abs(sc),1.0f-p.iters); }
  return d; }
static inline float shadow(const uniform FracP &p,vec3 q,vec3 l,float e,float md){ float t=e*3,r=1; vec3 tr; for(uniform int i=0;i<40;i++){ float d=de(p,q+l*t,tr); r=min(r,10.0f*d/t); if(r<0.01f||t>md) break; t+=clamp(d,e,0.30f); } return sat(r)*sat(r); }
// single scattering from a point light in thin mist, closed form
static inline float inscat(vec3 ro,vec3 rd,float t,uniform vec3 L){ vec3 q=ro-L; float b=dot(rd,q),c=dot(q,q); float s=rsqrt(max(c-b*b,2e-5f)); return s*(atan((t+b)*s)-atan(b*s)); }
static inline float vis_(const uniform FracP &p,vec3 q,vec3 l,float md){ float t=0.004f,r=1; vec3 tr; for(uniform int i=0;i<22;i++){ float d=de(p,q+l*t,tr); r=min(r,14.0f*d/t); if(r<0.02f||t>md) break; t+=clamp(d*1.15f,0.004f,0.4f); } return sat(r); }
static inline float shafts(const uniform FracP &p,vec3 ro,vec3 rd,float t,uniform vec3 L,uniform int n,float jit){ vec3 q=L-ro; float del=dot(q,rd); float D2=max(dot(q,q)-del*del,1e-5f); float D=sqrt(D2); float a=atan(-del/D),b=atan((t-del)/D); float s=0; for(uniform int i=0;i<n;i++){ float th=mix(a,b,(i+jit)/n); float x=del+D*tan(th); vec3 P=ro+rd*x; vec3 l=L-P; float dl=max(length(l),1e-4f); s+=vis_(p,P,l/dl,dl*0.97f); } return s*(b-a)/(n*D); }
static inline vec3 abalone(float a){ return V3(0.30f+0.32f*cos(a),0.36f+0.32f*cos(a+1.15f),0.56f+0.40f*cos(a+1.95f)); } // rose gold - violet - deep blue - cyan
struct Hit { float t; vec3 q,n,tr; int n_; bool ok; };
static inline Hit tracef(const uniform FracP &p,vec3 ro,vec3 rd,uniform int MS,float maxd,float eb){ Hit h; h.ok=false; h.n_=0; float t=0,d=0,pd=1e9f,om=1.2f,st=0; vec3 tr; h.t=maxd;
  for(uniform int i=0;i<MS;i++){ d=de(p,ro+rd*t,tr); if(om>1.0f&&(d+pd)<st){ t-=st-pd; st=pd; om=1; pd=1e9f; continue; } float e=p.eps*(t+eb); if(d<e*0.7f){ h.ok=true; break; } pd=d; st=d*om; t+=st; h.n_++; if(t>maxd) break; }
  h.t=min(t,maxd); h.q=ro+rd*t; h.tr=tr; return h; }
static inline vec3 shade(const uniform FracP &p,vec3 ro,vec3 rd,Hit &h,float eb,uniform bool full,float &mir){
  float t=h.t; vec3 q=h.q; float e=p.eps*(t+eb); vec3 tt; float s=e*0.75f; float a=de(p,q+V3(s,-s,-s),tt),b=de(p,q+V3(-s,-s,s),tt),cc=de(p,q+V3(-s,s,-s),tt),dd=de(p,q+V3(s,s,s),tt); vec3 n=normalize(V3(a-b-cc+dd,-a-b+cc+dd,-a+b-cc+dd)); h.n=n;
  float ao=0,sc=1; for(uniform int k=1;k<=5;k++){ float hr=e*2.5f*k*k+0.0008f*k; float dk=de(p,q+n*hr,tt); ao+=(hr-dk)*sc/hr*0.32f; sc*=0.82f; } ao=sat(1-ao*p.ao)*(1-h.n_*0.0045f); ao=max(ao,0.0f);
  float y=sat(sqrt(h.tr.y)); float gold=smooth(0.50f,0.24f,y); mir=p.gold*smooth(0.34f,0.66f,y); // filigree is gold, the big discs are black mirrors
  vec3 alb=mix(V3(0.020f,0.030f,0.045f),mix(mix(V3(1.0f,0.56f,0.17f),V3(0.95f,0.42f,0.30f),p.hue),mix(V3(1.0f,0.80f,0.50f),V3(0.80f,0.86f,1.0f),p.hue),sat(h.tr.x*1.5f)),gold); alb=mix(alb,V3(0.85f,0.16f,0.07f),p.pal*gold*smooth(0.22f,0.05f,h.tr.z));
  vec3 c=V3(0); float nv=max(-dot(n,rd),0.02f); vec3 r=reflect(rd,n); float th=6.2831853f*(nv*1.55f+0.55f*h.tr.z+0.35f*y+p.t*0.06f); vec3 film=abalone(th); film=vmax(film,V3(0.0f)); film=mix(film,film*film*1.7f,0.6f); float en=p.irid*(1-gold)*(0.18f+0.82f*pow(max(1-nv,0.0f),1.6f)); alb=alb+film*(0.16f*en);
  vec3 L=UV3(p.sun)-q; float d2=dot(L,L); float dl=sqrt(d2); L=L/dl; float nl=max(dot(n,L),0.0f); float sh=1; if(full&&nl>0.001f) sh=shadow(p,q+n*e*2,L,e,dl*0.96f); vec3 hv=normalize(L-rd); float nh=max(dot(n,hv),0.0f); float sp=mix(pow(max(nh,0.0f),220.0f)*2.0f,pow(max(nh,0.0f),26.0f)*0.9f+pow(max(nh,0.0f),150.0f)*3.2f,gold); float fall=p.lamp/(0.015f+d2);
  c=(alb*(nl*mix(0.85f,0.42f,gold))+mix(V3(1.0f),alb,gold)*(sp*(0.6f+1.5f*gold)))*UV3(p.lampcol)*(fall*sh); c=c+film*(en*(0.10f+pow(max(nh,0.0f),14.0f)*1.6f)*fall*sh)*UV3(p.lampcol);
  vec3 env=mix(UV3(p.fogc),UV3(p.skyc),smooth(-0.5f,0.8f,r.y)); c=c+(alb*(0.35f+0.65f*(0.5f+0.5f*n.y))*UV3(p.skyc)*0.75f+env*alb*gold*0.9f+env*(0.05f+0.6f*pow(max(1-nv,0.0f),5.0f))*0.6f+film*env*(en*1.6f))*ao;
  { vec3 l2=UV3(p.rim)-q; float r2=dot(l2,l2); l2=l2*rsqrt(r2); float n2=max(dot(n,l2),0.0f); float h2=max(dot(n,normalize(l2-rd)),0.0f); c=c+(alb*(0.35f*n2)+mix(V3(1.0f),V3(0.85f),gold)*(pow(max(h2,0.0f),46.0f)*0.9f*(0.25f+0.75f*gold)))*UV3(p.rimcol)*(ao/(0.05f+r2)); }
  float cre=smooth(0.13f,0.0f,min(h.tr.x,h.tr.z))*smooth(0.75f,0.3f,y); c=c+mix(V3(1.0f,0.36f,0.07f),V3(0.10f,0.50f,1.0f),smooth(0.10f,0.55f,h.tr.y))*(p.edge*cre*(0.15f+0.85f*ao)); // light leaking from the finest crevices
  float fine=smooth(0.30f,0.02f,min(h.tr.x,h.tr.z))*smooth(0.80f,0.35f,y);
  for(uniform int k=0;k<p.nw;k++){ vec3 w=UV3(&p.wp[3*k])-q; float wd=length(w); float x=p.wr[k]-wd; float E=x<0?exp(-x*x*900.0f):exp(-x*2.6f)*0.55f+exp(-x*13.0f)*0.75f; if(E>0.004f){ w=w*(1/max(wd,1e-4f)); float wl=max(dot(n,w),0.0f); float wh=pow(max(dot(n,normalize(w-rd)),0.0f),38.0f); float front=x<0?E:exp(-x*13.0f); c=c+UV3(&p.wc[3*k])*(p.wa[k]*((2.4f*cre+1.0f*fine)*E*(0.25f+0.75f*ao)+(0.55f*wl*(0.2f+0.8f*gold)+wh*3.0f)*front*ao))+film*(p.wa[k]*en*front*1.6f); } }
  return c; }
static inline vec3 shells(const uniform FracP &p,vec3 ro,vec3 rd,float tm){ vec3 c=V3(0); for(uniform int k=0;k<p.nw;k++){ vec3 q=UV3(&p.wp[3*k])-ro; float b=dot(q,rd); float d2=dot(q,q)-b*b; uniform float R=p.wr[k]; float h2=R*R-d2; if(h2>-0.004f*R){ float hh=sqrt(max(h2,0.0f)); float col=max(R*rsqrt(max(h2,0.0f)+0.010f*R*R+1e-5f)-0.75f,0.0f)*smooth(-0.004f*R,0.004f*R,h2); float t1=b-hh; float t2=b+hh; float v=(t1>0.02f&&t1<tm?1.0f:0.0f)+(t2>0.02f&&t2<tm?0.35f:0.0f); c=c+UV3(&p.wc[3*k])*(p.wa[k]*col*v); } } return c; }
export void frac_tile(const uniform FracP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[],uniform float mv[]){
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H; uniform vec3 Lp=UV3(p.sun);
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float t0=0; vec3 ro=UV3(p.cam.pos);
    for(uniform int s=0;s<p.spp;s++){ float jx=fract(ign(x,y,p.frame)+0.754877666f*s)-0.5f,jy=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s)-0.5f; vec3 rd=camray(p.cam,((x+0.5f+jx)*2.0f/p.W-1)*asp,1-(y+0.5f+jy)*2.0f/p.H); 
      Hit h=tracef(p,ro,rd,(uniform int)p.steps,p.maxd,0.02f); vec3 c=UV3(p.fogc); float vis=exp(-h.t*p.fog); if(p.open>0&&!h.ok){ int bi=y*p.W+x; vec3 bc=V3(p.bg[bi],p.bg[N+bi],p.bg[2*N+bi]); c=mix(c,bc,p.open); vis=mix(vis,1.0f,p.open); } 
      if(h.ok){ float mir; c=shade(p,ro,rd,h,0.02f,true,mir); float nv=max(-dot(h.n,rd),0.0f); float fr=mir*(0.30f+0.70f*pow(max(1-nv,0.0f),3.0f)); 
        if(fr>0.03f){ vec3 r=reflect(rd,h.n); float e=p.eps*(h.t+0.02f); Hit g=tracef(p,h.q+h.n*e*3,r,56,p.maxd*0.6f,h.t); vec3 rc=UV3(p.fogc); if(g.ok){ float m2; rc=shade(p,h.q,r,g,h.t,false,m2); rc=mix(UV3(p.fogc),rc,exp(-g.t*p.fog)); } rc=rc+UV3(p.lampcol)*(inscat(h.q,r,g.t,Lp)*p.shaft); float t3=6.2831853f*(nv*1.55f+0.55f*h.tr.z+p.t*0.06f); vec3 fl=vmax(abalone(t3),V3(0.03f)); c=c*(1-fr*0.6f)+rc*mix(V3(1.0f),fl*2.0f,0.75f*p.irid)*(fr*1.7f); } }
      c=mix(UV3(p.fogc),c,vis); c=c+UV3(p.lampcol)*(shafts(p,ro,rd,h.t,Lp,3,fract(ign(x+31.0f,y+7.0f,p.frame)+0.61803f*s))*p.shaft); if(p.nw>0) c=c+shells(p,ro,rd,h.t)*(0.030f*(1-0.8f*p.open));
      { vec3 q=Lp-ro; float b=dot(q,rd); if(b>0&&b<h.t+0.02f){ float d2=max(dot(q,q)-b*b,0.0f); float rr=p.endglow*max(b,0.02f); c=c+UV3(p.lampcol)*(14.0f*exp(-d2/(rr*rr))+0.0010f*p.glow/(d2/(b*b)+0.0004f)); } } // the pixel itself
      if(s==0) t0=h.t; float l=max(c.x,max(c.y,c.z)); acc=acc+c*(1/(1+l*0.05f)); }
    acc=acc*(p.expo/p.spp); int i=y*p.W+x; out[i]+=acc.x; out[N+i]+=acc.y; out[2*N+i]+=acc.z; float vx,vy; vec3 rd=camray(p.cam,((x+0.5f)*2.0f/p.W-1)*asp,1-(y+0.5f)*2.0f/p.H); motionv(p.camA,p.camB,ro+rd*t0,p.W,p.H,vx,vy); mv[i]=vx; mv[N+i]=vy; } }
export uniform float frac_de(const uniform FracP &p,uniform float x,uniform float y,uniform float z){ vec3 t; float d=de(p,V3(x,y,z),t); return extract(d,0); }
