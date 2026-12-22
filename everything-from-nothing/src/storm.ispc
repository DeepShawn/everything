// storm.ispc -- falling through the eye of a storm: a helical wall of cloud lit from inside by lightning; the city waits at the bottom.
#include "common.isph"
struct StormP { Cam cam; int W,H,frame,spp; float t,V,swirl,twist,zend; int nfl; float fx[8],fy[8],fz[8],fi[8]; float sun,glow,dens,expo,fog,shutter,open; float ax0,ay0; float zs; };
static inline float npy(vec3 p,uniform int per,uniform int salt){
  float fx=floor(p.x),fy=floor(p.y),fz=floor(p.z); int ix=(int)fx,iy=(int)fy,iz=(int)fz+salt*131; float x=p.x-fx,y=p.y-fy,z=p.z-fz; iy=iy%per; iy=iy<0?iy+per:iy; int iy1=iy+1==per?0:iy+1;
  float u=x*x*(3-2*x),v=y*y*(3-2*y),w=z*z*(3-2*z);
  float a=mix(grd(lat3(ix,iy,iz),x,y,z),grd(lat3(ix+1,iy,iz),x-1,y,z),u), b=mix(grd(lat3(ix,iy1,iz),x,y-1,z),grd(lat3(ix+1,iy1,iz),x-1,y-1,z),u);
  float c=mix(grd(lat3(ix,iy,iz+1),x,y,z-1),grd(lat3(ix+1,iy,iz+1),x-1,y,z-1),u), d=mix(grd(lat3(ix,iy1,iz+1),x,y-1,z-1),grd(lat3(ix+1,iy1,iz+1),x-1,y-1,z-1),u);
  return mix(mix(a,b,v),mix(c,d,v),w); }
static inline float axx(float z){ return 0.34f*sin(0.46f*z)+0.12f*sin(1.1f*z+2.0f); }
static inline float axy(float z){ return 0.34f*cos(0.39f*z+0.7f)+0.12f*sin(0.9f*z); }
// signed "depth into the cloud wall"
static noinline float wall(const uniform StormP &p,vec3 q,uniform int oct,uniform float t){
  float zz=q.z+p.zs; float x=q.x-(axx(zz)-p.ax0); float y=q.y-(axy(zz)-p.ay0); float r=sqrt(x*x+y*y); float u=fract((atan2(y,x)+p.twist*zz-p.swirl*t)*(1.0f/TAU)); 
  float d=r-1.12f; if(d<-0.90f) return d; 
  float n=0.60f*npy(V3(r*1.1f,u*3,zz*0.30f),3,1)+0.42f*npy(V3(r*2.1f,u*8,zz*0.55f),8,2); float w=npy(V3(r*1.7f,u*7,zz*1.3f),7,7)*0.5f; d+=n*1.45f; float s=0; float a=0.5f; uniform float f=1; uniform int per=17;
  for(uniform int i=0;i<oct;i++){ s+=a*abs(npy(V3((r+w*0.25f)*2.9f*f,u*per,zz*2.6f*f+w),per,3+i)); a*=0.52f; f*=2; per*=2; } d+=(s*2.3f-0.40f)*0.85f; 
  float e=q.z-p.zend+0.35f*n; d-=2.6f*smooth(-0.45f,0.30f,e); return d; }
export void storm_tile(const uniform StormP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[],uniform float alpha[],uniform float mv[]){
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H; uniform float fpx=p.cam.focal*0.5f*p.H;
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float at=0; float dm=6; for(uniform int s=0;s<p.spp;s++){ float jx=fract(ign(x,y,p.frame)+0.754877666f*s)-0.5f; float jy=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s)-0.5f; vec3 rd=camray(p.cam,((x+0.5f+jx)*2.0f/p.W-1)*asp,1-(y+0.5f+jy)*2.0f/p.H); float jt=fract(ign(x+41.0f,y+13.0f,p.frame)+0.618034f*s);
      vec3 S=V3(0); float T=1; float t=0.10f+0.05f*jt; float cw=0; float ct=0; uniform float zmax=min(p.zend+0.9f,13.0f); float tmx=zmax/max(rd.z,0.05f); tmx=min(tmx,16.0f); if(rd.z<=0.02f) tmx=3;
      for(uniform int i=0;i<96;i++){ if(t>tmx) break; vec3 q=rd*t; float d=wall(p,q,4,p.t); float dt; if(d>0){ dt=0.020f+0.0125f*t; float pw=1-0.80f*exp(-d*7.0f); float deep=exp(-d*2.4f); float zr=q.z; float ph=atan2(q.y,q.x);
            float up=max(wall(p,q+V3(-0.35f*q.x,-0.35f*q.y,0.16f),2,p.t),0.0f); float dn=max(wall(p,q+V3(-0.20f*q.x,-0.20f*q.y,-0.20f),2,p.t),0.0f); float ao=exp(-up*5.0f); // how open is this pocket towards the eye, and towards the sky above
            float near=smooth(0.15f,2.6f,zr); vec3 li=V3(0.010f,0.015f,0.040f)*((0.10f+1.2f*ao)*(0.3f+0.7f*near));
            for(uniform int k=0;k<p.nfl;k++) if(p.fi[k]>0.004f){ vec3 L=UV3(p.fx[k],p.fy[k],p.fz[k])-q; float d2=dot(L,L); vec3 ld=L*rsqrt(d2+1e-4f); float od=max(wall(p,q+ld*0.10f,2,p.t),0.0f)*3.0f+max(wall(p,q+ld*0.28f,2,p.t),0.0f)*5.0f; float body=0.16f/(0.05f+d2)*(0.25f+0.75f*near); li=li+mix(V3(0.34f,0.43f,1.30f),V3(1.0f,1.02f,1.22f),sat(body*0.7f))*(p.fi[k]*body*(0.12f+1.15f*exp(-od))*(0.30f+0.70f*pw)); }
            float gb=exp(-max(p.zend-zr,0.0f)*1.05f); float mix1=0.5f+0.5f*sin(ph*2.0f+zr*0.8f); li=li+mix(V3(0.08f,0.42f,0.60f),V3(0.55f,0.16f,0.62f),mix1)*(p.glow*gb*(0.04f+1.1f*ao*ao)*(0.10f+0.90f*smooth(0.0f,1.5f,zr))); li=li+V3(1.0f,0.50f,0.24f)*(p.sun*exp(-zr*0.45f)*(0.03f+1.0f*exp(-dn*9.0f))*(0.25f+0.75f*smooth(0.0f,1.2f,zr)));
            float a=1-exp(-min(d*24.0f,20.0f)*p.dens*dt); S=S+li*(T*a); ct+=t*T*a; cw+=T*a; T*=1-a; if(T<0.012f){ T=0; break; } }
          else { dt=max(-d*0.46f,0.022f+0.010f*t); float fa=p.fog*dt; vec3 fl=V3(0.016f,0.022f,0.05f); for(uniform int k=0;k<p.nfl;k++) if(p.fi[k]>0.004f){ vec3 L=UV3(p.fx[k],p.fy[k],p.fz[k])-q; fl=fl+V3(0.42f,0.50f,1.10f)*(p.fi[k]*0.05f/(0.12f+dot(L,L))); } S=S+fl*(T*fa); T*=1-fa; }
          t+=dt; }
      acc=acc+S; at+=T; if(s==0) dm=cw>0.05f?ct/cw:tmx; }
    int i=y*p.W+x; uniform float k=1.0f/p.spp; out[i]=acc.x*k*p.expo; out[N+i]=acc.y*k*p.expo; out[2*N+i]=acc.z*k*p.expo; alpha[i]=at*k; alpha[N+i]=at*k; alpha[2*N+i]=at*k;
    // the wall rushes up and turns while the shutter is open
    vec3 rd=camray(p.cam,((x+0.5f)*2.0f/p.W-1)*asp,1-(y+0.5f)*2.0f/p.H); vec3 q=rd*max(dm,0.25f); uniform float dz=p.V*p.shutter; uniform float om=(p.swirl-p.twist*p.V)*p.shutter; vec3 b=q; b.z=max(b.z-dz,0.08f); rotu(b.x,b.y,om); float za=max(dot(q,UV3(p.cam.f)),0.05f); float zb=max(dot(b,UV3(p.cam.f)),0.05f);
    mv[i]=(dot(b,UV3(p.cam.r))/zb-dot(q,UV3(p.cam.r))/za)*fpx; mv[N+i]=-(dot(b,UV3(p.cam.u))/zb-dot(q,UV3(p.cam.u))/za)*fpx; } }
