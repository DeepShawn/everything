// zoom.ispc -- plays the log-polar strip back as an endless dive; near the end the Riemann map of the Mandelbrot set
// (Douady-Hubbard: outside of M = outside of a disc) turns the last island into a perfect black circle.
#include "common.isph"
struct ZTex { float mu; unsigned int16 de; unsigned int16 an; };
struct ZoomP { const uniform ZTex *uniform T; int TW,TH; float top,dl; float h,h1; int W,H,frame,spp; float roll,twist,t,cyc,lx,ly,lz,expo; float gold[3],ink[3]; float sig; float phi; int nb; float b[256]; float drag; float glow; float pulse; float hot; float mu0; float vig; float ringw; float flow; float rings,ringg; float tree,front,cx,cy; float puls[4]; float inner; float beat; float calm; int nr; int rn[8]; int rs[8]; float rl[8]; float rp[8]; float cen; const uniform float *uniform lut; float luth,lutd; int lutn; float loc; float pulk; float c0; float bR,bx,by,bsc; };
static inline float enc_unused(float x){ return x; }
// w with c_sig(w)=q, where c_sig(w)=w-1/2+sig*sum b_m w^-m ; q is relative to -1/2
static inline vec2 cdiv(vec2 a,vec2 b){ float k=1/max(dot(b,b),1e-20f); return V2((a.x*b.x+a.y*b.y)*k,(a.y*b.x-a.x*b.y)*k); }
static inline void series(const uniform ZoomP &p,vec2 w,vec2 &S,vec2 &dS){ vec2 v=cdiv(V2(1,0),w); vec2 s=V2(0,0),d=V2(0,0); float r=length(w); uniform int n=p.nb; if(all(r>1.8f)) n=min(n,40); for(uniform int m=n;m>=1;m--){ d=V2(d.x*v.x-d.y*v.y+s.x,d.x*v.y+d.y*v.x+s.y); s=V2(s.x*v.x-s.y*v.y+p.b[m],s.x*v.y+s.y*v.x); } // s=sum b_m v^(m-1), d=ds/dv
  S=V2(s.x*v.x-s.y*v.y,s.x*v.y+s.y*v.x); vec2 e=V2(s.x+d.x*v.x-d.y*v.y,s.y+d.x*v.y+d.y*v.x); vec2 v2=V2(v.x*v.x-v.y*v.y,2*v.x*v.y); dS=V2(-(e.x*v2.x-e.y*v2.y),-(e.x*v2.y+e.y*v2.x)); }
static inline vec2 morph(const uniform ZoomP &p,vec2 q,bool &inside){ // screen point -> point of the original picture (both relative to -1/2, units of the island)
  vec2 w=q; float r=length(q); w=w*(max(r,1.06f)/max(r,1e-4f)); for(uniform int i=0;i<14;i++){ vec2 S,dS; series(p,w,S,dS); vec2 F=w+S*p.sig-q; vec2 J=V2(1+p.sig*dS.x,p.sig*dS.y); vec2 st=cdiv(F,J); float l=length(st); st=st*(min(l,0.25f)/max(l,1e-9f)); w=w-st; float a=length(w); if(a<0.985f) w=w*(0.985f/a); }
  vec2 S,dS; series(p,w,S,dS); vec2 F=w+S*p.sig-q; inside=length(w)<1.0f||dot(F,F)>4e-5f; return w+S; }
// The dive is watched through a conformal lens w=F(Z), F=Z*prod(1+(A/Z)^n)^-s. Inside a ring of n poles the plane is wrapped n more times around the
// centre, inside a ring of n zeros n times less. Wrapped c times, c decades of depth pass while the picture grows by one: 42 decades, and every frame stays sharp.
// lw+i*aw=ln w ; J=dln w/dln Z
static inline void lens(const uniform ZoomP &p,float lr,float th,uniform float h,float &lw,float &aw,vec2 &J){ lw=lr+h+p.c0; aw=th+p.roll; J=V2(1,0);
  for(uniform int i=0;i<p.nr;i++){ uniform float n=p.rn[i]; uniform float s=p.rs[i]; float E=n*(p.rl[i]-lr-h); float f=n*(p.rp[i]-th-p.roll); if(all(E>12.0f)){ lw-=s*E; aw-=s*f; J.x+=s*n; continue; } if(all(E<-12.0f)) continue;
    float g=exp(-abs(E)); float sn; float cs; sincos(E>0?-f:f,&sn,&cs); vec2 q=V2(g*cs,g*sn); vec2 d=V2(1+q.x,q.y); float m=max(dot(d,d),1e-10f); float Lr=0.5f*log(m); float La=atan2(d.y,d.x); vec2 o=V2(d.x/m,-d.y/m); vec2 rt=V2(q.x*o.x-q.y*o.y,q.x*o.y+q.y*o.x); if(E>0){ Lr+=E; La+=f; rt=o; } lw-=s*Lr; aw-=s*La; J=J+rt*(s*n); } }
static inline vec3 pal(const uniform ZoomP &p,float x){ // ink -> lapis -> electric teal -> pearl -> amber -> garnet -> ink
  x=fract(x)*6; vec3 a=V3(0.004f,0.007f,0.024f),b=V3(0.008f,0.045f,0.190f),c=V3(0.015f,0.300f,0.420f),d=V3(0.80f,0.72f,0.56f),e=V3(0.98f,0.42f,0.06f),g=V3(0.20f,0.012f,0.030f); vec3 r=mix(a,b,smooth(0,1,x)); r=mix(r,c,smooth(1,2,x)); r=mix(r,d,smooth(2.1f,3,x)); r=mix(r,e,smooth(3,4,x)); r=mix(r,g,smooth(4,5,x)); r=mix(r,a,smooth(5,6,x)); return r; }
// The outside of M is the outside of a disc, seen through one conformal map. Pull a straight fan of rays back through it and every ray
// forks each time the potential halves: 3, 6, 12, 24 ... a tree whose leaves are the coastline. (exact Bottcher coordinate, a few terms)
static vec3 studio(vec3 n,vec3 warm){ float ry=2*n.z*n.y,rx=2*n.z*n.x,rz=2*n.z*n.z-1; float a=smooth(0.05f,0.85f,ry+0.25f*rx),b=smooth(0.35f,0.90f,-ry*0.6f-rx*0.7f); float st=exp(-sqr((rx*0.75f-ry*0.45f-0.42f)*9.0f)); return V3(0.004f,0.004f,0.010f)+warm*(a*0.62f+0.05f*max(rz,0.0f))+V3(0.03f,0.14f,0.62f)*(b*0.34f)+(warm+V3(0.35f,0.35f,0.30f))*(st*0.75f); }
static noinline vec3 raytree(const uniform ZoomP &p,vec2 c,float pxs,float rota,vec3 base){
  const uniform float LR=1.25f,K=6.0f,R2=12.1825f; vec2 z=c,d=V2(1,0); int n=1; float r2=dot(z,z); while(r2<R2&&n<56){ d=V2(2*(z.x*d.x-z.y*d.y)+1,2*(z.x*d.y+z.y*d.x)); z=V2(z.x*z.x-z.y*z.y+c.x,2*z.x*z.y+c.y); r2=dot(z,z); n++; } if(r2<R2) return base;
  vec2 g=V2(d.x*z.x+d.y*z.y,d.y*z.x-d.x*z.y)*(1/r2); float gl=max(length(g),1e-20f); float X=0.5f*log(r2),Y=atan2(z.y,z.x); vec2 y=z; float k_=0.5f; for(uniform int j=0;j<3;j++){ vec2 q=V2(y.x*y.x-y.y*y.y,2*y.x*y.y); vec2 e=cdiv(c,q); X+=k_*0.5f*log(max(sqr(1+e.x)+e.y*e.y,1e-12f)); Y+=k_*atan2(e.y,1+e.x); y=q+c; k_*=0.5f; if(all(dot(y,y)>1e12f)) break; }
  uniform float cw=TAU/K; float U=Y/cw; float w=1-log(max(X/LR,1e-6f))*1.442695f; if(w<0&&n>1){ U*=0.5f; X*=0.5f; gl*=0.5f; w+=1; n-=1; } if(w>1){ U*=2; X*=2; gl*=2; w-=1; n+=1; } w=clamp(w,-4.0f,1.0f); float u=fract(U); float S=(n-1)+w; float upx=1/(gl*pxs); // pixels per radian of this level
  vec2 eX=V2(g.x,-g.y)*rsqrt(max(dot(g,g),1e-30f)); { float cr,sr; sincos(-rota,&sr,&cr); eX=V2(eX.x*cr-eX.y*sr,eX.x*sr+eX.y*cr); } vec2 eY=V2(-eX.y,eX.x);
  float cellpx=cw*upx; float lod=smooth(5.0f,16.0f,cellpx)*p.tree; if(lod<=0) return base; float lev=S; vec3 warm=mix(V3(1.00f,0.44f,0.070f),V3(1.00f,0.30f,0.085f),0.5f+0.5f*sin(lev*1.3f)); vec3 cool=mix(V3(0.05f,0.42f,1.45f),V3(0.62f,0.13f,1.30f),0.5f+0.5f*sin(lev*0.9f+p.t*1.6f));
  float pu=0; for(uniform int j=0;j<4;j++){ float a=p.puls[j]-S; pu+=a>0?exp(-a*2.2f)*smooth(0.0f,0.55f,a)*1.25f:0; } pu*=p.pulk;
  // engraving: hair-fine rays and level lines behind the tree
  { float hf=abs(fract(U*12)-0.5f)*cellpx*(1/12.0f); float hl=exp(-sqr(hf*1.05f)); float lv=abs(fract(w*4+0.5f)-0.5f)*0.25f*0.6931f*X*upx; float hr=exp(-sqr(lv*1.05f)); float ln=smooth(18.0f,60.0f,cellpx); base=base+((V3(0.03f,0.12f,0.40f)*0.40f+V3(0.10f,0.30f,0.62f)*(1.6f*pu))*(ln*(hl*0.24f+hr*0.22f)))*p.tree; }
  float side=u<0.5f?-1.0f:1.0f; float w1=max(w,0.0f); float sw=w1*w1*(3-2*w1); float uc=0.5f+side*0.25f*sw; float mu=-side*0.25f*6*w1*(1-w1)*cw/(0.6931f*X); float im=rsqrt(1+mu*mu); float dn=(u-uc)*cw*im; float hw=0.036f*cw*pow(2.0f,-w); float ag=p.front-S; float tip=sat(ag*1.8f); hw*=sqrt(tip); vec2 eP=(eY-eX*mu)*im;
  float q=dn/max(hw,1e-6f),aq=abs(q),hpx=hw*upx; float cov=ag>0?sat((1-aq)*hpx+0.5f)*min(1.0f,hpx*2):0; float off=max(abs(dn)-hw,0.0f); float ao=exp(-off/max(hw*0.9f,1e-6f))*(ag>0?1:0); base=base*(1-0.62f*ao*lod); vec3 pc=warm*1.5f+V3(0.34f,0.30f,0.24f); base=base+pc*(lod*pu*(0.22f*exp(-off/max(hw*1.6f,1e-6f))+0.040f*exp(-off/max(hw*7.0f,1e-6f)))*tip);
  q=clamp(q,-0.999f,0.999f); vec3 nn=V3(q*eP.x,q*eP.y,sqrt(1-q*q)); vec3 L=V3(p.lx,p.ly,p.lz); float dif=max(dot(nn,L),0.0f); vec3 col=studio(nn,warm)*(0.25f+0.95f*dif)+warm*(dif*dif*0.10f); float tg=exp(-sqr(max(ag,0.0f)*5.0f)); col=col+(pc+V3(0.5f,0.5f,0.5f))*(pu*1.1f*(0.25f+0.75f*nn.z*nn.z))+V3(1.0f,0.85f,0.60f)*(tg*2.2f*p.tree);
  vec3 o=mix(base,col,cov*lod);
  // a pearl at every fork
  { float rb=0.056f*cw; float ax=X-2*LR,ay=(u-0.5f)*cw; float bx=(X-LR)*2,by=(u-0.5f-side*0.25f)*2*cw; bool f=ax*ax+ay*ay<bx*bx+by*by; float sc=f?1.0f:0.5f; float qx=f?ax:bx,qy=f?ay:by; float Sn=f?(float)(n-1):(float)n; float gr=sat((p.front-Sn)*2.5f); gr=gr*(2-gr); rb*=gr; float dd=sqrt(qx*qx+qy*qy)/max(rb,1e-6f); float bpx=rb*upx*sc; if(gr>0&&dd<1.0f+1/max(bpx,0.3f)){ float cv=sat((1-dd)*bpx+0.5f)*min(1.0f,bpx*2); float dc=min(dd,0.999f); float sx=qx/max(rb,1e-6f)*(dc/max(dd,1e-6f)),sy=qy/max(rb,1e-6f)*(dc/max(dd,1e-6f)); vec3 m=V3(sx*eX.x+sy*eY.x,sx*eX.y+sy*eY.y,sqrt(1-dc*dc)); float fr=pow(max(1-m.z,0.0f),3.0f); float dl=max(dot(m,L),0.0f); vec3 pr=mix(V3(0.20f,0.36f,0.72f),V3(0.85f,0.42f,0.40f),0.5f+0.5f*sin(5*m.z+lev)); vec3 bc=studio(m,V3(0.8f,0.6f,0.45f))*(0.25f+0.75f*fr)+pr*(0.05f+0.34f*dl)+V3(1,1,1)*(pow(max(dot(m,normalize(L+V3(0,0,1))),0.0f),90.0f)*3.0f)+(pc+V3(0.6f,0.6f,0.6f))*(pu*2.2f+0.02f)*(0.3f+0.7f*m.z); o=mix(o,bc,cv*lod); } }
  return o; }
// The inside has exact coordinates too: the multiplier of the attracting cycle maps the heart and the head of M onto discs. Engrave them like obsidian:
// a ray at every rational angle p/q (there a bulb with q arms is attached), rings that crowd towards the shore, light running outwards on the beat.
static noinline vec3 obsidian(const uniform ZoomP &p,vec2 c,float pxs,float rota){
  vec2 a=V2(1-4*c.x,-4*c.y); float m=length(a); vec2 s=V2(sqrt(max(0.5f*(m+a.x),0.0f)),sqrt(max(0.5f*(m-a.x),0.0f))); if(a.y<0) s.y=-s.y; vec2 l=V2(1-s.x,-s.y); vec2 J=cdiv(V2(2,0),s); if(dot(l,l)>=1){ l=V2(4*(c.x+1),4*c.y); J=V2(4,0); if(dot(l,l)>=1) return V3(0); }
  float r=length(l),jl=max(length(J),1e-9f),px=1/(jl*pxs); float an=atan2(l.y,l.x)*(1/TAU); float v=-log(max(1-r,1e-6f))*2.6f; float k=0;
  for(uniform int q=1;q<=12;q++){ float z=an*q; float d=abs(z-round(z))*(TAU/q)*r*px; k+=exp(-sqr(d*0.85f))*(1.0f/(0.7f+0.45f*q))*smooth(6.0f,30.0f,TAU*r*px/q); }
  float sp=(1-r)/2.6f*px; float dr=abs(fract(v+0.5f)-0.5f)*sp; float rg=exp(-sqr(dr*0.85f))*smooth(3.0f,14.0f,sp); float pu=0; for(uniform int j=0;j<3;j++){ float b=(p.beat+j)*5.5f-v; pu+=b>0?exp(-b*1.3f)*smooth(0.0f,0.35f,b):0; }
  vec3 cool=mix(V3(0.05f,0.42f,1.45f),V3(0.62f,0.13f,1.30f),0.5f+0.5f*sin(v*0.8f+p.t*1.6f+2)); vec3 o=V3(1.0f,0.46f,0.10f)*((0.045f+0.05f*r*r)*(k+0.7f*rg))+cool*(pu*(0.55f*(k+rg)+0.035f));
  float cr,sr; sincos(-rota,&sr,&cr); vec2 g=V2(J.x*l.x+J.y*l.y,J.x*l.y-J.y*l.x)*(1/jl); g=V2(g.x*cr-g.y*sr,g.x*sr+g.y*cr); float nz=sqrt(max(1-r*r,0.0f)); vec3 n=V3(g.x,g.y,nz); vec3 h=normalize(V3(p.lx,p.ly,p.lz+1.0f)); float hs=max(dot(n,h),0.0f);
  float rim=r*r; rim*=rim; rim*=rim; rim*=rim; return o+V3(0.35f,0.55f,1.0f)*(pow(hs,26.0f)*0.075f+pow(hs,240.0f)*0.55f)+V3(0.10f,0.22f,0.80f)*(rim*0.10f); }
export void zoom_tile(const uniform ZoomP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[]){
  uniform int N=p.W*p.H; uniform float ih=2.0f/p.H; uniform float idl=1/p.dl; uniform bool mor=p.sig<1;
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float px=(x+0.5f-0.5f*p.W)*ih,py=(0.5f*p.H-(y+0.5f))*ih; float r0=sqrt(px*px+py*py); float mag=p.TW/(TAU*max(r0,0.002f)*0.5f*p.H); // texels per pixel
    float L0=0; float A0=0; float T0=0; float jm=1; vec2 J=V2(1,0); vec2 Jz=V2(0,0); if(p.nr>0){ float l0=log(max(r0,1e-4f)); T0=atan2(py,px); lens(p,l0,T0,0.5f*(p.h+p.h1),L0,A0,J); jm=max(length(J),1e-4f); float ir=1/max(r0*r0,1e-7f); Jz=V2((J.x*px+J.y*py)*ir,(J.y*px-J.x*py)*ir); mag*=max(jm/p.cen,0.6f); }
    int ns=(int)clamp(p.spp*(1+mag*0.5f),(float)p.spp,(float)p.spp*6); vec2 M0=V2(px,py); vec2 Jx=V2(1,0),Jy=V2(0,1); bool ins=false; 
    if(mor){ uniform float e=0.004f; bool i2,i3; uniform float k=p.ringw; M0=morph(p,V2(px,py)*k,ins)*(1/k); vec2 A=morph(p,V2(px+e,py)*k,i2)*(1/k),B=morph(p,V2(px,py+e)*k,i3)*(1/k); Jx=(A-M0)*(1/e); Jy=(B-M0)*(1/e); }
    float bj=1; if(p.bR>0){ /* seen inside a ball of glass: every ray is bent before it meets the picture */ float dx=px-p.bx; float dy=py-p.by; uniform float iR=1/(p.bR*p.bR); float q2=(dx*dx+dy*dy)*iR; if(q2>1.03f) continue; float q=min(q2,1.0f); float sq=1-0.80f*q; float ks=p.bsc*rsqrt(sq); float g=ks*0.80f/sq*iR; M0=V2(dx*ks,dy*ks); Jx=V2(ks+dx*dx*g,dx*dy*g); Jy=V2(dx*dy*g,ks+dy*dy*g); bj=sqrt(max(Jx.x*Jy.y-Jx.y*Jy.x,1e-6f)); r0=max(length(M0),1e-5f)/bj; mag=p.TW/(TAU*max(r0,0.002f)*0.5f*p.H);  ns=(int)clamp(p.spp*(1+mag*0.5f),(float)p.spp,(float)p.spp*6); }
    if(!ins) for(int s=0;s<ns;s++){ float u=fract(ign(x,y,p.frame)+0.754877666f*s),v=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s),q=(s+fract(ign(x+41.0f,y+13.0f,p.frame)+0.618034f*s))/ns; float ax=(u-0.5f)*ih,ay=(v-0.5f)*ih; vec2 P=M0+Jx*ax+Jy*ay; float r2=max(dot(P,P),1e-9f); float lr=0.5f*log(r2); float th=atan2(P.y,P.x); float re=sqrt(r2)/bj;
      float h=mix(p.h,p.h1,q); float lw=lr+p.flow*max(lr+0.916f,0.0f)+h; float rot=p.roll+p.twist*(lr+0.4f)+p.drag*exp(-1.5f*(lr+0.916f)); float aw=th+rot; if(p.nr>0){ float dh=(q-0.5f)*(p.h1-p.h); lw=L0+Jz.x*ax-Jz.y*ay+J.x*dh; aw=A0+Jz.x*ay+Jz.y*ax+J.y*dh; rot=A0-T0+atan2(J.y,J.x); re=max(re/jm,1e-6f); } float row=(p.top-lw)*idl; float col=aw*(p.TW/TAU); row+=fract(u*7.31f+v*3.17f)-0.5f; col+=fract(u*3.77f+v*9.13f)-0.5f;
      int R=clamp((int)floor(row),0,p.TH-1); int C=(int)floor(col); C=C%p.TW; if(C<0) C+=p.TW; float mu=0; int tde=0; int tan_=0; foreach_unique(b in (R>>14)){ const uniform ZTex *uniform q0=&p.T[(uniform int64)b*16384*p.TW]; int o=(R&16383)*p.TW+C; mu=q0[o].mu; tde=(int)q0[o].de; tan_=(int)q0[o].an; } // 6.8 GB of strip, 32-bit gathers: one base per block of rows
       if(mu<0){ if(p.inner>0){ float rr=exp(lw); float cs,sn; sincos(aw,&sn,&cs); acc=acc+obsidian(p,V2(p.cx+rr*cs,p.cy+rr*sn),rr/re*ih,rot)*p.inner; } continue; }
      float de=exp((float)tde*(28.0f/65535.0f)-24.0f); float an=(float)tan_*(TAU/65536.0f)-rot; float depx=de*re*0.5f*p.H; // distance to the set, in pixels
      float ed=pow(sat(depx*0.42f),0.42f); float hh=0.60f; float nx=cos(an),ny=sin(an); float k=rsqrt(1+hh*hh); float dl_=(nx*p.lx+ny*p.ly+hh*p.lz)*k; float hv=(nx*(p.lx-px*0.5f)+ny*(p.ly-py*0.5f)+hh*(p.lz+1.6f))*k*rsqrt(sqr(p.lx-px*0.5f)+sqr(p.ly-py*0.5f)+sqr(p.lz+1.6f)); float dif=max(dl_,0.0f); float sp=pow(max(hv,0.0f),36.0f);
      float m0=p.mu0; float ph=p.phi; vec3 mA=V3(1.10f,0.50f,0.10f); vec3 mB=V3(0.14f,0.42f,1.00f); if(p.loc>0){ float X=clamp((p.luth-lw)*p.lutd,0.0f,p.lutn-1.01f); int I=(int)X; float fx=X-I; float gx=1-fx; const uniform float *varying u=&p.lut[8*I]; m0=mix(m0,u[0]*gx+u[8]*fx,p.loc); ph=mix(ph,u[1]*gx+u[9]*fx,p.loc); mA=mix(mA,V3(u[2]*gx+u[10]*fx,u[3]*gx+u[11]*fx,u[4]*gx+u[12]*fx),p.loc); mB=mix(mB,V3(u[5]*gx+u[13]*fx,u[6]*gx+u[14]*fx,u[7]*gx+u[15]*fx),p.loc); }
      float dm=max(mu-m0,0.0f); float lg=log(dm+14.0f); vec3 enamel=pal(p,lg*p.cyc+ph); if(p.calm>0){ float cy=0.5f+0.5f*sin(TAU*(lg*p.cyc+ph)); enamel=mix(enamel,mix(V3(0.006f,0.018f,0.085f),V3(0.010f,0.075f,0.200f),cy),p.calm); } float wx=fract(lg*0.55f-p.t*0.5f); float wv=exp(-16.0f*wx)*smooth(0.0f,0.022f,wx);
      uniform float hs=1080.0f/p.H; float open=smooth(1.5f,26.0f,depx*hs); // wide water between the filaments
      float tn=0.5f+0.5f*sin(lg*4.6f+p.t*0.35f); vec3 metal=mix(mA,mB,smooth(0.45f,0.95f,tn)); float d3=dif*dif*dif*(1.5f-0.5f*dif);
      float ed2=ed*ed; vec3 cm=mix(V3(0.010f,0.008f,0.022f),metal,d3)*(0.05f+0.42f*ed+1.55f*ed2*ed)+mix(V3(1.0f,0.88f,0.66f),V3(0.8f,0.92f,1.1f),tn)*(sp*1.6f*ed*ed);
      float flat=smooth(40.0f,420.0f,depx*hs); vec3 ce=enamel*(0.22f+1.05f*mix(dif,0.52f,flat))+V3(0.9f,0.92f,1.0f)*(sp*0.30f*(1-flat)); { float lv=lw*p.rings; float w=abs(fract(lv)-0.5f)*2; float pu=exp(-5.0f*fract(p.t*2.0f-lv*0.11f)); ce=ce+V3(0.16f,0.50f,1.0f)*(p.ringg*flat*(exp(-sqr((1-w)*24.0f))*(0.05f+0.75f*pu)+(p.tree>0?0.0f:0.045f)*pu)); }
      vec3 c=mix(cm,ce,open); float wire=exp(-depx*hs*0.42f); c=c+mix(V3(1.0f,0.55f,0.16f),V3(0.45f,0.75f,1.2f),tn)*(p.glow*wire*wire*0.45f*ed2)+V3(0.25f,0.70f,1.0f)*(p.hot*wv*ed*(0.10f+0.6f*dif)*(1-p.tree*smooth(10.0f,90.0f,depx*hs))); // filigree over enamel; a wave of light runs down the potential on every beat
      if(p.tree>0){ float rr=exp(lw); float cs,sn; sincos(aw,&sn,&cs); c=raytree(p,V2(p.cx+rr*cs,p.cy+rr*sn),rr/re*ih,rot,c); }
      acc=acc+c; }
    acc=acc*(p.expo/ns); int i=y*p.W+x; out[i]+=acc.x; out[N+i]+=acc.y; out[2*N+i]+=acc.z; } }
// At full speed one pixel sweeps over hundreds of others and a few dozen samples leave a fine mesh. A short smear along the path
// (a spiral when the picture is twisted) is the same exposure with soft ends, and the mesh is gone. w: half length, in ln r.
export void zoom_smear(const uniform float s[],uniform int W,uniform int H,uniform int y,uniform float w,uniform float tw,uniform float d[]){
  uniform int N=W*H; uniform float cx=0.5f*W-0.5f,cy=0.5f*H-0.5f; uniform float dy=y-cy;
  foreach(x=0...W){ float dx=x-cx; float r=sqrt(dx*dx+dy*dy); int n=clamp((int)(r*w*2.0f),1,96); float sr=0; float sg=0; float sb=0; float sw=0;
    for(int k=0;k<n;k++){ float q=(k+0.5f)/n*2-1; float g=1-abs(q)*0.85f; float e=1+q*w; float a=tw*q*w; float X=clamp(cx+(dx-dy*a)*e,0.0f,W-1.001f); float Y=clamp(cy+(dy+dx*a)*e,0.0f,H-1.001f); int ix=(int)X,iy=(int)Y; float fx=X-ix,fy=Y-iy; int o=iy*W+ix; float w00=(1-fx)*(1-fy)*g,w10=fx*(1-fy)*g,w01=(1-fx)*fy*g,w11=fx*fy*g;
      #pragma ignore warning(perf)
      sr+=s[o]*w00+s[o+1]*w10+s[o+W]*w01+s[o+W+1]*w11;
      #pragma ignore warning(perf)
      sg+=s[N+o]*w00+s[N+o+1]*w10+s[N+o+W]*w01+s[N+o+W+1]*w11;
      #pragma ignore warning(perf)
      sb+=s[2*N+o]*w00+s[2*N+o+1]*w10+s[2*N+o+W]*w01+s[2*N+o+W+1]*w11; sw+=g; }
    sw=1/sw; int i=y*W+x; d[i]=sr*sw; d[N+i]=sg*sw; d[2*N+i]=sb*sw; } }
