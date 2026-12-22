// tide.ispc -- a star is torn apart. Millions of test particles on exact timelike geodesics (r_s = 1), each drawn through the lens map of the hole.
#include "common.isph"
#define MAXB 8192
struct Splats { int n; int idx[MAXB+64]; float r[MAXB+64], g[MAXB+64], b[MAXB+64]; };
struct TideP { Cam cam; int W,H,frame,K; int J; float dPhi; float psic; float rcam; const float *lens; const float *occ; float X0[3],V0[3]; float tau,taufree,shutter; float R; float weight,heat,cool,dop; float spin; float hot; float soft; float rout; float knots; float focus; float maxw; float ember; float corona; };
// the lens map: row j = swept angle, column k = ray angle at the camera (dense around the critical angle), value u = 1/r
static inline uniform float psiof(uniform float s,uniform float pc){ return s<0?pc+pc*s*s*s:pc+(3.14159265f-pc)*s*s*s; }
static inline float psiof(float s,uniform float pc){ return s<0?pc+pc*s*s*s:pc+(3.14159265f-pc)*s*s*s; }
export void lens_table(uniform float rcam,uniform float psic,uniform int K,uniform int J,uniform float dPhi,uniform float T[]){
  uniform float u0=1/rcam; foreach(k=0...K){ float s=(k+0.0f)/(K-1)*2-1; float psi=max(psiof(s,psic),1e-4f); float u=u0,w=u0*sqrt(1-u0)*cos(psi)/max(sin(psi),1e-4f); bool dead=false; float hold=0; uniform int S=6; uniform float h=dPhi/S;
    for(uniform int j=0;j<J;j++){ float o=dead?hold:u;
      #pragma ignore warning(perf)
      T[j*K+k]=o;
      for(uniform int q=0;q<S;q++){ if(!dead){ float k1=w,l1=-u+1.5f*u*u; float u2=u+0.5f*h*k1,w2=w+0.5f*h*l1; float l2=-u2+1.5f*u2*u2; float u3=u+0.5f*h*w2,w3=w+0.5f*h*l2; float l3=-u3+1.5f*u3*u3; float u4=u+h*w3,w4=w+h*l3; float l4=-u4+1.5f*u4*u4;
          u+=h/6*(k1+2*w2+2*w3+w4); w+=h/6*(l1+2*l2+2*l3+l4); if(u>1.02f){ dead=true; hold=1.5f; } else if(u<0){ dead=true; hold=-0.02f; } } } } } }
// flux per unit luminosity of the image with total swept angle Phi; returns false when there is none
static inline bool image(const uniform TideP &p,float Phi,float r,float &psi,float &F,float &slope){
  float fj=Phi/p.dPhi; int j=(int)fj; if(j<0||j>=p.J-1) return false; float a=fj-j; int o0=j*p.K,o1=o0+p.K; float up=1/r; int lo=0,hi=p.K-1;
  while(hi-lo>1){ int m=(lo+hi)>>1; 
    #pragma ignore warning(perf)
    float v=mix(p.lens[o0+m],p.lens[o1+m],a); if(v>=up) lo=m; else hi=m; }
  #pragma ignore warning(perf)
  float a0=p.lens[o0+lo],a1=p.lens[o1+lo];
  #pragma ignore warning(perf)
  float b0=p.lens[o0+hi],b1=p.lens[o1+hi]; float va=mix(a0,a1,a),vb=mix(b0,b1,a); if(va<up||va>1.2f&&vb>1.2f||vb>=up) return false;
  uniform float iK=2.0f/(p.K-1); float pa=psiof(lo*iK-1,p.psic),pb=psiof(hi*iK-1,p.psic); float q=(va-up)/max(va-vb,1e-9f); if(va>1.2f) q=1; psi=mix(pa,pb,q); float dudpsi=max((min(va,1.02f)-max(vb,0.0f))/max(pb-pa,1e-9f),1e-6f); slope=(mix(a1,b1,q)-mix(a0,b0,q))/p.dPhi*r; // (du/dPhi)/u
  F=sin(psi)*up*up*up*sqrt(1+slope*slope)/(max(abs(sin(Phi)),0.012f)*dudpsi); return true; }
export void k_tide(uniform uint i0,uniform int n,const uniform TideP &p,uniform Splats &o){
  uniform vec3 cp=UV3(p.cam.pos); uniform float rc=length(cp); uniform vec3 up=cp*(1/rc); uniform float fp=p.cam.focal*0.5f*p.H; uniform vec3 C0=UV3(p.X0),Vc=UV3(p.V0); uniform vec3 ax=normalize(cross(C0,Vc));
  foreach(i=0...n){ vec3 axv=ax; vec3 upv=up; vec3 cpv=cp; vec3 C0v=C0; vec3 Vcv=Vc; uint id=i0+i; uint ie=rnd(id,33)<p.ember?(id&0xFFFFFF00U)+77:id; float u=weyl(ie,WA),ct=2*weyl(ie,WB)-1,ph=TAU*weyl(ie,WC); float st=sqrt(max(1-ct*ct,0.0f)); vec3 e=V3(st*cos(ph),ct,st*sin(ph)); float rr=pow(max(u,0.0f),0.40f); float cw=1; 
    if(rnd(ie,41)<0.16f){ float fl=pnoise(e*3.1f+V3(5.0f))+0.5f*pnoise(e*8.3f+V3(1.0f)); float ex=pow(rnd(ie,42),2.2f)*(0.25f+2.2f*sqr(sat(0.35f+1.3f*fl))); rr=1+ex; cw=p.corona*exp(-ex*1.2f); } // corona and prominences
    vec3 d0=e*rr;
    float n1=fbm(d0*2.6f+V3(11.0f),3), n2=pnoise(d0*7.0f+V3(3.0f)), n3=pnoise(d0*17.0f+V3(8.0f)); float w=p.weight*cw*mix(1.0f,0.03f+7.0f*pow(sat(0.40f+1.3f*n1+0.7f*n2+0.45f*n3),3.0f),p.knots); float tj=(rnd(id,21)-0.5f)*p.shutter; float tau=p.tau+tj;
    // free fall since the star came apart; before that it is one solid ball
    vec3 x=C0v+d0*p.R; vec3 v=Vcv+cross(axv,d0)*(p.R*p.spin); float T=tau-p.taufree; bool gone=false; vec3 h=cross(x,v); float L2=dot(h,h);
    if(T<=0){ x=x+Vcv*T; } else { float r2=dot(x,x); float ir=rsqrt(r2); float ir2=ir*ir; vec3 a=x*(-(0.5f*ir2*ir+1.5f*L2*ir2*ir2*ir)); float t=0;
      for(uniform int s=0;s<700;s++){ if(t>=T||gone) break; float r=sqrt(r2); float dt=min(0.085f*r*sqrt(r),T-t); v=v+a*(0.5f*dt); x=x+v*dt; r2=dot(x,x); ir=rsqrt(r2); ir2=ir*ir; a=x*(-(0.5f*ir2*ir+1.5f*L2*ir2*ir2*ir)); v=v+a*(0.5f*dt); t+=dt; if(r2<1.08f) gone=true; } }
    if(gone) continue; float r=length(x); if(r>40) continue; vec3 xh=x*(1/r); float cP=clamp(dot(xh,upv),-1.0f,1.0f); vec3 tg=xh-upv*cP; float sP=length(tg); if(sP<1e-5f) continue; tg=tg*(1/sP); float Ph=acos(cP);
    float gam=sqrt(1+dot(v,v)); vec3 bt=v*(1/gam); float hotn=0.50f+1.35f*sqr(sat(0.5f+n1+0.35f*n2)); float Tm=p.heat*hotn*(0.45f+0.55f*pow(3.0f/max(r,1.5f),0.6f)*p.hot+0.55f*(1-p.hot)); float D=length(x-cpv);
    for(uniform int im=0;im<3;im++){ float Phi=im==0?Ph:(im==1?TAU-Ph:TAU+Ph); vec3 tk=im==1?tg*-1.0f:tg; float psi,F,sl; if(!image(p,Phi,r,psi,F,sl)) continue;
      float sn,cs; sincos(psi,&sn,&cs); vec3 d=upv*(-cs)+tk*sn; float z=dot(d,UV3(p.cam.f)); if(z<0.08f) continue; float iz=1/z; float sx=dot(d,UV3(p.cam.r))*iz*fp,sy=dot(d,UV3(p.cam.u))*iz*fp;
      // photon direction where it was emitted: Doppler, beaming, gravitational redshift
      float sP2,cP2; sincos(Phi,&sP2,&cP2); vec3 eP=upv*(-sP2)+tk*cP2; vec3 er=upv*cP2+tk*sP2; vec3 nh=normalize(eP-er*sl)*-1.0f; float g=sqrt(max(1-1/r,0.02f))/(gam*max(1-dot(bt,nh),0.12f)); g=mix(1.0f,g,p.dop);
      uint hh=hashu(id*0x9E3779B1U+(uint)(p.frame*3+im)*0x7F4A7C15U),h2=hashu(hh); float coc=min(p.cam.aperture*abs(1/max(D,0.05f)-1/p.focus)*p.H*(1.0f/1080.0f),46.0f*p.H*(1.0f/1080.0f)); float sB,cB; uint h3=hashu(h2+7); sincos(TAU*u01(h3),&sB,&cB); float rb=sqrt(u01(hashu(h3+3)))*coc; sx+=rb*cB+(u01(hh)+u01(hh<<12)-1.0f)*p.soft; sy+=rb*sB+(u01(h2)+u01(h2<<12)-1.0f)*p.soft;
      int ix=(int)floor(sx+0.5f*p.W),iy=(int)floor(0.5f*p.H-sy); if(ix<0||iy<0||ix>=p.W||iy>=p.H) continue; int q=iy*p.W+ix;
      // which crossings of the disc lie in front of this image?
      float P1=atan2(-dot(up,UV3(0,1,0)),tk.y); P1=P1<0?P1+PI:P1; float m=floor((Phi-P1)*(1.0f/PI)+0.5f); float rel=Phi-(P1+m*PI); float Rd=sqrt(x.x*x.x+x.z*x.z); float th=0.055f*max(Rd,1.0f); float pass=Rd>p.rout*1.1f?(rel>0?1.0f:0.0f):smooth(-1.0f,1.0f,(rel>0?1.0f:-1.0f)*abs(x.y)/(1.4f*th)); float Tr=1; uniform int N=p.W*p.H;
      if(p.occ!=NULL){ for(uniform int c=0;c<2;c++){ float f=m>c?1.0f:(m==c?pass:0.0f); if(f>0){ 
            #pragma ignore warning(perf)
            float tt=p.occ[c*N+q]; Tr*=mix(1.0f,tt,f); } } }
      float I=min(w*F*fp*fp*iz*iz*iz,p.maxw*p.weight)*pow(g,3.0f)*Tr*p.cool; vec3 col=blackbody(Tm*g)*I; if(I<=0) continue;
      uniform int c0=o.n; uniform int k=packed_store_active(&o.idx[c0],q); packed_store_active((uniform int * uniform)&o.r[c0],intbits(col.x)); packed_store_active((uniform int * uniform)&o.g[c0],intbits(col.y)); packed_store_active((uniform int * uniform)&o.b[c0],intbits(col.z)); o.n=c0+k; } } }
