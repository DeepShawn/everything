// cosmos.ispc -- the bang, the dark-matter sheet, the galaxy.
#include "common.isph"
#define MAXB 8192
struct Splats { int n; int idx[MAXB+64]; float r[MAXB+64], g[MAXB+64], b[MAXB+64]; };
struct View { Cam cam; int W,H; int frame; float soft; float tj; float pad[3]; };
static inline void put(uniform Splats &o,const uniform View &v,float sx,float sy,vec3 c){
  int ix=(int)floor(sx+0.5f*v.W), iy=(int)floor(0.5f*v.H-sy); if(ix<0||iy<0||ix>=v.W||iy>=v.H) return;
  uniform int n=o.n; int id2=iy*v.W+ix; uniform int k=packed_store_active(&o.idx[n],id2);
  packed_store_active((uniform int * uniform)&o.r[n],intbits(c.x)); packed_store_active((uniform int * uniform)&o.g[n],intbits(c.y)); packed_store_active((uniform int * uniform)&o.b[n],intbits(c.z)); o.n=n+k; }
// p and its velocity over the shutter (motion blur = random time in the exposure)
static inline void emit(uniform Splats &o,const uniform View &v,vec3 p,vec3 c,uint h){
  vec3 d=p-UV3(v.cam.pos); float z=dot(d,UV3(v.cam.f)); if(z<0.004f) return; float iz=1.0f/z; uniform float fp=v.cam.focal*0.5f*v.H;
  float sx=dot(d,UV3(v.cam.r))*iz*fp, sy=dot(d,UV3(v.cam.u))*iz*fp; uint h2=hashu(h);
  if(v.cam.aperture>0){ float coc=min(abs(iz-1.0f/v.cam.focus)*v.cam.aperture*(v.H*(1.0f/1080.0f)),60.0f); float s,co; uint h3=hashu(h2+7); sincos(TAU*u01(h3),&s,&co); float rr=sqrt(u01(hashu(h3+3)))*coc; sx+=rr*co; sy+=rr*s; }
  sx+=(u01(h)+u01(h<<12)-1.0f)*v.soft; sy+=(u01(h2)+u01(h2<<12)-1.0f)*v.soft; put(o,v,sx,sy,c); }

#define sid_(s) ((s)*31U+7U)
// ---------------------------------------------------------------- the bang: characters torn into 134M sparks
struct BurstP { float t, weight, R, turb; float suck, heat, shutter, V; const float *txt; int mask; float glow; float cool; float swirl; float rate; float fade; const float *src; int smask; float born[4]; float edge[3]; float mid[4]; };
export void k_burst(uniform uint i0,uniform int n,const uniform BurstP &p,const uniform View &v,uniform Splats &o){
  foreach(i=0...n){ uint id=i0+i; uint h=hashu(id*0x9E3779B1U+0x51ED27U); int k=(int)(h>>7)&p.mask;
    #pragma ignore warning(perf)
    float x=p.txt[2*k], y=p.txt[2*k+1];
    float g1,g2,g3,g4; gauss2(id,1,g1,g2); gauss2(id,2,g3,g4); float z=g3*0.012f; x+=g1*0.0025f; y+=g2*0.0025f; vec3 c;
    if(p.R<=0){ // "three" throws out strands of light that weave the other three characters; then they hover, breathing
      int ci=(x>p.edge[0]?1:0)+(x>p.edge[1]?1:0)+(x>p.edge[2]?1:0); float tb=p.born[ci]; float tt=p.t+(rnd(id,11)-0.5f)*p.shutter; float da=tt-tb; float fl=0; vec3 tint=V3(1);
      if(ci>0){ uint sid=h%420U; float dur=0.34f+0.20f*rnd(id,12); float q=1+(da-0.012f)/dur; if(q<=0) continue;
        if(q<1){ int k2=(int)(hashu(sid*77U+(uint)ci*13U)>>5)&p.smask; float ax=p.src[2*k2]+g1*0.004f, ay=p.src[2*k2+1]+g2*0.004f; float e=q*q*(3-2*q); float side=(ci&1)==0?-1.0f:1.0f; float am=(0.10f+1.25f*rnd(sid,31)*rnd(sid,32))*(rnd(sid,33)<0.76f?side:-side); float arc=sin(PI*sqrt(q));
          float bx=mix(ax,p.mid[ci],e)-0.22f*rnd(sid,34)*sin(PI*q)*(1-q), by=ay*(1-e)+am*arc+0.035f*sin(q*7+TAU*rnd(sid,35))*arc, bz=(rnd(sid,36)-0.30f)*2.0f*arc; float w=smooth(0.62f,1.0f,q); x=mix(bx,x,w); y=mix(by,y,w); z=mix(bz,z,w); fl=1-w;
          uint m3=sid%3U; vec3 t3=m3==0?V3(2.1f,0.10f,0.16f):(m3==1?V3(0.12f,1.6f,0.30f):V3(0.16f,0.42f,2.6f)); tint=mix(V3(1),t3*1.7f,fl)*smooth(0.0f,0.12f,q); } }
      float hit=da>0?exp(-da*8.0f):0.0f;
      float b=pnoise(V3(x*2.1f,y*2.1f,p.t*0.8f)); x+=b*0.012f; y+=pnoise(V3(x*2.1f+9.0f,y*2.1f,p.t*0.8f+4))*0.012f; float q=1-p.suck; x*=q; y*=q; z*=q; c=V3(1.0f,0.96f,0.9f)*tint*(p.glow*(1+3.2f*hit)); if(rnd(id,5)<0.06f&&fl<=0){ x+=g1*0.10f; y+=g2*0.10f; z+=g4*0.10f; c=c*0.7f; } 
      if(da>0&&da<0.7f&&rnd(id,41)<0.075f){ uint sp=h%3000U; float r_=(0.25f+1.7f*rnd(sid_(sp),1)*rnd(sid_(sp),2))*(1-exp(-da*5.5f)); float a_=TAU*rnd(sid_(sp),3); float tr=1-0.22f*rnd(id,42); x+=cos(a_)*r_*tr; y+=sin(a_)*r_*tr*0.8f; z+=(rnd(sid_(sp),4)-0.3f)*r_*tr; c=c*(2.6f*exp(-da*6.5f)); } }
    else { float tj=(rnd(id,11)-0.5f)*p.shutter; float R=p.R+p.V*tj; float u=rnd(id,6); uint sid=h%6500U; vec3 sd=normalize(V3(rnd(sid,1)-0.5f,rnd(sid,2)-0.5f,rnd(sid,3)-0.5f)); float cl_=rnd(sid,7); float sp=(0.55f+0.95f*rnd(sid,4)*rnd(sid,8)); float len_=0.05f+0.30f*cl_*cl_; vec3 q=sd*(R*sp*(1-len_*u*u)); 
      vec3 s=q*(1.7f/(0.5f+R))+V3(3.1f); q=q+V3(pnoise(s*2.0f),pnoise(s*2.0f+V3(17.0f,0,0)),pnoise(s*2.0f+V3(0,31.0f,0)))*(p.turb*R*0.10f); x=q.x+g1*0.0015f*R; y=q.y+g2*0.0015f*R; z=q.z+g3*0.0015f*R;
      float hot=(1-u)*(1-u); float T=1500.0f+p.heat*(0.15f+0.95f*hot*rnd(sid,9)); c=blackbody(T)*(p.fade*(0.05f+5.0f*hot*hot)*(0.10f+6.0f*pow(rnd(sid,10),9.0f))); }
    emit(o,v,V3(x,y,z),c*p.weight,hashu(h+(uint)v.frame*0x7F4A7C15U)); } }

// ---------------------------------------------------------------- N-body dark-matter sheet (8 samples per Lagrangian cell)
struct WebP { const int16 *X0,*Y0,*Z0,*X1,*Y1,*Z1; const uint8 *L0,*L1; float f; int n; float cam[3]; float vel[3]; float scale; float weight; int sub; float hot; float gam; float fogd; float shutter; float near; float tint; float gain; float h0; int lx[6],ly[6],lw[6],lh[6]; };
#define SGN(X) ((X)-floor((X)+0.5f))
// a particle stands for a cloud as large as the gap to its neighbours: wide in the voids, tight in the halos. It is dropped on the level
// of an image pyramid whose cells have that size; adding the levels up again (act2.cpp) gives smooth B-spline kernels for free
static inline void emitL(uniform Splats &o,const uniform View &v,const uniform WebP &p,vec3 q,vec3 c,uint h,float hs){
  vec3 d=q-UV3(v.cam.pos); float z=dot(d,UV3(v.cam.f)); if(z<0.004f) return; float iz=1.0f/z; uniform float fp=v.cam.focal*0.5f*v.H; float X=dot(d,UV3(v.cam.r))*iz*fp+0.5f*v.W; float Y=0.5f*v.H-dot(d,UV3(v.cam.u))*iz*fp; uint h2=hashu(h);
  int L=clamp((int)floor(log(max(hs*iz*fp*1.54f,0.01f))*1.442695f+u01(hashu(h2+11))),0,5); float k=1.0f/(float)(1<<L); if(L==0){ X+=(u01(h)+u01(h<<12)-1.0f)*v.soft; Y+=(u01(h2)+u01(h2<<12)-1.0f)*v.soft; } X*=k; Y*=k;
  int b=L==0?0:2; int lw=p.lw[L],lh=p.lh[L],lx=p.lx[L],ly=p.ly[L]; int ix=(int)floor(X),iy=(int)floor(Y); if(ix<-b||iy<-b||ix>=lw+b||iy>=lh+b) return;
  uniform int n=o.n; int id2=(ly+b+iy)*v.W+lx+b+ix; uniform int m=packed_store_active(&o.idx[n],id2);
  packed_store_active((uniform int * uniform)&o.r[n],intbits(c.x)); packed_store_active((uniform int * uniform)&o.g[n],intbits(c.y)); packed_store_active((uniform int * uniform)&o.b[n],intbits(c.z)); o.n=n+m; }
export void k_web(uniform int row,const uniform WebP &p,const uniform View &v,uniform Splats &o){
  uniform int n=p.n; uniform int j=row%n,k=row/n; uniform float bx[4][272],by[4][272],bz[4][272]; uniform float ld[272];
  for(uniform int c=0;c<4;c++){ uniform int jj=(j+(c&1))%n,kk=(k+(c>>1))%n; uniform int64 b=((uniform int64)kk*n+jj)*n; uniform float qy=j+(c&1),qz=k+(c>>1); uniform float inv=1.0f/(4*32767.0f), iN=1.0f/n;
    foreach(i=0...n){ bx[c][i]=i*iN+mix((float)p.X0[b+i],(float)p.X1[b+i],p.f)*inv; by[c][i]=qy*iN+mix((float)p.Y0[b+i],(float)p.Y1[b+i],p.f)*inv; bz[c][i]=qz*iN+mix((float)p.Z0[b+i],(float)p.Z1[b+i],p.f)*inv; }
    bx[c][n]=bx[c][0]+1; by[c][n]=by[c][0]; bz[c][n]=bz[c][0]; }
  { uniform int64 b=((uniform int64)k*n+j)*n; foreach(i=0...n) ld[i]=mix((float)(int)p.L0[b+i],(float)(int)p.L1[b+i],p.f); ld[n]=ld[0]; }
  for(uniform int s=0;s<p.sub;s++){ foreach(i=0...n){ uint h=hashu((uint)(row*n+i)*0x9E3779B1U+(uint)s*0x632BE5ABU); float a=u01(h),b=u01(h<<9),c=u01(hashu(h+1)); a=(a+(s&1))*0.5f; b=(b+((s>>1)&1))*0.5f; c=(c+((s>>2)&1))*0.5f;
      float w00=(1-b)*(1-c),w10=b*(1-c),w01=(1-b)*c,w11=b*c;
      float x=mix(bx[0][i],bx[0][i+1],a)*w00+mix(bx[1][i],bx[1][i+1],a)*w10+mix(bx[2][i],bx[2][i+1],a)*w01+mix(bx[3][i],bx[3][i+1],a)*w11;
      float y=mix(by[0][i],by[0][i+1],a)*w00+mix(by[1][i],by[1][i+1],a)*w10+mix(by[2][i],by[2][i+1],a)*w01+mix(by[3][i],by[3][i+1],a)*w11;
      float z=mix(bz[0][i],bz[0][i+1],a)*w00+mix(bz[1][i],bz[1][i+1],a)*w10+mix(bz[2][i],bz[2][i+1],a)*w01+mix(bz[3][i],bz[3][i+1],a)*w11;
      float tj=(u01(hashu(h+5))-0.5f)*p.shutter; x=SGN(x-p.cam[0]-p.vel[0]*tj); y=SGN(y-p.cam[1]-p.vel[1]*tj); z=SGN(z-p.cam[2]-p.vel[2]*tj); // nearest periodic image
      float r2=x*x+y*y+z*z; float fade=1-smooth(0.30f,0.49f,sqrt(r2)); if(fade<=0) continue;
      float l=mix(ld[i],ld[i+1],a)*(1.0f/16.0f)-4.0f; float q=sat((l+2.0f)*(1.0f/11.0f)); // log2 density
      float r=sqrt(r2); float w=fade*exp(-r*p.fogd)*p.weight*smooth(0.0f,p.near,r2)/max(r2,0.0004f)*(1.0f/(1.0f+18.0f*q*q*q*q));
      emitL(o,v,p,V3(x,y,z)*p.scale,V3(w,w*q,w*r),hashu(h+(uint)v.frame*0x7F4A7C15U),p.h0*exp(-0.231049f*l)); } } }
// projected density -> brightness (log), mean local density -> hue
export void web_tone(uniform float f[],uniform int NI,uniform int N,uniform int i0,uniform int i1,uniform float k,uniform float gain,uniform float gam,uniform float hot,uniform float o[]){
  foreach(i=i0...i1){ float M=f[i]; float Q=f[NI+i]/max(M,1e-12f); float B=log(1+M*k)*(1.0f/9.0f); B=pow(max(B,0.0f),gam);
    float q=Q+0.10f*(B-0.5f); vec3 c=mix(V3(0.055f,0.075f,0.40f),V3(0.22f,0.16f,1.05f),smooth(0.12f,0.30f,q)); c=mix(c,V3(0.95f,0.20f,0.78f),smooth(0.27f,0.44f,q)); c=mix(c,V3(1.15f,0.50f,0.16f),smooth(0.40f,0.60f,q)); c=mix(c,V3(1.25f,1.05f,0.80f),smooth(0.58f,0.85f,q));
    vec3 h=mix(V3(1.3f,0.36f,0.08f),V3(1.4f,1.15f,0.75f),smooth(0.30f,0.95f,B)); c=mix(c,h,hot); c=c*(gain*B*(1+1.8f*B*B));
    o[i]+=c.x; o[N+i]+=c.y; o[2*N+i]+=c.z; } }

// ---------------------------------------------------------------- hyperspace: every star a line, the lines a vortex
struct WarpP { float t, weight, len, speed, twist, blue, open, spin; };
export void k_warp(uniform uint i0,uniform int n,const uniform WarpP &p,const uniform View &v,uniform Splats &o){
  uniform float fp=v.cam.focal*0.5f*v.H; foreach(i=0...n){ uint id=i0+i; uint s=hashu(id*0x9E3779B1U)%60000U; float a0=TAU*rnd(s,1); float lay=rnd(s,2); float rad=p.open*(0.10f+1.9f*lay*lay+0.25f*pnoise(V3(cos(a0)*2.5f,sin(a0)*2.5f,p.t*1.5f))); float z0=fract(rnd(s,3)-p.t*p.speed*(0.6f+0.8f*rnd(s,4)))*14.0f; float u=rnd(id,5); float z=z0+u*p.len*(0.5f+rnd(s,6)); if(z<0.05f) continue;
    float a=a0+p.twist*z*0.10f+p.spin; float x=cos(a)*rad,y=sin(a)*rad; float g1,g2; gauss2(id,7,g1,g2); x+=g1*0.0016f*z; y+=g2*0.0016f*z; float iz=fp/z; float hue=rnd(s,8); vec3 c=mix(V3(0.45f,0.70f,1.5f),V3(1.35f,0.95f,0.70f),smooth(0.72f,0.95f,hue)); c=mix(c,V3(0.75f,0.35f,1.5f),smooth(0.45f,0.0f,hue)*0.7f);
    float I=p.weight*(0.15f+2.5f*pow(rnd(s,9),6.0f))*exp(-z*0.16f)*smooth(0,0.6f,z)*(1-0.75f*u)/(0.25f+rad); put(o,v,x*iz+(rnd(id,10)-0.5f)*1.1f,y*iz+(rnd(id,11)-0.5f)*1.1f,c*I); } }

// ---------------------------------------------------------------- galaxy: baked once with as much turbulence as we like
struct Star { float x,y,z; unsigned int32 c; };  // c = r8 g8 b8 (cube-root) + dust optical depth
struct GalB { float arms, pitch, bar; int pad; };
static inline float armphase(float r,float th,uniform float pitch){ return th-log(r+0.045f)*pitch; }
static inline float dustf(float r,float th,uniform float pitch){ // sheared ridged turbulence, strongest on the inner edge of the arms
  float a=armphase(r,th,pitch); float s,c; sincos(th,&s,&c); float la=log(r+0.05f)*pitch; vec3 q=V3(cos(a)*2.4f,sin(a)*2.4f,la*1.15f); float w=pnoise(q*1.3f+V3(4.0f)); q=q+V3(w*0.5f,w*0.4f,w*0.6f);
  float n=0,amp=0.55f; vec3 qq=q; for(uniform int k=0;k<5;k++){ float e=1-abs(pnoise(qq)); n+=amp*e*e*e; amp*=0.55f; qq=qq*2.07f+V3(3.7f,1.1f,7.9f); }
  float lane=0.5f+0.5f*cos(2*a+0.95f); lane=lane*lane; return (0.22f+1.6f*lane)*smooth(0.42f,1.05f,n)*2.6f*smooth(0.03f,0.12f,r)*exp(-r*r*1.35f); }
#define E8(a) ((uint)(int)(clamp(pow(max((a),0.0f)*(1.0f/16.0f),0.33333f),0.0f,1.0f)*255.0f+0.5f))
#define D8(s) (((float)(int)((c8>>(s))&255))*(1.0f/255.0f))
static inline uint enc(vec3 c,float tau){
  return E8(c.x)|(E8(c.y)<<8)|(E8(c.z)<<16)|((uint)(int)(clamp(tau*40.0f,0.0f,255.0f))<<24); }
export void bake_gal(uniform unsigned int64 i0,uniform int n,uniform Star out[],const uniform GalB &b){
  foreach(i=0...n){ uint id=(uint)(i0+i); float u=rnd(id,1); float g1,g2,g3,g4; gauss2(id,2,g1,g2); gauss2(id,3,g3,g4); float r,th,y; vec3 c; float x,z; float turb=0.012f; float e1=max(rnd(id,4),1e-6f),e2=max(rnd(id,5),1e-6f);
    r=-0.205f*log(e1*e2); r=r>1.25f?r*0.45f:r; th=TAU*rnd(id,6); float lum0=1; float bri=1;
    if(u<0.13f){ // bulge + short bar
      float rr=0.055f*pow(rnd(id,7),0.55f)*(1+0.9f*abs(g4)); vec3 d=normalize(V3(g1,g2*0.72f,g3)); x=d.x*rr*2.0f; y=d.y*rr; z=d.z*rr; c=blackbody(3900.0f+900.0f*rnd(id,8))*0.75f; turb=0.002f; r=sqrt(x*x+z*z); th=atan2(z,x); }
    else { float a=armphase(r,th,b.pitch); float irr=0.55f*pnoise(V3(r*5.0f,cos(th)*1.4f,sin(th)*1.4f))+0.25f*pnoise(V3(r*13.0f,cos(th)*3.4f,sin(th)*3.4f)); 
      float str=u<0.42f?0.30f:(u<0.80f?0.86f:0.94f); str*=smooth(0.05f,0.16f,r); 
      // pull the azimuth towards the arms (inverse-CDF-like map of a cosine density)
      for(uniform int k=0;k<2;k++){ a=armphase(r,th,b.pitch)+irr; th-=0.5f*str*sin(2*a)*(k==0?0.95f:0.60f); }
      a=armphase(r,th,b.pitch)+irr; float arm=0.5f+0.5f*cos(2*a); arm=arm*arm*arm;
      if(u<0.42f){ y=g1*0.022f*(1+0.4f*r); c=blackbody(4300.0f+2200.0f*rnd(id,8))*0.42f; turb=0.012f; }
      else if(u<0.80f){ y=g1*0.0034f; c=blackbody(6500.0f+11500.0f*rnd(id,8)*arm)*V3(0.86f,0.95f,1.16f)*(0.30f+0.88f*arm); turb=0.026f; }
      else if(u<0.955f){ // gas: glowing filaments
        y=g1*0.0024f; float hx=cos(th)*r,hz=sin(th)*r; float hii=smooth(0.20f,0.46f,pnoise(V3(hx*41.0f,hz*41.0f,3.0f))+0.45f*pnoise(V3(hx*97.0f,hz*97.0f,8.0f))+0.16f*pnoise(V3(hx*9.0f,hz*9.0f,5.0f)))*arm; c=mix(V3(0.20f,0.42f,0.95f)*0.55f,V3(1.0f,0.17f,0.34f)*4.2f,hii)*(0.15f+1.0f*arm); turb=0.050f; }
      else if(u<0.985f){ // young clusters
        uint cid=id&0x3FFFU; float cr=0.10f+0.82f*pow(rnd(cid,21),0.75f); float ca=(rnd(cid,22)<0.5f?0.0f:PI)+log(cr+0.045f)*b.pitch+(rnd(cid,23)-0.5f)*0.75f-0.55f*pnoise(V3(cr*5.0f,0.6f,0.6f)); float s=0.0011f+0.0055f*sqr(rnd(cid,24)); r=cr; th=ca; x=cos(th)*r+g1*s; z=sin(th)*r+g2*s; y=g3*s*0.8f+(rnd(cid,25)-0.5f)*0.006f; r=sqrt(x*x+z*z); th=atan2(z,x); c=blackbody(9000.0f+16000.0f*rnd(cid,26))*(0.8f+3.0f*rnd(cid,27)*rnd(cid,28)); turb=0.0f; }
      else { r=0.5f*pow(rnd(id,7),0.8f)*3.0f; vec3 d=normalize(V3(g1,g2,g3)); x=d.x*r; y=d.y*r*0.8f; z=d.z*r; c=blackbody(4800.0f)*0.16f; turb=0; }
      if(u<0.955f){ x=cos(th)*r; z=sin(th)*r; } }
    if(turb>0){ vec3 p=V3(x,y*(u<0.42f?13.0f:4.2f)+0.37f,z); vec3 d=V3(0); float f=7.0f,am=1.0f; for(uniform int k=0;k<4;k++){ vec3 q=p*f+V3(k*13.1f); // curl of a vector potential, by differences in noise space
          float e=0.08f; float n1=pnoise(q),n2=pnoise(q+V3(31.4f,0,0)),n3=pnoise(q+V3(0,47.2f,0)); float n1y=pnoise(q+V3(0,e,0)),n1z=pnoise(q+V3(0,0,e)),n2x=pnoise(q+V3(31.4f+e,0,0)),n2z=pnoise(q+V3(31.4f,0,e)),n3x=pnoise(q+V3(e,47.2f,0)),n3y=pnoise(q+V3(0,47.2f+e,0));
          d=d+V3((n3y-n3)-(n2z-n2),(n1z-n1)-(n3x-n3),(n2x-n2)-(n1y-n1))*(am/e); p=p+V3((n3y-n3)-(n2z-n2),0,(n2x-n2)-(n1y-n1))*(am*turb*0.6f/e); f*=2.3f; am*=0.50f; }
      x+=d.x*turb; z+=d.z*turb; y+=d.y*turb*0.09f; r=sqrt(x*x+z*z); th=atan2(z,x); }
    float tau=dustf(r,th,b.pitch); if(rnd(id,30)<0.0025f&&u>0.13f){ c=c*(4.0f+18.0f*rnd(id,31)*rnd(id,31)); }
    out[i].x=x; out[i].y=y; out[i].z=z; out[i].c=enc(c,tau); } }
struct GalP { const Star *s; float weight; float cen[3]; float R[9]; float size; float ang; float dustk; float vel[3]; float shutter; float nearfade; float cap; float core; float giant;  int only; float gnew; float warp; float shear; };
export void k_gal(uniform unsigned int64 i0,uniform int n,const uniform GalP &p,const uniform View &v,uniform Splats &o){
  uniform float ca=cos(p.ang),sa=sin(p.ang); const uniform Star * uniform S=p.s+i0; // camera height above the disc plane, in galaxy frame
  uniform vec3 cp=(UV3(v.cam.pos)-UV3(p.cen))*(1.0f/p.size); uniform float cy=p.R[3]*cp.x+p.R[4]*cp.y+p.R[5]*cp.z;
  uniform float cgx=p.R[0]*cp.x+p.R[1]*cp.y+p.R[2]*cp.z; uniform float cgz=p.R[6]*cp.x+p.R[7]*cp.y+p.R[8]*cp.z; uniform float cx0=ca*cgx+sa*cgz; uniform float cz0=ca*cgz-sa*cgx;
  uniform float *uniform base=(uniform float * uniform)S;
  for(uniform int i=0;i<n;i+=programCount){ float x,y,z,cf; aos_to_soa4(&base[i*4],&x,&y,&z,&cf); if(i+programIndex>=n) continue; uint c8=(uint)intbits(cf); uint id=(uint)(i0+i+programIndex); uint gh0=hashu(id*0x632BE5ABU+77U); if(p.only!=0&&((gh0&4095U)!=0)&&((gh0&511U)!=0||p.gnew<=0)) continue; /* second pass: the resolved stars alone */
    if(p.shear>0){ /* far away: each height slides a little on its own, the thin layer keeps its shape */ float ww=p.shear*smooth(0.05f,0.13f,sqrt(x*x+z*z)); float a1=9.0f*x-6.0f*z+1.7f; float a2=5.0f*z+11.0f*x; float b1=sin(y*250.0f)*0.0085f+sin(y*590.0f+3.0f*x)*0.0040f; float b2=sin(y*330.0f+4.0f*z)*0.0070f+sin(y*820.0f-5.0f*x)*0.0035f; x+=ww*(cos(a1)*b1-sin(a2)*b2); z+=ww*(sin(a1)*b1+cos(a2)*b2); }
    if(p.warp>0){ /* dust and arms were drawn on the plane; seen from inside the layer they would stand like walls. Shear every height differently, and they are smoke again */
      float s1=sin(y*230.0f+x*41.0f+z*17.0f); float s2=sin(2.1f-y*190.0f+x*23.0f-z*47.0f); float s3=sin(y*520.0f+x*93.0f-z*71.0f+s1*1.3f); float s4=sin(0.7f-y*610.0f-x*67.0f+z*101.0f+s2*1.5f); float s5=sin(y*1290.0f+x*190.0f+z*77.0f+s3*1.8f); float s6=sin(4.0f-y*1170.0f+z*210.0f-x*59.0f+s4*1.8f);
      float ww=p.warp*smooth(0.10f,0.24f,sqrt(x*x+z*z))*smooth(0.72f,0.30f,sqrt(sqr(x-cx0)+sqr(y-cy)+sqr(z-cz0))); x+=ww*(0.0120f*s1+0.0062f*s3+0.0030f*s5); z+=ww*(0.0120f*s2+0.0062f*s4+0.0030f*s6); }
    float X=ca*x-sa*z, Z=sa*x+ca*z;
    vec3 c=V3(D8(0),D8(8),D8(16)); c=c*c*c*16.0f; float Lr=min(dot(c,V3(0.3333f)),2.0f); float tau=(float)(int)(c8>>24)*(1.0f/40.0f);
    // rotate to world
    vec3 w=V3(p.R[0]*X+p.R[3]*y+p.R[6]*Z,p.R[1]*X+p.R[4]*y+p.R[7]*Z,p.R[2]*X+p.R[5]*y+p.R[8]*Z)*p.size+UV3(p.cen);
    vec3 d=w-UV3(v.cam.pos); float dl=length(d); float ct=abs(cy-y)/max(dl/p.size,1e-4f); // slant through the dust layer
    float fr=cy>y?0.5f-0.5f*y*rsqrt(y*y+0.000008f):0.5f+0.5f*y*rsqrt(y*y+0.000008f); fr=sat(fr); float t2=tau*fr*p.dustk/max(ct,0.16f); c=V3(c.x*exp(-0.72f*t2),c.y*exp(-1.0f*t2),c.z*exp(-1.42f*t2));
    uint h=hashu(id*0x9E3779B1U+(uint)v.frame*0x7F4A7C15U); float tj=(u01(hashu(h+11))-0.5f)*p.shutter; w=w-UV3(p.vel)*tj;
    float q=dl/p.size; float fl=min(1.0f/(q*q),p.cap); c=c*(p.weight*fl*smooth(0.0f,p.nearfade,q));
    uint gh=hashu(id*0x632BE5ABU+77U); if(p.only!=0||((gh&4095U)==0&&p.giant>0)){ if((gh&4095U)!=0) c=c*p.gnew; // one in 4096 is a giant: resolved, bright, drawn smoothly so it does not twinkle
      float l=u01(hashu(gh+3)); vec3 cg=(c+V3(dot(c,V3(0.3333f)))*0.35f)*(p.giant*(0.10f+6.5f*l*l*l*l)*(0.10f+1.25f*Lr*Lr)*(1.0f/64.0f)); vec3 w0=w+UV3(p.vel)*tj; for(uniform int k=0;k<64;k++){ float tk=((k+u01(hashu(h+31*k)))*(1.0f/64.0f)-0.5f)*p.shutter; emit(o,v,w0-UV3(p.vel)*tk,cg,hashu(h+977U*k)); } }
    else emit(o,v,w,c,h); } }

// the same galaxy seen as an all-sky panorama (lat-long), used as the background that the black hole bends
export void k_galsky(uniform unsigned int64 i0,uniform int n,const uniform Star S0[],const uniform float cam[],uniform int W,uniform int H,uniform float dustk,uniform float ang,uniform Splats &o){
  uniform float *uniform base=(uniform float * uniform)&S0[i0]; uniform float ca=cos(ang),sa=sin(ang);
  for(uniform int i=0;i<n;i+=programCount){ float x,y,z,cf; aos_to_soa4(&base[i*4],&x,&y,&z,&cf); if(i+programIndex>=n) continue; uint c8=(uint)intbits(cf); uint id=(uint)(i0+i+programIndex);
    vec3 c=V3(D8(0),D8(8),D8(16)); c=c*c*c*16.0f; float tau=(float)(int)(c8>>24)*(1.0f/40.0f); float dx=x-cam[0],dy=y-cam[1],dz=z-cam[2]; float r=sqrt(dx*dx+dy*dy+dz*dz); if(r<0.02f) continue; float ct=abs(cam[1]-y)/r; float fr=sat(cam[1]>y?0.5f-0.5f*y*rsqrt(y*y+0.000008f):0.5f+0.5f*y*rsqrt(y*y+0.000008f)); float t2=tau*fr*dustk/max(ct,0.10f); c=V3(c.x*exp(-0.72f*t2),c.y*exp(-1.0f*t2),c.z*exp(-1.42f*t2));
    float dy2=dy*ca-dx*sa,dx2=dx*ca+dy*sa; float th=atan2(dz,dx2)*(1.0f/TAU)+0.5f, v=acos(clamp(dy2/r,-1.0f,1.0f))*(1.0f/PI); uint h=hashu(id*0x9E3779B1U+99U); float g1=(u01(h)+u01(h<<12)-1.0f)*1.6f,g2=(u01(hashu(h))+u01(hashu(h)<<12)-1.0f)*1.6f; float st=max(sin(v*PI),0.02f); int ix=(int)floor(th*W+g1/st),iy=(int)floor(v*H+g2); ix=ix<0?ix+W:ix; ix=ix>=W?ix-W:ix; if(iy<0||iy>=H||ix<0||ix>=W) continue;
    c=c*(min(1/(r*r),60.0f)/st); uniform int nn=o.n; uniform int k=packed_store_active(&o.idx[nn],iy*W+ix); packed_store_active((uniform int * uniform)&o.r[nn],intbits(c.x)); packed_store_active((uniform int * uniform)&o.g[nn],intbits(c.y)); packed_store_active((uniform int * uniform)&o.b[nn],intbits(c.z)); o.n=nn+k; } }
