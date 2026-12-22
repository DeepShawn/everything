// post.ispc -- the "lens and film stock": bloom pyramid, anamorphic streaks, CA, AgX tone curve, grain.
#include "common.isph"

struct Grade {
  float exposure, bloom, streak, ca, vignette, contrast, sat, grain;
  float gain[3]; float lift; float fade; float flash; float bars; float barsSoft;
  int frame; float dist; float pad[2];
};

// merge per-thread RGBX splat buffers (AoS) into planar RGB
export void merge_splats(uniform float * uniform bufs[],uniform int nb,uniform float out[],uniform int N,uniform int i0,uniform int i1,uniform float k){
  for(uniform int i=i0;i<i1;i+=programCount){
    float r=0,g=0,b=0;
    for(uniform int t=0;t<nb;t++){ float x,y,z,w; aos_to_soa4(&bufs[t][i*4],&x,&y,&z,&w); r+=x; g+=y; b+=z; }
    out[i+programIndex]+=r*k; out[N+i+programIndex]+=g*k; out[2*N+i+programIndex]+=b*k;
  }
}

// [1 3 3 1] separable downsample by 2, one row
export void down2_row(const uniform float s[],uniform int sw,uniform int sh,uniform float d[],uniform int dw,uniform int y){
  uniform int ys[4]; uniform float w[4]={0.125f,0.375f,0.375f,0.125f};
  for(uniform int j=0;j<4;j++) ys[j]=clamp(2*y-1+j,0,sh-1)*sw;
  foreach(x=0...dw){ float a=0; int x0=max(2*x-1,0),x1=min(2*x,sw-1),x2=min(2*x+1,sw-1),x3=min(2*x+2,sw-1);
    for(uniform int j=0;j<4;j++) a+=w[j]*(0.125f*(s[ys[j]+x0]+s[ys[j]+x3])+0.375f*(s[ys[j]+x1]+s[ys[j]+x2]));
    d[y*dw+x]=a; }
}
// tent upsample of small level + this level's own weight
export void up2_row(const uniform float s[],uniform int sw,uniform int sh,uniform float d[],uniform int dw,uniform int dh,uniform int y,uniform float kd,uniform float ks){
  uniform float fy=(y+0.5f)*0.5f-0.5f; uniform int y0=(uniform int)floor(fy); uniform float ty=fy-y0;
  uniform int a=clamp(y0,0,sh-1)*sw,b=clamp(y0+1,0,sh-1)*sw;
  foreach(x=0...dw){ float fx=(x+0.5f)*0.5f-0.5f; int x0=(int)floor(fx); float tx=fx-x0; int xa=clamp(x0,0,sw-1),xb=clamp(x0+1,0,sw-1);
    float v=mix(mix(s[a+xa],s[a+xb],tx),mix(s[b+xa],s[b+xb],tx),ty);
    d[y*dw+x]=kd*d[y*dw+x]+ks*v; }
}
// horizontal double-sided exponential blur (anamorphic streak). 16+ rows at once would be nicer; scalar is fine at 1/4 res
export void streak_row(uniform float d[],uniform int w,uniform float decay,uniform float thr,uniform float k,uniform float cap){ // cap: a blinding disc must not turn into a solid bar
  uniform float a=0; 
  for(uniform int x=0;x<w;x++) d[x]=min(max(d[x]-thr,0.0f),cap);
  uniform float * uniform tmp=uniform new uniform float[w];
  for(uniform int x=0;x<w;x++){ a=a*decay+d[x]; tmp[x]=a; }
  a=0; for(uniform int x=w-1;x>=0;x--){ a=a*decay+d[x]; tmp[x]+=a-d[x]; }
  foreach(x=0...w) d[x]=tmp[x]*(1-decay)*k;
  delete[] tmp;
}

static inline float bilin(const uniform float s[],uniform int W,uniform int H,float x,float y){
  x=clamp(x-0.5f,0.0f,W-1.001f); y=clamp(y-0.5f,0.0f,H-1.001f); int ix=(int)x,iy=(int)y; float fx=x-ix,fy=y-iy; int o=iy*W+ix;
  #pragma ignore warning(perf)
  return mix(mix(s[o],s[o+1],fx),mix(s[o+W],s[o+W+1],fx),fy); }

static inline float agxc(float x){ float x2=x*x; float x4=x2*x2; return 15.5f*x4*x2-40.14f*x4*x+31.96f*x4-6.868f*x2*x+0.4298f*x2+0.1191f*x-0.00232f; }
static inline vec3 agx(vec3 c,uniform float power,uniform float satv){
  vec3 v=V3(0.842479062f*c.x+0.0784336f*c.y+0.0792237451f*c.z, 0.0423282422f*c.x+0.878468636f*c.y+0.0791661275f*c.z, 0.0423756549f*c.x+0.0784336f*c.y+0.879142974f*c.z);
  #define LG(a) (clamp((log(max(a,1e-10f))*1.442695041f+12.47393f)*(1.0f/16.5f),0.0f,1.0f))
  v=V3(agxc(LG(v.x)),agxc(LG(v.y)),agxc(LG(v.z)));
  // look
  v=V3(pow(max(v.x,0.0f),power),pow(max(v.y,0.0f),power),pow(max(v.z,0.0f),power));
  float l=lum(v); v=V3(l)+(v-V3(l))*satv;
  // outset
  vec3 o=V3(1.19687900512017f*v.x-0.0980208811401368f*v.y-0.0990297440797205f*v.z,
            -0.0528968517574562f*v.x+1.15190312990417f*v.y-0.0989611768448433f*v.z,
            -0.0529716355144438f*v.x-0.0980434501171241f*v.y+1.15107367264116f*v.z);
  return V3(sat(o.x),sat(o.y),sat(o.z)); }  // already display-encoded (~gamma 2.2)

// final grade for one row -> planar float display RGB in [0,1]
export void grade_row(const uniform float hdr[],const uniform float bl[],const uniform float st[],uniform int sw,uniform int sh,
                      uniform int W,uniform int H,uniform int y,const uniform Grade &g,uniform float ro[],uniform float go[],uniform float bo[]){
  uniform int N=W*H; uniform float cy=(y+0.5f)-0.5f*H; uniform float inv=2.0f/H; uniform float asp=(uniform float)W/H;
  uniform float barh=g.bars*H; // height in px of each letterbox bar
  uniform float bm=min(sat((y+0.5f-barh)*g.barsSoft+0.5f),sat((H-barh-(y+0.5f))*g.barsSoft+0.5f));
  if(g.bars<=0) bm=1;
  foreach(x=0...W){
    float cx=(x+0.5f)-0.5f*W; float r2=(cx*cx+cy*cy)*inv*inv/(1+asp*asp); // 0..1 at corners
    int i=y*W+x; vec3 c;
    if(g.ca>0||g.dist!=0){ float k=g.ca*r2; float d=1+g.dist*r2; float px=0.5f*W+cx*d,py=0.5f*H+cy*d;
      c.x=bilin(&hdr[0],W,H,0.5f*W+cx*(d-k),0.5f*H+cy*(d-k)); c.y=bilin(&hdr[N],W,H,px,py); c.z=bilin(&hdr[2*N],W,H,0.5f*W+cx*(d+k),0.5f*H+cy*(d+k)); }
    else c=V3(hdr[i],hdr[N+i],hdr[2*N+i]);
    vec3 b=V3(bl[i],bl[N+i],bl[2*N+i]);
    c=c*(1-g.bloom)+b*g.bloom;
    if(g.streak>0){ float sx=(x+0.5f)*sw/W,sy=(y+0.5f)*sh/H; uniform int M=sw*sh; c=c+V3(bilin(&st[0],sw,sh,sx,sy),bilin(&st[M],sw,sh,sx,sy),bilin(&st[2*M],sw,sh,sx,sy))*g.streak; }
    float vig=1.0f/sqr(1+g.vignette*r2); c=c*(g.exposure*vig);
    c=V3(c.x*g.gain[0],c.y*g.gain[1],c.z*g.gain[2])+V3(g.flash);
    vec3 o=agx(c,g.contrast,g.sat);
    // grain: luminance-dependent, triangular pdf, plus 1-LSB dither
    uint h=hashu((uint)(x+y*W)*0x9E3779B1U+(uint)g.frame*0x7F4A7C15U); uint h2=hashu(h+0x1234567U); 
    float n=(u01(h)+u01(h2)-1.0f); float l=lum(o); float ga=g.grain*(0.25f+3.0f*l*(1-l));
    float nr=(u01(hashu(h2+1))+u01(hashu(h2+2))-1.0f)*0.0039f;
    o=o+V3(n*ga+nr); 
    o=o*(g.fade*bm)+V3(g.lift);
    ro[x]=sat(o.x); go[x]=sat(o.y); bo[x]=sat(o.z);
  }
}
export void rgb8_row(const uniform float r[],const uniform float g[],const uniform float b[],uniform int W,uniform uint8 out[]){
  foreach(x=0...W){ out[x*3]=(uint8)(int)(r[x]*255+0.5f); out[x*3+1]=(uint8)(int)(g[x]*255+0.5f); out[x*3+2]=(uint8)(int)(b[x]*255+0.5f); } }
// BT.709 limited range, 10 bit
export void luma10_row(const uniform float r[],const uniform float g[],const uniform float b[],uniform int W,uniform uint16 out[]){
  foreach(x=0...W){ float Y=0.2126f*r[x]+0.7152f*g[x]+0.0722f*b[x]; out[x]=(uint16)(int)(clamp(64+876*Y,0.0f,1023.0f)+0.5f); } }
export void chroma10_row(const uniform float r[],const uniform float g[],const uniform float b[],uniform int W,uniform uint16 uo[],uniform uint16 vo[]){ // r,g,b hold 2 rows
  foreach(x=0...W/2){ float R=0,G=0,B=0; for(uniform int j=0;j<2;j++){ uniform int o=j*W; int a=2*x; int am=max(a-1,0),ap=a+1; // left-sited chroma: [1 2 1]
      R+=0.125f*(r[o+am]+2*r[o+a]+r[o+ap]); G+=0.125f*(g[o+am]+2*g[o+a]+g[o+ap]); B+=0.125f*(b[o+am]+2*b[o+a]+b[o+ap]); }
    float Y=0.2126f*R+0.7152f*G+0.0722f*B; float U=(B-Y)/1.8556f,V=(R-Y)/1.5748f;
    uo[x]=(uint16)(int)(clamp(512+896*U,0.0f,1023.0f)+0.5f); vo[x]=(uint16)(int)(clamp(512+896*V,0.0f,1023.0f)+0.5f); } }
// gather blur along per-pixel motion vectors (planar rgb in s, vectors in mv)
export void vblur_row(const uniform float s[],const uniform float mv[],uniform int W,uniform int H,uniform int y,uniform int frame,uniform int taps,uniform float maxlen,uniform float o[]){
  uniform int N=W*H; foreach(x=0...W){ int i=y*W+x; float vx=mv[i],vy=mv[N+i]; float l=sqrt(vx*vx+vy*vy); if(l<0.7f){ o[i]=s[i];o[N+i]=s[N+i];o[2*N+i]=s[2*N+i]; continue; }
    float k=min(1.0f,maxlen/l); vx*=k; vy*=k; l*=k; float j=ign(x,y,frame); vec3 c=V3(0); float w=0; int n=clamp((int)(l*0.8f)+2,3,taps); 
    for(int q=0;q<n;q++){ float a=(q+j)/n-0.5f; float px=clamp(x+vx*a,0.0f,W-1.001f),py=clamp(y+vy*a,0.0f,H-1.001f); int ix=(int)px,iy=(int)py; float fx=px-ix,fy=py-iy; int b=iy*W+ix; float w0=(1-fx)*(1-fy),w1=fx*(1-fy),w2=(1-fx)*fy,w3=fx*fy;
      #pragma ignore warning(perf)
      c.x+=s[b]*w0+s[b+1]*w1+s[b+W]*w2+s[b+W+1]*w3;
      #pragma ignore warning(perf)
      c.y+=s[N+b]*w0+s[N+b+1]*w1+s[N+b+W]*w2+s[N+b+W+1]*w3;
      #pragma ignore warning(perf)
      c.z+=s[2*N+b]*w0+s[2*N+b+1]*w1+s[2*N+b+W]*w2+s[2*N+b+W+1]*w3; w+=1; }
    c=c*(1/w); o[i]=c.x;o[N+i]=c.y;o[2*N+i]=c.z; } }
