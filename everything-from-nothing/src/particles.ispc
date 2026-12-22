// particles.ispc -- every point of light in acts 0..2. Positions are closed-form functions of (id, time).
#include "common.isph"
#define MAXB 8192
struct Splats { int n; int idx[MAXB+64]; float r[MAXB+64], g[MAXB+64], b[MAXB+64]; };
struct View { Cam cam; int W,H; int frame; float soft; float tj; float pad[3]; };

// project + thin-lens jitter + tent AA jitter, then append to the batch
static inline void emit(uniform Splats &o,const uniform View &v,vec3 p,vec3 c,uint id){
  vec3 d=p-UV3(v.cam.pos); float z=dot(d,UV3(v.cam.f)); if(z<0.02f) return;
  float iz=1.0f/z; uniform float fp=v.cam.focal*0.5f*v.H; float sx=dot(d,UV3(v.cam.r))*iz*fp, sy=dot(d,UV3(v.cam.u))*iz*fp;
  uint h=hashu(id*0x9E3779B1U+(uint)v.frame*0x7F4A7C15U); uint h2=hashu(h); 
  if(v.cam.aperture>0){ float coc=abs(iz-1.0f/v.cam.focus)*v.cam.aperture*(v.H*(1.0f/1080.0f)); float s,co; uint h3=hashu(h2+7); sincos(TAU*u01(h3),&s,&co); float rr=sqrt(u01(hashu(h3+3)))*coc; sx+=rr*co; sy+=rr*s; }
  sx+=(u01(h)+u01(h<<12)-1.0f)*v.soft; sy+=(u01(h2)+u01(h2<<12)-1.0f)*v.soft;
  int ix=(int)floor(sx+0.5f*v.W), iy=(int)floor(0.5f*v.H-sy);
  if(ix<0||iy<0||ix>=v.W||iy>=v.H) return;
  uniform int n=o.n; int id2=iy*v.W+ix; uniform int k=packed_store_active(&o.idx[n],id2);
  packed_store_active((uniform int * uniform)&o.r[n],intbits(c.x)); packed_store_active((uniform int * uniform)&o.g[n],intbits(c.y)); packed_store_active((uniform int * uniform)&o.b[n],intbits(c.z)); o.n=n+k; }
export void splats_reset(uniform Splats &o){ o.n=0; }

// ================================================================ ONE: a string and its overtones
struct StringP { float t, L, weight, twist; float amp[10]; float spinrate; float thick; float strobe; float dz; float yoff; float col[3]; float endglow; float bright; float hue; float pulse; float pulsea; };
static inline vec3 spectral(float h){ return V3(0.62f-0.58f*cos(TAU*h),0.50f+0.37f*cos(TAU*(h-0.15f)),0.93f+0.44f*cos(TAU*(h+0.10f))); } // azure, cyan, peach, rose, magenta, violet and round again
export void k_string(uniform uint i0,uniform int n,const uniform StringP &p,const uniform View &v,uniform Splats &o){
  foreach(i=0...n){ uint id=i0+i; float u=weyl(id,WA); float x=(u*2-1)*p.L; float xi=u; float r1=rnd(id,1);
    float ph; if(rnd(id,2)<p.strobe) ph=(floor(r1*48)+0.0f)/48.0f+ (rnd(id,9)-0.5f)*0.0025f; else ph=r1;
    ph=ph*TAU; float y=0,z=0;
    for(uniform int m=1;m<10;m++){ if(p.amp[m]!=0){ float s=sin(m*PI*xi)*p.amp[m]; float a=m==1?ph:ph*m; float sn,cs; sincos(a+p.t*p.spinrate*(1+0.13f*m)+m*0.7f,&sn,&cs); y+=s*cs; z+=s*sn; } }
    float g1,g2; gauss2(id,5,g1,g2); y+=g1*p.thick; z+=g2*p.thick;
    // bright core where the shell folds; warmer near the ends
    float e=exp(-sqr((1-abs(u*2-1))*30)); vec3 c=UV3(p.col)*(p.weight*(1+p.endglow*e)); 
    float amp=sqrt(y*y+z*z); vec3 tint=mix(V3(1.0f),V3(0.55f,0.78f,1.25f),sat(amp*1.6f)); c=c*tint;
    if(p.hue>0){ vec3 sc=spectral(ph*(1.0f/TAU)+0.10f*x+0.62f); sc=sc*sc*V3(2.05f,2.2f,1.5f)+V3(0.03f,0.04f,0.06f); c=c*mix(V3(1.0f),sc,p.hue*sat(amp*7.0f)); } // every phase of the vibration its own colour; where they meet, white
    if(p.pulsea>0){ float dx=(abs(x)-p.pulse)*(1.0f/0.11f); c=c*(1+p.pulsea*exp(-dx*dx)); }
    emit(o,v,V3(x,y+p.yoff,z+p.dz),c,id); } }

// ================================================================ TWO: lines doubling into a sheet; THREE: space-time fabric
struct SheetP {
  float t, weight, X, dcam;        // time, energy/particle, half length for the finite-line regime, camera z
  int   k; float split; float logsample; float spacing0;
  float Zext; float amp; float wavespd; float wavek;   // two-source interference
  float front; float grid; float dust; float hue;
  float bx[3], bz[3], by[3], bi[3];      // three bodies now
  float well; float rip; float lightk; float rowspan;
  float colA[3], colB[3]; float tanh_; float crest; float spread; float camx; float glow;
  const float *orb; int orbN; float phase, rate, scale, ret; float swell; float scroll; float sky; float skyw; float irid; };   // orbit table, for retarded positions
static inline void orbpos(const uniform SheetP &p,uniform int b,float ph,float &x,float &z){
  float q=ph/TAU+b*(1.0f/3.0f); q=(q-floor(q))*p.orbN; int i=(int)q; float f=q-i; i=clamp(i,0,p.orbN-1);
  #pragma ignore warning(perf)
  float x0=p.orb[i*2],x1=p.orb[i*2+2];
  #pragma ignore warning(perf)
  float z0=p.orb[i*2+1],z1=p.orb[i*2+3]; x=(x0+(x1-x0)*f)*p.scale; z=(z0+(z1-z0)*f)*p.scale; }
static inline float sheetH(const uniform SheetP &p,float x,float z,float &crest){
  float y=0; crest=0; float zo=z; z=z-p.scroll;
  if(p.amp>0){ float r1=sqrt(sqr(x+3.2f)+sqr(z+5.0f)+0.05f), r2=sqrt(sqr(x-3.2f)+sqr(z+5.0f)+0.05f);
    float w1=sin(p.wavek*r1-p.wavespd*p.t)*smooth(0,3,p.front-r1)/(1+0.10f*r1), w2=sin(p.wavek*r2-p.wavespd*p.t)*smooth(0,3,p.front-r2)/(1+0.10f*r2);
    float s=(w1+w2); crest=s; y+=p.amp*s; }
  if(p.swell>0){ float s=0.55f*sin(0.31f*x+0.47f*z+0.9f*p.t)+0.35f*sin(-0.53f*x+0.29f*z+1.3f*p.t+1.7f)+0.22f*sin(0.9f*x+0.71f*z-1.7f*p.t+0.4f)+0.12f*sin(1.7f*x-1.3f*z+2.3f*p.t); y+=p.swell*s; crest+=s*0.6f; }
  z=zo; if(p.well>0){ float r=sqrt(x*x+z*z); float ph=p.phase-p.rate*r*p.ret; float w=0;
    for(uniform int b=0;b<3;b++){ float bx,bz; float d0=sqrt(sqr(x-p.bx[b])+sqr(z-p.bz[b])); orbpos(p,b,p.phase-p.rate*d0*p.ret,bx,bz); float d2=sqr(x-bx)+sqr(z-bz); w+=rsqrt(d2+0.26f); } // retarded gravity: ripples travel outward
    y-=p.well*w; 
    if(p.rip>0){ float th=atan2(z,x); float q=cos(2*th-2*ph)*r*r/(4+r*r)/(1+0.14f*r); y+=p.rip*q; crest+=q*1.2f; } }
  return y; }
export void k_sheet(uniform uint i0,uniform int n,const uniform SheetP &p,const uniform View &v,uniform Splats &o){
  uniform float NL=(uniform float)(1<<min(p.k,24)); uniform float s1=p.spacing0; // child spacing
  uniform float halfspan=NL*0.5f; uniform float pc=p.spread+(2*s1-p.spread)*p.split; // distance between pairs
  foreach(i=0...n){ uint id=i0+i; float w=p.weight; float z,x,l; float u=weyl(id,WB),q=rnd(id,1); float X=p.X; bool up=false;
    if(p.logsample>0){ // aim at the undisplaced plane through a random screen point, then snap to the nearest line, where it is at this moment of the split
      uniform float asp=(uniform float)v.W/v.H; float sx=(q*2-1)*asp*1.25f, sy=(u*2-1)*1.3f; vec3 rd=UV3(v.cam.r)*sx+UV3(v.cam.u)*sy+UV3(v.cam.f)*v.cam.focal;
      float py=0; if(rd.y>-0.004f){ if(p.skyw<=0||rd.y<0.004f) continue; up=true; py=p.sky; } float tt=(py-v.cam.pos[1])/rd.y; if(tt<=0) continue; if(tt*v.cam.focal>p.X*1.6f) continue; x=v.cam.pos[0]+rd.x*tt; z=v.cam.pos[2]+rd.z*tt; float jj=z/pc+NL*0.25f; float j=floor(jj); l=2*j+(jj-j>0.5f?1.0f:0.0f); if(l<0||l>=NL||abs(x)>p.X) continue; }
    else { l=floor(u*NL); x=(q*2-1)*X; w*=smooth(0,0.02f,1-abs(q*2-1)); }
    float zc=(l+0.5f-halfspan)*s1, zp=(floor(l*0.5f)+0.5f-halfspan*0.5f)*(p.spread); z=mix(zp,zc,p.split);
    bool cross=false; float zz=z; if(up) w*=p.skyw;
    if(p.grid>0&&rnd(id,3)<p.grid*0.5f){ // z-running threads of the fabric
      cross=true; float gs=0.25f; x=(floor(x/gs)+0.5f)*gs; zz=z+(rnd(id,4)-0.5f)*s1*8; }
    else if(p.grid>0){ float gs=0.25f; zz=mix(z,(floor(z/gs)+0.5f)*gs,rnd(id,6)<p.grid?1.0f:0.0f); }
    float g1,g2; gauss2(id,5,g1,g2);
    if(p.dust>0&&rnd(id,7)<p.dust){ x+=g1*0.5f; zz+=g2*0.5f; w*=0.6f; }
    float cr; float ox=up?3.1f:0.0f, oz=up?-2.3f:0.0f; float y=sheetH(p,x+ox,zz+oz,cr); float y0=y; y=up?p.sky-0.9f*y:y; y+=g1*0.0012f; zz+=g2*0.0012f;
    float hi=sat(0.5f+0.5f*cr); vec3 c=mix(UV3(p.colA),UV3(p.colB),hi*hi)*(1+p.crest*hi*hi*hi);
    if(p.irid>0){ vec3 sc=spectral((up?0.72f-0.25f*hi:0.80f+0.30f*hi)+0.06f*sin(0.11f*x+0.16f*zz)+0.04f*sin(0.31f*x-0.09f*zz+1.0f)); sc=up?sc*sc*V3(2.6f,1.7f,1.35f)+V3(0.10f,0.03f,0.12f):sc*V3(1.30f,1.30f,1.35f)+V3(0.05f,0.07f,0.12f); c=c*mix(V3(1.0f),sc,p.irid*(1-0.45f*hi*hi*hi*hi)); }
    if(p.glow>0){ // silk sheen: moonlight low over the horizon
      float c1,c2; uniform float e=0.03f; float dx=(sheetH(p,x+ox+e,zz+oz,c1)-y0)*(1/e), dz=(sheetH(p,x+ox,zz+oz+e,c2)-y0)*(1/e); vec3 nn=normalize(V3(-dx,1,-dz)); vec3 vd=normalize(UV3(v.cam.pos)-V3(x,y,zz)); vd.y=up?-vd.y:vd.y; 
      vec3 hv=normalize(vd+normalize(UV3(-0.55f,0.34f,-1.0f))); float sp=pow(max(dot(nn,hv),0.0f),26.0f); float th=hi*2.2f+0.06f*x; vec3 ir=V3(0.62f+0.38f*cos(th),0.74f+0.26f*cos(th+1.9f),1.0f+0.22f*cos(th+3.6f)); c=c+ir*(p.glow*sp); }
    // finite ends -> infinite: fade at distance
    float far=sqrt(sqr(x-v.cam.pos[0])+sqr(zz-v.cam.pos[2])); c=c*exp(-far*0.016f);
    if(p.lightk>0){ for(uniform int b=0;b<3;b++){ float dx=x-p.bx[b],dz=zz-p.bz[b],dy=p.by[b]-y; float d2=dx*dx+dz*dz+dy*dy; float f=p.lightk*p.bi[b]*max(dy,0.02f)*rsqrt(d2)/(0.06f+d2);
        if(b==0) c=c+V3(1.0f,0.05f,0.03f)*f; else if(b==1) c=c+V3(0.04f,1.0f,0.10f)*f; else c=c+V3(0.05f,0.14f,1.25f)*f; } }
    emit(o,v,V3(x,y,zz),c*w,id); } }

// ================================================================ THREE: light trails of the three bodies
struct TrailP { float t, weight, age, width; float phase, rate, scale, y; const float *orb; int orbN; float smoke, core, born; float inten[3]; float merge; float headw; };
export void k_trail(uniform uint i0,uniform int n,const uniform TrailP &p,const uniform View &v,uniform Splats &o){
  foreach(i=0...n){ uint id=i0+i; int b=(int)(id%3); float u=rnd(id,1); float g1,g2,g3,g4; gauss2(id,2,g1,g2); gauss2(id,3,g3,g4); float w=p.weight;
    vec3 col=b==0?V3(1.0f,0.045f,0.03f):(b==1?V3(0.03f,1.0f,0.09f):V3(0.045f,0.13f,1.35f)); float I=b==0?p.inten[0]:(b==1?p.inten[1]:p.inten[2]);
    bool head=rnd(id,4)<p.core; float age=head?0.0f:-log(max(u,1e-6f))*p.age; if(age>p.age*7||age>p.born) continue;
    float ph=p.phase-p.rate*age; float q=ph/TAU+b*(1.0f/3.0f); q=(q-floor(q))*p.orbN; int k=clamp((int)q,0,p.orbN-1); float f=q-(int)q;
    #pragma ignore warning(perf)
    float x=mix(p.orb[k*2],p.orb[k*2+2],f)*p.scale;
    #pragma ignore warning(perf)
    float z=mix(p.orb[k*2+1],p.orb[k*2+3],f)*p.scale; float y=p.y;
    if(head){ float r=pow(rnd(id,8),0.6f)*p.headw; float th=TAU*rnd(id,9),ct=2*rnd(id,10)-1; float st=sqrt(max(1-ct*ct,0.0f)); x+=r*st*cos(th); y+=r*ct; z+=r*st*sin(th); col=mix(col,V3(1.0f),0.55f)*3.0f; }
    else { float a2=age; float wd=p.width*(0.25f+a2*1.6f); 
      // ribbons: a few discrete filaments that shear apart, plus fine smoke
      float fil=floor(rnd(id,6)*9); float fa=fil*0.698f+a2*2.2f; float fr=wd*(0.35f+0.75f*fract(fil*0.618f)); x+=cos(fa)*fr*0.9f+g1*wd*0.10f; y+=sin(fa)*fr+g2*wd*0.10f; z+=cos(fa+1.3f)*fr*0.9f+g3*wd*0.10f;
      if(p.smoke>0){ vec3 s=V3(x*1.3f,y*1.3f+0.25f*a2,z*1.3f+b*7.0f); float n1=pnoise(s+V3(0,p.t*0.25f,0)),n2=pnoise(s+V3(31.4f,p.t*0.25f,7.0f)),n3=pnoise(s+V3(-12.7f,3.0f,p.t*0.25f)); float k2=p.smoke*a2; x+=n1*k2; y+=n2*k2*0.8f+a2*0.02f; z+=n3*k2; } }
    col=mix(col,V3(1.0f),p.merge);
    emit(o,v,V3(x,y,z),col*(w*I),id); } }
