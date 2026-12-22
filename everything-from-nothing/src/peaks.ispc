// peaks.ispc -- a sea of clouds at sunset with eroded snow peaks standing in it. Units: kilometres.
#include "common.isph"
struct PeakP { Cam cam,camA,camB; int W,H,frame,spp; float t,expo; float sun[3]; float storm; float flash; float fpos[3]; float white; float top; float wind; float steps; float hz; float rainbow; };
// gradient noise with analytic derivatives
static noinline vec3 noised(vec2 p){ float fx=floor(p.x),fy=floor(p.y); int ix=(int)fx,iy=(int)fy; float x=p.x-fx,y=p.y-fy; float u=x*x*x*(x*(x*6-15)+10),v=y*y*y*(y*(y*6-15)+10),du=30*x*x*(x*(x-2)+1),dv=30*y*y*(y*(y-2)+1);
  uint a=lat2(ix,iy),b=lat2(ix+1,iy),c=lat2(ix,iy+1),d=lat2(ix+1,iy+1); 
  #define GX(h) ((float)(int)((h)&0xffff)*(2.0f/65535.0f)-1.0f)
  #define GY(h) ((float)(int)((h)>>16)*(2.0f/65535.0f)-1.0f)
  float ax=GX(a),ay=GY(a),bx=GX(b),by=GY(b),cx=GX(c),cy=GY(c),dx=GX(d),dy=GY(d); float va=ax*x+ay*y,vb=bx*(x-1)+by*y,vc=cx*x+cy*(y-1),vd=dx*(x-1)+dy*(y-1); float k=va-vb-vc+vd;
  return V3(va+u*(vb-va)+v*(vc-va)+u*v*k,ax+u*(bx-ax)+v*(cx-ax)+u*v*(ax-bx-cx+dx)+du*(v*k+vb-va),ay+u*(by-ay)+v*(cy-ay)+u*v*(ay-by-cy+dy)+dv*(u*k+vc-va)); }
static inline float gn(vec2 p){ float fx=floor(p.x),fy=floor(p.y); int ix=(int)fx,iy=(int)fy; float x=p.x-fx,y=p.y-fy; float u=x*x*x*(x*(x*6-15)+10),v=y*y*y*(y*(y*6-15)+10); uint a=lat2(ix,iy),b=lat2(ix+1,iy),c=lat2(ix,iy+1),d=lat2(ix+1,iy+1); return mix(mix(GX(a)*x+GY(a)*y,GX(b)*(x-1)+GY(b)*y,u),mix(GX(c)*x+GY(c)*(y-1),GX(d)*(x-1)+GY(d)*(y-1),u),v); }
static noinline float terrain(vec2 q,uniform int oct){ // ridged multifractal: every octave is weighted by the one before, so detail collects on the crests and valleys stay smooth
  vec2 p=V2(0.8f*q.x-0.6f*q.y,0.6f*q.x+0.8f*q.y)*0.118f+V2(3.7f,14.2f); p=p+V2(gn(p*0.8f+V2(7.7f,1.3f)),gn(p*0.8f+V2(1.7f,9.3f)))*0.55f; float w=1,b=1,h=0; for(uniform int i=0;i<oct;i++){ float n=gn(p)*1.75f; float r=1-abs(n); r*=r; if(i>2) r=mix(r,0.5f+0.5f*n,0.35f); r*=w; w=sat(r*1.9f); h+=r*b; b*=0.485f; p=V2(1.6f*p.x-1.2f*p.y,1.2f*p.x+1.6f*p.y)+V2(5.1f,2.9f); if(i==1) p=p+V2(gn(q*0.5f),gn(q*0.5f+V2(3.1f,5.7f)))*0.25f; }
  float mass=vnoise(q*0.045f+V2(3.3f,8.1f))*0.5f+0.5f; return -1.05f+h*2.55f*(0.62f+0.62f*mass); }
static noinline float ctop(const uniform PeakP &p,vec2 q){ vec2 w=q+V2(p.wind,0.3f*p.wind); float n=vnoise(w*0.21f)*0.55f+vnoise(w*0.47f+V2(9.1f,3.3f))*0.36f+vnoise(w*1.05f+V2(2.2f,7.7f))*0.20f; float tw=smooth(0.30f,0.95f,vnoise(w*0.115f+V2(31.0f,7.0f))); return p.top+0.30f*n+tw*0.75f; }
static noinline float billow(vec3 q,uniform int oct){ float s=0,a=0.5f; for(uniform int i=0;i<oct;i++){ s+=a*abs(vnoise(q)); a*=0.52f; q=V3(1.6f*q.y+1.2f*q.z,-1.6f*q.x+0.864f*q.y-0.96f*q.z,-1.2f*q.x-0.96f*q.y+1.28f*q.z)+V3(7.3f,-9.1f,5.7f); } return s; }
static noinline float dens(const uniform PeakP &p,vec3 q,uniform int oct){ float d=(ctop(p,V2(q.x,q.z))-q.y); if(oct>0&&d>-0.32f&&d<0.9f){ float b=billow(V3(q.x+p.wind,q.y*1.15f-p.t*0.02f,q.z+0.3f*p.wind)*2.1f,oct); d+=(b-0.36f)*0.95f; } return d; }
static noinline vec3 skycol(const uniform PeakP &p,vec3 rd,uniform vec3 L){ float mu=max(dot(rd,L),0.0f); float y=rd.y; vec3 z=V3(0.020f,0.055f,0.17f),m=V3(0.15f,0.17f,0.33f),h=V3(0.98f,0.42f,0.17f); float hz=exp(-max(y,0.0f)*7.5f); vec3 c=mix(z,m,exp(-max(y,0.0f)*2.6f)); float az=0.35f+0.65f*pow(sat(0.5f+0.5f*dot(normalize(V3(rd.x,0,rd.z)),normalize(UV3(L.x,0,L.z)))),2.0f); c=mix(c,h*az+V3(0.10f,0.06f,0.12f),hz*0.92f); c=c+V3(1.0f,0.50f,0.20f)*(pow(max(mu,0.0f),10.0f)*0.45f)+V3(1.0f,0.62f,0.30f)*(pow(max(mu,0.0f),90.0f)*1.6f)+V3(1.0f,0.80f,0.55f)*(pow(max(mu,0.0f),1200.0f)*9.0f);
  if(any(y>0.015f)){ float t=8.0f/max(y,0.02f); vec2 q=V2(rd.x,rd.z)*t; float n=vfbm(V3(q.x*0.050f+p.t*0.01f,q.y*0.13f,1.0f)+V3(vnoise(q*0.08f)*0.6f),5)+0.5f*vnoise(q*0.03f); float ci=smooth(0.05f,0.75f,n)*smooth(0.015f,0.14f,y)*smooth(0.9f,0.3f,y); c=c+(V3(1.0f,0.40f,0.24f)*(0.55f+2.2f*pow(max(mu,0.0f),6.0f)))*(ci*0.62f); }
  return c*(1-0.92f*p.storm); }
static inline float hg(float mu,uniform float g){ return (1-g*g)*0.0795775f/pow(1+g*g-2*g*mu,1.5f); }
static noinline float tshadow(vec3 q,uniform vec3 L,uniform int n){ float s=1; float t=0.10f; for(uniform int i=0;i<n;i++){ vec3 r=q+L*t; float d=r.y-terrain(V2(r.x,r.z),4); s=min(s,0.5f+7.0f*d/t); if(s<0) break; t*=1.62f; } return sat(s); }
// one camera sample: colour, and the distance that carries most of it
static noinline vec3 sample1(const uniform PeakP &p,vec3 rd,float jt,float &t00){
  uniform vec3 L=UV3(p.sun),O=UV3(p.cam.pos); uniform float pix=2.0f/(p.H*p.cam.focal); uniform vec3 SC=UV3(1.0f,0.52f,0.23f)*7.5f*(1-0.97f*p.storm); float mu=dot(rd,L);
      // terrain
      uniform float MX=60; float t=0.02f; bool hit=false; if(true){ float ymax=6.2f; float te=MX; if(rd.y>0) te=min(te,max((ymax-O.y)/max(rd.y,1e-4f),0.0f)); else if(O.y>ymax) t=max(t,(ymax-O.y)/rd.y); 
        for(uniform int i=0;i<(uniform int)p.steps;i++){ vec3 q=O+rd*t; float h=terrain(V2(q.x,q.z),6); float d=q.y-h; if(d<0.0011f*t){ hit=true; break; } t+=max(0.40f*d,0.0010f*t); if(t>te) break; if(q.y<0.6f) break; } }
      float tm=hit?t:MX; vec3 c; 
      if(hit){ vec3 q=O+rd*t; float e=max(t*pix*1.2f,0.0008f); vec2 v=V2(q.x,q.z); uniform int oc=11; float h0=terrain(v,oc),hx=terrain(v+V2(e,0),oc),hz=terrain(v+V2(0,e),oc); vec3 n=normalize(V3(h0-hx,e,h0-hz)); float E=0.05f; vec3 nb=normalize(V3(terrain(v-V2(E,0),5)-terrain(v+V2(E,0),5),2*E,terrain(v-V2(0,E),5)-terrain(v+V2(0,E),5)));
        float sn=smooth(0.42f,0.66f,n.y+0.10f*vnoise(v*9.0f)+0.16f*(q.y-2.4f)); vec3 rock=mix(V3(0.055f,0.045f,0.042f),V3(0.16f,0.115f,0.085f),sat(0.5f+0.5f*vnoise(V2(q.y*16.0f+vnoise(v*3.0f)*2.0f,v.x*0.7f)))); vec3 alb=mix(rock,V3(0.80f,0.86f,0.95f),sn); float nl=max(dot(n,L),0.0f); float sh=nl>0?tshadow(q+n*0.01f,L,11):0.0f; float ao=0.45f+0.55f*sat(nb.y*0.4f+0.9f*(q.y-p.top)); vec3 amb=V3(0.085f,0.125f,0.27f)*(0.5f+0.5f*n.y)+V3(0.33f,0.16f,0.12f)*(0.30f*(0.5f-0.5f*n.y)+0.10f); float wrap=sn*0.20f*sat(0.35f+dot(n,L))*sh; vec3 r=reflect(rd,n); 
        c=alb*(SC*((nl+wrap*0.5f)*sh*0.40f)+amb*(1.25f*ao*(1-0.8f*p.storm)))+SC*(sn*pow(max(dot(r,L),0.0f),22.0f)*sh*0.16f); // snow glints
        // spindrift: snow blown off the ridges, lit from behind
        }
      else c=skycol(p,rd,L);
      t00=tm;
      // clouds
      vec3 S=V3(0); float T=1; float ct=0,cw=0; { float yt=p.top+1.35f; float a=0.0f,b=tm; if(O.y>yt){ if(rd.y>=0) b=-1; else a=(yt-O.y)/rd.y; } else if(rd.y>0) b=min(b,(yt-O.y)/max(rd.y,1e-4f)); 
        if(b>a){ float tt=a+(0.010f+0.004f*a)*jt; float ph=0.62f*hg(mu,0.72f)+0.38f*hg(mu,-0.18f), ph2=hg(mu,0.30f); for(uniform int i=0;i<92;i++){ vec3 q=O+rd*tt; float dt; float d=dens(p,q,4); if(d>0){ dt=max(0.016f,0.0075f*tt); float sg=min(d*30.0f,26.0f)*(0.65f+0.35f*(1-p.storm)); 
                // light reaching this point: a few cheap taps towards the sun, plus the long shadows of the peaks
                float od=0; { float lt=0.035f; for(uniform int k=0;k<5;k++){ vec3 lq=q+L*lt; float ld=dens(p,lq,k<2?2:0); od+=clamp(ld,0.0f,1.0f)*lt*1.2f; lt*=2.15f; } } od*=17.0f; float ts=tshadow(q,L,7); float bot=exp(-max(ctop(p,V2(q.x,q.z))-q.y,0.0f)*3.2f); 
                float pw=1-0.72f*exp(-d*9.0f); vec3 li=SC*(ts*(ph*exp(-od)*2.3f+ph2*exp(-od*0.32f)*0.85f+0.055f*exp(-od*0.10f))*pw*1.55f)+V3(0.105f,0.135f,0.30f)*(0.30f+0.85f*bot)*(1-0.80f*p.storm)+V3(0.30f,0.13f,0.10f)*(0.10f*(1-p.storm));
                if(p.flash>0){ vec3 fl=q-UV3(p.fpos); float fd=dot(fl,fl); li=li+V3(0.55f,0.62f,1.0f)*(p.flash*(0.10f/(0.05f+fd))*(0.35f+1.3f*bot)); }
                float a_=1-exp(-sg*dt); S=S+li*(T*a_); ct+=tt*T*a_; cw+=T*a_; T*=1-a_; if(T<0.012f){ T=0; break; } }
              else dt=max(max(-d*0.55f,0.018f),0.0080f*tt); 
              tt+=dt; if(tt>b) break; } } }
      if(cw>0.3f) t00=ct/cw;
      // aerial perspective
      float fg=1-exp(-tm*0.020f); vec3 hc=skycol(p,normalize(V3(rd.x,0.03f,rd.z)),L); if(hit) c=mix(c,hc,fg); float fc=cw>0?1-exp(-(ct/max(cw,1e-3f))*0.0185f):0.0f; S=mix(S,hc*(1-T),fc); c=c*T+S; c=c+UV3(1.0f,0.45f,0.18f)*(p.hz*pow(max(mu,0.0f),5.0f)*0.10f*(1-p.storm));
      return c; }
static inline vec3 pxray(const uniform PeakP &p,float x,float y,float jx,float jy){ uniform float asp=(uniform float)p.W/p.H; return camray(p.cam,((x+0.5f+jx)*2.0f/p.W-1)*asp,1-(y+0.5f+jy)*2.0f/p.H); }
export void peaks_tile(const uniform PeakP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[],uniform float mv[]){
  uniform int N=p.W*p.H; uniform vec3 O=UV3(p.cam.pos);
  foreach_tiled(y=y0...y1,x=x0...x1){ float t00=60; float jt=fract(ign(x+41.0f,y+13.0f,p.frame)); vec3 c=sample1(p,pxray(p,x,y,0,0),jt,t00)*p.expo+V3(p.white);
    int i=y*p.W+x; out[i]=c.x; out[N+i]=c.y; out[2*N+i]=c.z; vec3 rd=pxray(p,x,y,0,0); float vx,vy; motionv(p.camA,p.camB,O+rd*t00,p.W,p.H,vx,vy); mv[i]=vx;mv[N+i]=vy; } }
// adaptive antialiasing: which pixels sit on an edge?
export uniform int peaks_edges(const uniform PeakP &p,uniform int y,const uniform float f[],uniform int idx[]){
  uniform int N=p.W*p.H,n=0; if(y<1||y>=p.H-1) return 0; foreach(x=1...p.W-1){ int i=y*p.W+x; float lo=1e9f,hi=0; for(uniform int k=0;k<5;k++){ int j=i+(k==1?-1:k==2?1:k==3?-p.W:k==4?p.W:0); 
      #pragma ignore warning(perf)
      float l=f[j]*0.25f+f[N+j]*0.6f+f[2*N+j]*0.15f; l=l/(1+l); lo=min(lo,l); hi=max(hi,l); }
    if(hi-lo>0.045f) n+=packed_store_active(&idx[n],i); } return n; }
export void peaks_refine(const uniform PeakP &p,const uniform int idx[],uniform int n,uniform int extra,uniform float col[]){
  foreach(k=0...n){ int i=idx[k]; int y=i/p.W,x=i-y*p.W; vec3 acc=V3(0); for(uniform int s=0;s<extra;s++){ float jx=fract(ign(x,y,p.frame)+0.754877666f*(s+1))-0.5f,jy=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*(s+1))-0.5f; float jt=fract(ign(x+41.0f,y+13.0f,p.frame)+0.618034f*(s+1)); float t0; vec3 c=sample1(p,pxray(p,x,y,jx*1.25f,jy*1.25f),jt,t0)*p.expo+V3(p.white); float w=1.0f/(1+0.25f*(c.x+c.y+c.z)); acc=acc+c*w; col[3*n+k]=(s==0?0.0f:col[3*n+k])+w; }
    col[k]=acc.x; col[n+k]=acc.y; col[2*n+k]=acc.z; } }
export uniform float peak_h(uniform float x,uniform float z){ float h=terrain(V2(x,z),7); return extract(h,0); }
export uniform float peak_top(const uniform PeakP &p,uniform float x,uniform float z){ float h=ctop(p,V2(x,z)); return extract(h,0); }
