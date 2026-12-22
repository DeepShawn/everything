// zoom.ispc -- plays the log-polar strip back as an endless dive; near the end the Riemann map of the Mandelbrot set
// (Douady-Hubbard: outside of M = outside of a disc) turns the last island into a perfect black circle.
#include "common.isph"
struct ZTex { float mu; unsigned int16 de; unsigned int16 an; };
struct ZoomP { const uniform ZTex *uniform T; int TW,TH; float top,dl; float h,h1; int W,H,frame,spp; float roll,twist,t,cyc,lx,ly,lz,expo; float gold[3],ink[3]; float sig; float phi; int nb; float b[256]; float drag; float glow; float pulse; float hot; float mu0; float vig; float ringw; float flow; float rings,ringg; };
static inline float enc_unused(float x){ return x; }
// w with c_sig(w)=q, where c_sig(w)=w-1/2+sig*sum b_m w^-m ; q is relative to -1/2
static inline vec2 cdiv(vec2 a,vec2 b){ float k=1/max(dot(b,b),1e-20f); return V2((a.x*b.x+a.y*b.y)*k,(a.y*b.x-a.x*b.y)*k); }
static inline void series(const uniform ZoomP &p,vec2 w,vec2 &S,vec2 &dS){ vec2 v=cdiv(V2(1,0),w); vec2 s=V2(0,0),d=V2(0,0); float r=length(w); uniform int n=p.nb; if(all(r>1.8f)) n=min(n,40); for(uniform int m=n;m>=1;m--){ d=V2(d.x*v.x-d.y*v.y+s.x,d.x*v.y+d.y*v.x+s.y); s=V2(s.x*v.x-s.y*v.y+p.b[m],s.x*v.y+s.y*v.x); } // s=sum b_m v^(m-1), d=ds/dv
  S=V2(s.x*v.x-s.y*v.y,s.x*v.y+s.y*v.x); vec2 e=V2(s.x+d.x*v.x-d.y*v.y,s.y+d.x*v.y+d.y*v.x); vec2 v2=V2(v.x*v.x-v.y*v.y,2*v.x*v.y); dS=V2(-(e.x*v2.x-e.y*v2.y),-(e.x*v2.y+e.y*v2.x)); }
static inline vec2 morph(const uniform ZoomP &p,vec2 q,bool &inside){ // screen point -> point of the original picture (both relative to -1/2, units of the island)
  vec2 w=q; float r=length(q); w=w*(max(r,1.06f)/max(r,1e-4f)); for(uniform int i=0;i<14;i++){ vec2 S,dS; series(p,w,S,dS); vec2 F=w+S*p.sig-q; vec2 J=V2(1+p.sig*dS.x,p.sig*dS.y); vec2 st=cdiv(F,J); float l=length(st); st=st*(min(l,0.25f)/max(l,1e-9f)); w=w-st; float a=length(w); if(a<0.985f) w=w*(0.985f/a); }
  vec2 S,dS; series(p,w,S,dS); vec2 F=w+S*p.sig-q; inside=length(w)<1.0f||dot(F,F)>4e-5f; return w+S; }
static inline vec3 pal(const uniform ZoomP &p,float x){ // ink -> lapis -> electric teal -> pearl -> amber -> garnet -> ink
  x=fract(x)*6; vec3 a=V3(0.004f,0.007f,0.024f),b=V3(0.008f,0.045f,0.190f),c=V3(0.015f,0.300f,0.420f),d=V3(0.80f,0.72f,0.56f),e=V3(0.98f,0.42f,0.06f),g=V3(0.20f,0.012f,0.030f); vec3 r=mix(a,b,smooth(0,1,x)); r=mix(r,c,smooth(1,2,x)); r=mix(r,d,smooth(2.1f,3,x)); r=mix(r,e,smooth(3,4,x)); r=mix(r,g,smooth(4,5,x)); r=mix(r,a,smooth(5,6,x)); return r; }
export void zoom_tile(const uniform ZoomP &p,uniform int x0,uniform int y0,uniform int x1,uniform int y1,uniform float out[]){
  uniform int N=p.W*p.H; uniform float ih=2.0f/p.H; uniform float idl=1/p.dl; uniform bool mor=p.sig<1;
  foreach_tiled(y=y0...y1,x=x0...x1){ vec3 acc=V3(0); float px=(x+0.5f-0.5f*p.W)*ih,py=(0.5f*p.H-(y+0.5f))*ih; float r0=sqrt(px*px+py*py); float mag=p.TW/(TAU*max(r0,0.002f)*0.5f*p.H); // texels per pixel
    int ns=(int)clamp(p.spp*(1+mag*0.5f),(float)p.spp,(float)p.spp*6); vec2 M0=V2(px,py); vec2 Jx=V2(1,0),Jy=V2(0,1); bool ins=false; 
    if(mor){ uniform float e=0.004f; bool i2,i3; uniform float k=p.ringw; M0=morph(p,V2(px,py)*k,ins)*(1/k); vec2 A=morph(p,V2(px+e,py)*k,i2)*(1/k),B=morph(p,V2(px,py+e)*k,i3)*(1/k); Jx=(A-M0)*(1/e); Jy=(B-M0)*(1/e); }
    if(!ins) for(int s=0;s<ns;s++){ float u=fract(ign(x,y,p.frame)+0.754877666f*s),v=fract(ign(x+17.0f,y+59.0f,p.frame)+0.569840296f*s),q=(s+fract(ign(x+41.0f,y+13.0f,p.frame)+0.618034f*s))/ns; float ax=(u-0.5f)*ih,ay=(v-0.5f)*ih; vec2 P=M0+Jx*ax+Jy*ay; float r2=max(dot(P,P),1e-9f); float lr=0.5f*log(r2); float th=atan2(P.y,P.x);
      float h=mix(p.h,p.h1,q); float row=(p.top-(lr+p.flow*max(lr+0.916f,0.0f)+h))*idl; float rot=p.roll+p.twist*(lr+0.4f)+p.drag*exp(-1.5f*(lr+0.916f)); float col=(th+rot)*(p.TW/TAU); row+=fract(u*7.31f+v*3.17f)-0.5f; col+=fract(u*3.77f+v*9.13f)-0.5f;
      int R=clamp((int)floor(row),0,p.TH-1); int C=(int)floor(col); C=C%p.TW; if(C<0) C+=p.TW; const uniform ZTex *varying t=&p.T[(int64)R*p.TW+C]; float mu=t->mu; if(mu<0) continue;
      float de=exp((float)(int)t->de*(28.0f/65535.0f)-24.0f); float an=(float)(int)t->an*(TAU/65536.0f)-rot; float depx=de*sqrt(r2)*0.5f*p.H; // distance to the set, in pixels
      float ed=pow(sat(depx*0.42f),0.42f); float hh=0.60f; float nx=cos(an),ny=sin(an); float k=rsqrt(1+hh*hh); float dl_=(nx*p.lx+ny*p.ly+hh*p.lz)*k; float hv=(nx*(p.lx-px*0.5f)+ny*(p.ly-py*0.5f)+hh*(p.lz+1.6f))*k*rsqrt(sqr(p.lx-px*0.5f)+sqr(p.ly-py*0.5f)+sqr(p.lz+1.6f)); float dif=max(dl_,0.0f); float sp=pow(max(hv,0.0f),36.0f);
      float dm=max(mu-p.mu0,0.0f); float lg=log(dm+14.0f); vec3 enamel=pal(p,lg*p.cyc+p.phi); float wx=fract(lg*0.55f-p.t*0.5f); float wv=exp(-16.0f*wx)*smooth(0.0f,0.022f,wx);
      uniform float hs=1080.0f/p.H; float open=smooth(1.5f,26.0f,depx*hs); // wide water between the filaments
      float tn=0.5f+0.5f*sin(lg*4.6f+p.t*0.35f); vec3 metal=mix(V3(1.10f,0.50f,0.10f),V3(0.14f,0.42f,1.00f),smooth(0.45f,0.95f,tn)); float d3=dif*dif*dif*(1.5f-0.5f*dif);
      float ed2=ed*ed; vec3 cm=mix(V3(0.010f,0.008f,0.022f),metal,d3)*(0.05f+0.42f*ed+1.55f*ed2*ed)+mix(V3(1.0f,0.88f,0.66f),V3(0.8f,0.92f,1.1f),tn)*(sp*1.6f*ed*ed);
      float flat=smooth(40.0f,420.0f,depx*hs); vec3 ce=enamel*(0.22f+1.05f*mix(dif,0.52f,flat))+V3(0.9f,0.92f,1.0f)*(sp*0.30f*(1-flat)); { float lv=(lr+h)*p.rings; float w=abs(fract(lv)-0.5f)*2; float pu=exp(-5.0f*fract(p.t*2.0f-lv*0.11f)); ce=ce+V3(0.16f,0.50f,1.0f)*(p.ringg*flat*(exp(-sqr((1-w)*24.0f))*(0.05f+0.75f*pu)+0.045f*pu)); }
      vec3 c=mix(cm,ce,open); float wire=exp(-depx*hs*0.42f); c=c+mix(V3(1.0f,0.55f,0.16f),V3(0.45f,0.75f,1.2f),tn)*(p.glow*wire*wire*0.45f*ed2)+V3(0.25f,0.70f,1.0f)*(p.hot*wv*ed*(0.10f+0.6f*dif)); // filigree over enamel; a wave of light runs down the potential on every beat
      acc=acc+c; }
    acc=acc*(p.expo/ns); int i=y*p.W+x; out[i]+=acc.x; out[N+i]+=acc.y; out[2*N+i]+=acc.z; } }
