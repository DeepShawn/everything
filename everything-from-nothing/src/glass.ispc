// glass.ispc -- pieces of a broken pane. Each is a flat convex polygon turning in space; it still carries its part of the old picture, bends the new one behind it, and glints.
#include "common.isph"
#define NSUB 8
struct Shard { float ex[12],ey[12],ed[12]; int ne; float cx,cy; float tint; float P[NSUB][3],X[NSUB][3],Y[NSUB][3],Z[NSUB][3]; };
struct GlassP { int W,H,ns; float F; const uniform float *uniform A; const uniform float *uniform B; float city,clear,edge,glint,opac; float lamp[3]; float seam,mirror; };
static inline vec3 tex(const uniform float *uniform T,uniform int W,uniform int H,float x,float y){ // screen coordinates (half heights), mirrored beyond the frame
  uniform float asp=(uniform float)W/H; float u=(x/asp*0.5f+0.5f)*W-0.5f; float v=(0.5f-0.5f*y)*H-0.5f; u=u<0?-u:u; v=v<0?-v:v; u=u>W-1.01f?2*(W-1.01f)-u:u; v=v>H-1.01f?2*(H-1.01f)-v:v; u=clamp(u,0.0f,W-1.01f); v=clamp(v,0.0f,H-1.01f); int ix=(int)u; int iy=(int)v; float ax=u-ix; float ay=v-iy; int i=iy*W+ix; uniform int N=W*H; vec3 r; float w0=(1-ax)*(1-ay); float w1=ax*(1-ay); float w2=(1-ax)*ay; float w3=ax*ay; r.x=T[i]*w0+T[i+1]*w1+T[i+W]*w2+T[i+W+1]*w3; r.y=T[N+i]*w0+T[N+i+1]*w1+T[N+i+W]*w2+T[N+i+W+1]*w3; r.z=T[2*N+i]*w0+T[2*N+i+1]*w1+T[2*N+i+W]*w2+T[2*N+i+W+1]*w3; return r; }
export void glass_tile(const uniform GlassP &p,const uniform Shard S[],const uniform int idx[],uniform int n,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[]){ // idx: far to near
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H; uniform float pix=2.0f/p.H;
  foreach_tiled(y=y0...y1,x=x0...x1){ int i=y*p.W+x; vec3 bg=V3(out[i],out[N+i],out[2*N+i]); vec3 acc=V3(0); for(uniform int s=0;s<p.ns;s++){ float jx=fract(ign(x,y,s*7)+0.754877666f*s)-0.5f; float jy=fract(ign(x+17.0f,y+59.0f,s*7)+0.569840296f*s)-0.5f; float sx=((x+0.5f+jx*0.8f)*2.0f/p.W-1)*asp; float sy=1-(y+0.5f+jy*0.8f)*2.0f/p.H; vec3 rd=V3(sx,sy,p.F); vec3 c=bg;
      for(uniform int k=0;k<n;k++){ const uniform Shard &q=S[idx[k]]; uniform vec3 P=UV3(q.P[s]); uniform vec3 Z=UV3(q.Z[s]); uniform vec3 X=UV3(q.X[s]); uniform vec3 Y=UV3(q.Y[s]); float dn=dot(rd,Z); float tt=dot(P,Z)/(abs(dn)<1e-4f?1e-4f:dn); if(tt<0.06f) continue; vec3 h=rd*tt-V3(P.x,P.y,P.z); float lx=dot(h,X); float ly=dot(h,Y); float d=1e9f; for(uniform int e=0;e<q.ne;e++) d=min(d,q.ed[e]-lx*q.ex[e]-ly*q.ey[e]); float fp=pix*tt*(p.F/max(abs(dn),0.18f)); float cov=sat(d/fp+0.5f); if(cov<=0) continue;
        vec3 rn=normalize(rd); float fa=dn>0?-1.0f:1.0f; vec3 nn=V3(Z.x,Z.y,Z.z)*fa; float cv=abs(dot(rn,nn)); vec3 rf=rn-nn*(2*dot(rn,nn));
        vec3 a=tex(p.A,p.W,p.H,q.cx+lx+p.mirror*nn.x,q.cy+ly+p.mirror*nn.y)*(1+p.seam*(q.tint-0.5f)); float side=dn>0?1.0f:0.55f; vec3 b=V3(0); if(p.clear>0) b=tex(p.B,p.W,p.H,sx+nn.x*0.30f+0.05f*lx,sy+nn.y*0.30f+0.05f*ly)*(0.94f-0.30f*pow(1-cv,3.0f));
        // light: the lamp ahead, the neon left and right
        float s1=max(dot(rf,UV3(p.lamp)),0.0f); vec3 sp=V3(1.0f,0.86f,0.66f)*(pow(s1,120.0f)*7.0f+pow(s1,14.0f)*0.35f); float s2=max(dot(rf,normalize(V3(-0.92f,0.25f,-0.32f))),0.0f); float s3=max(dot(rf,normalize(V3(0.90f,-0.18f,-0.40f))),0.0f); float s4=max(dot(rf,normalize(V3(0.10f,0.95f,-0.30f))),0.0f); sp=sp+V3(1.0f,0.16f,0.62f)*(pow(s2,22.0f)*1.5f)+V3(0.10f,0.72f,1.0f)*(pow(s3,22.0f)*1.6f)+V3(0.75f,0.88f,1.0f)*(pow(s4,60.0f)*3.4f); float fr=0.06f+0.94f*pow(1-cv,5.0f);
        // the broken edge: a bevel that catches light, brighter where it faces the lamp
        float be=smooth(0.0085f,0.0f,d); float line=smooth(0.0030f+0.7f*fp,0.0f,d); vec3 ec=V3(0.62f,0.92f,1.0f)*(p.edge*(0.12f*be+0.95f*line)*(0.25f+0.9f*q.tint+1.2f*s1)); a=a*(1-0.55f*p.seam*be); /* the crack itself: dark beside bright */
        vec3 g=a*(p.city*side*(0.30f+0.70f*cv))+b*p.clear+sp*(p.glint*(0.30f+fr))+ec; float op=cov*mix(p.opac,1.0f,max(fr,line)); c=c*(1-op)+g*op; }
      float w=1.0f/(1+0.15f*(c.x+c.y+c.z)); acc=acc+V3(c.x*w,c.y*w,c.z*w); }
    acc=acc*(1.0f/p.ns); float w=1.0f/max(1-0.15f*(acc.x+acc.y+acc.z),0.02f); out[i]=acc.x*w; out[N+i]=acc.y*w; out[2*N+i]=acc.z*w; } }

// ---- a pearl with a world inside. A: the hall around it (also in out), B: the picture inside. Small, it is nacre and mirror; close by, clear glass that bends what it holds.
struct BallP { int W,H; float cx,cy,R; const uniform float *uniform A; const uniform float *uniform B; float nacre,inner,glow,t,foc,view; };
export void ball_tile(const uniform BallP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[]){
  uniform int N=p.W*p.H; uniform float asp=(uniform float)p.W/p.H; uniform float pix=2.0f/p.H; uniform float sc=sqrt(sqrt(1+pow(p.view/p.R,4.0f)));
  foreach_tiled(y=y0...y1,x=x0...x1){ float sx=((x+0.5f)*2.0f/p.W-1)*asp; float sy=1-(y+0.5f)*2.0f/p.H; float dx=sx-p.cx; float dy=sy-p.cy; float r=sqrt(dx*dx+dy*dy); int i=y*p.W+x; vec3 o=V3(out[i],out[N+i],out[2*N+i]); float cov=sat((p.R-r)/pix+0.5f);
    if(cov>0){ float q=min(r/p.R,0.9998f); float nz=sqrt(1-q*q); float nx=dx/p.R; float ny=dy/p.R; vec3 n=V3(nx,ny,nz);
      float k=rsqrt(1-0.93f*q*q)*sc; vec3 b=V3(0); uniform float bl=1.5f*pix; for(uniform int j=0;j<4;j++){ uniform float jx=(j&1)?0.25f:-0.25f; uniform float jy=(j&2)?0.25f:-0.25f; b=b+tex(p.B,p.W,p.H,(dx+jx*pix)*k,(dy+jy*pix)*k)*0.25f; }
      float rx=2*nz*nx; float ry=2*nz*ny; float rz=1-2*nz*nz; float w=p.foc/max(rz+0.18f*nz,0.10f); vec3 a=V3(0); for(uniform int j=0;j<5;j++){ uniform float jx=j==4?0.0f:(j&1)?0.008f:-0.008f; uniform float jy=j==4?0.0f:(j&2)?0.008f:-0.008f; a=a+tex(p.A,p.W,p.H,sx+(rx+jx*nz)*w,sy+(ry+jy*nz)*w)*0.2f; }
      float fr=0.03f+0.97f*pow(1-nz,3.4f); float g=nz*1.55f+0.10f*sin(3*nx+2.1f*ny+p.t*1.3f)+p.t*0.05f; vec3 film=V3(0.5f+0.5f*cos(TAU*g),0.5f+0.5f*cos(TAU*(g+0.33f)),0.5f+0.5f*cos(TAU*(g+0.62f)));
      vec3 clear=b*((1-fr)*p.inner*(0.45f+0.55f*nz))+a*(fr*1.15f)*(V3(0.55f)+film*0.75f)+film*(0.030f*sqr(1-nz)+0.010f*(1-nz));
      float dl=0.5f+0.5f*dot(n,normalize(V3(-0.45f,0.62f,0.64f))); vec3 h=normalize(V3(-0.225f,0.31f,0.82f)); float s1=max(dot(n,h),0.0f); vec3 body=(V3(0.80f,0.72f,0.64f)*0.62f+film*0.38f)*(0.05f+0.42f*dl*dl)+a*(0.16f+0.60f*fr); 
      vec3 c=mix(clear,body,p.nacre)+V3(1.0f,0.97f,0.92f)*(pow(s1,260.0f)*1.6f+pow(s1,30.0f)*0.06f)*(0.35f+0.65f*p.nacre)+V3(1.0f,0.70f,0.36f)*(p.glow*(exp(-q*q*7.0f)*1.6f+0.25f*(1-q))); o=mix(o,c,cov); }
    out[i]=o.x; out[N+i]=o.y; out[2*N+i]=o.z; } }
