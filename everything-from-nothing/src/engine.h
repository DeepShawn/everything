// engine.h -- frame buffers, splat runner, lens/post chain, text, easing. Everything runs on plain CPU cores.
#pragma once
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <cmath>
#include <vector>
#include <string>
#include <map>
#include <functional>
#include <algorithm>
#include <chrono>
#include <atomic>
#include <omp.h>
#include <immintrin.h>
#include "post_ispc.h"
#include "particles_ispc.h"
using std::vector; using std::string; using std::min; using std::max;
typedef double D; extern int g_frame; extern D g_streakCap;
static const D TAU_=6.283185307179586476925;
struct V { D x,y,z; V(D a=0,D b=0,D c=0):x(a),y(b),z(c){} V operator+(V o)const{return V(x+o.x,y+o.y,z+o.z);} V operator-(V o)const{return V(x-o.x,y-o.y,z-o.z);} V operator*(D k)const{return V(x*k,y*k,z*k);} };
static inline D dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static inline V cross(V a,V b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);} static inline D len(V a){return sqrt(dot(a,a));} static inline V norm(V a){D l=len(a);return a*(1/(l>1e-300?l:1));}
// easing ---------------------------------------------------------------
static inline D cl(D x,D a=0,D b=1){return x<a?a:x>b?b:x;} static inline D mix(D a,D b,D t){return a+(b-a)*t;} static inline V mix(V a,V b,D t){return a+(b-a)*t;}
static inline D lin(D a,D b,D x){return cl((x-a)/(b-a));} static inline D ss(D a,D b,D x){D t=lin(a,b,x);return t*t*(3-2*t);} static inline D sss(D a,D b,D x){D t=lin(a,b,x);return t*t*t*(t*(t*6-15)+10);}
static inline D eo(D a,D b,D x,D p=3){return 1-pow(1-lin(a,b,x),p);} static inline D ei(D a,D b,D x,D p=3){return pow(lin(a,b,x),p);} static inline D eio(D a,D b,D x,D p=3){D t=lin(a,b,x);return t<.5?0.5*pow(2*t,p):1-0.5*pow(2-2*t,p);}
static inline D pulse(D t,D t0,D atk,D dec){return t<t0?0:(t-t0<atk?(t-t0)/atk:exp(-(t-t0-atk)/dec));}
struct Key{D t;D v;}; // Catmull-Rom (non-uniform, monotone-ish) keyframes
static inline D kf(D t,std::initializer_list<Key> L){ vector<Key> k(L); int n=k.size(); if(t<=k[0].t)return k[0].v; if(t>=k[n-1].t)return k[n-1].v; int i=0; while(i<n-2&&t>k[i+1].t)i++;
  auto sl=[&](int j){ if(j<=0||j>=n-1)return 0.0; D a=(k[j].v-k[j-1].v)/(k[j].t-k[j-1].t),b=(k[j+1].v-k[j].v)/(k[j+1].t-k[j].t); if(a*b<=0)return 0.0; return 2*a*b/(a+b); };
  D h=k[i+1].t-k[i].t,u=(t-k[i].t)/h,m0=sl(i)*h,m1=sl(i+1)*h; D u2=u*u,u3=u2*u; return (2*u3-3*u2+1)*k[i].v+(u3-2*u2+u)*m0+(-2*u3+3*u2)*k[i+1].v+(u3-u2)*m1; }
static inline D sat(D x){return cl(x);}
static inline D hsh(uint32_t x){ x^=x>>16;x*=0x7feb352dU;x^=x>>15;x*=0x846ca68bU;x^=x>>16; return x/4294967296.0; }
// frame ----------------------------------------------------------------
struct Frame { int W,H; vector<float> c,mv,tmp; bool mb=false; Frame(int w,int h):W(w),H(h),c(3*w*h),mv(2*w*h){} void clear(float v=0){ std::fill(c.begin(),c.end(),v);} float*p(int k){return c.data()+k*W*H;} };
template<class F> static void par(int n,F f){
  #pragma omp parallel for schedule(dynamic,1)
  for(int i=0;i<n;i++) f(i); }
template<class F> static void tiles(int W,int H,int tw,int th,F f){ int nx=(W+tw-1)/tw,ny=(H+th-1)/th;
  #pragma omp parallel for schedule(dynamic,1)
  for(int i=0;i<nx*ny;i++){ int x=(i%nx)*tw,y=(i/nx)*th; f(x,y,min(x+tw,W),min(y+th,H)); } }
// camera ---------------------------------------------------------------
static inline ispc::Cam look(V pos,V tgt,D fovy,D roll=0,D focus=0,D apert=0,V up=V(0,1,0)){ ispc::Cam c; V f=norm(tgt-pos); V r=norm(cross(f,up)); V u=cross(r,f); D cr=cos(roll),sr=sin(roll); V r2=r*cr+u*sr,u2=u*cr-r*sr;
  c.pos[0]=pos.x;c.pos[1]=pos.y;c.pos[2]=pos.z; c.r[0]=r2.x;c.r[1]=r2.y;c.r[2]=r2.z; c.u[0]=u2.x;c.u[1]=u2.y;c.u[2]=u2.z; c.f[0]=f.x;c.f[1]=f.y;c.f[2]=f.z; c.focal=1/tan(fovy*TAU_/720); c.focus=focus>0?focus:len(tgt-pos); c.aperture=apert; c.pad=0; return c; }
// splatting ------------------------------------------------------------
struct Splatter { int W=0,H=0,nt=0; vector<float*> b; vector<ispc::Splats*> s;
  void begin(int w,int h){ if(w!=W||h!=H){ for(auto p:b)free(p); b.clear(); W=w;H=h;nt=omp_get_max_threads(); for(int i=0;i<nt;i++){ b.push_back((float*)aligned_alloc(64,((size_t)W*H*16+4095)/4096*4096)); s.push_back((ispc::Splats*)aligned_alloc(64,(sizeof(ispc::Splats)+63)/64*64)); } }
    #pragma omp parallel for schedule(static,1)
    for(int i=0;i<nt;i++) memset(b[i],0,(size_t)W*H*16); }
  static inline void flush(ispc::Splats&o,float*buf){ int n=o.n; for(int k=0;k<n;k++){ float*q=buf+4*(size_t)o.idx[k]; __m128 v=_mm_setr_ps(o.r[k],o.g[k],o.b[k],1.0f); _mm_store_ps(q,_mm_add_ps(_mm_load_ps(q),v)); } o.n=0; }
  // kernel(i0,n,out)
  template<class K> void run(uint64_t N,K kern,int batch=4096){ uint64_t nb=(N+batch-1)/batch;
    #pragma omp parallel
    { int id=omp_get_thread_num(); ispc::Splats&o=*s[id]; float*buf=b[id]; o.n=0;
      #pragma omp for schedule(dynamic,64)
      for(int64_t j=0;j<(int64_t)nb;j++){ uint64_t a=j*(uint64_t)batch; int n=(int)min<uint64_t>(batch,N-a); kern((uint32_t)a,n,o); if(o.n>4096-0) flush(o,buf); else flush(o,buf); } } }
  // where particles are few, average over the smallest neighbourhood that holds `need` of them (pull-push over a pyramid)
  void end_smooth(Frame&f,float need){ struct L{int w,h;vector<float>d;}; static vector<L> lv; const int NL=5; if(lv.empty()||lv[0].w!=W||lv[0].h!=H){ lv.assign(NL,L()); int a=W,b_=H; for(int l=0;l<NL;l++){ lv[l].w=a;lv[l].h=b_;lv[l].d.assign((size_t)4*a*b_,0); a=(a+1)/2;b_=(b_+1)/2; } }
    par(H,[&](int y){ float*o=&lv[0].d[(size_t)4*y*W]; memset(o,0,16*(size_t)W); for(int t=0;t<nt;t++){ const float*s_=b[t]+(size_t)4*y*W; for(int i=0;i<4*W;i++) o[i]+=s_[i]; } });
    for(int l=1;l<NL;l++){ const L&s_=lv[l-1]; L&d=lv[l]; par(d.h,[&](int y){ static const float w[4]={0.125f,0.375f,0.375f,0.125f}; for(int x=0;x<d.w;x++){ __m128 a=_mm_setzero_ps(); for(int j=0;j<4;j++){ int yy=min(max(2*y-1+j,0),s_.h-1); for(int i=0;i<4;i++){ int xx=min(max(2*x-1+i,0),s_.w-1); a=_mm_add_ps(a,_mm_mul_ps(_mm_loadu_ps(&s_.d[4*((size_t)yy*s_.w+xx)]),_mm_set1_ps(w[i]*w[j]))); } } _mm_storeu_ps(&d.d[4*((size_t)y*d.w+x)],a); } }); }
    { L&d=lv[NL-1]; const float cnt=(float)(2<<(2*(NL-1)))/need; for(size_t i=0;i<(size_t)d.w*d.h;i++){ float n=min(d.d[4*i+3]*cnt,1.0f),a=n*n*(3-2*n); for(int k=0;k<3;k++) d.d[4*i+k]*=a; } } /* a handful of strays in a thousand pixels is no stream: let them go */
    for(int l=NL-2;l>=0;l--){ const L&s_=lv[l+1]; L&d=lv[l]; const float cnt=(float)(1<<(2*l))*(l?2.0f:1.0f)/need; par(d.h,[&](int y){ int y0=(y+4)/2-2,y1=y0+((y&1)?1:-1); y0=min(max(y0,0),s_.h-1);y1=min(max(y1,0),s_.h-1); for(int x=0;x<d.w;x++){ int x0=x/2,x1=x0+((x&1)?1:-1); x0=min(x0,s_.w-1);x1=min(max(x1,0),s_.w-1); auto at=[&](int X,int Y){ return _mm_loadu_ps(&s_.d[4*((size_t)Y*s_.w+X)]); };
          __m128 u=_mm_add_ps(_mm_add_ps(_mm_mul_ps(at(x0,y0),_mm_set1_ps(0.5625f)),_mm_mul_ps(at(x1,y0),_mm_set1_ps(0.1875f))),_mm_add_ps(_mm_mul_ps(at(x0,y1),_mm_set1_ps(0.1875f)),_mm_mul_ps(at(x1,y1),_mm_set1_ps(0.0625f)))); float*o=&d.d[4*((size_t)y*d.w+x)]; __m128 e=_mm_loadu_ps(o); float n=min(o[3]*cnt,1.0f),a=n*n*(3-2*n); float keep=o[3]; _mm_storeu_ps(o,_mm_add_ps(_mm_mul_ps(e,_mm_set1_ps(a)),_mm_mul_ps(u,_mm_set1_ps(1-a)))); o[3]=keep; } }); }
    size_t N=(size_t)W*H; par(H,[&](int y){ const float*s_=&lv[0].d[(size_t)4*y*W]; for(int x=0;x<W;x++){ size_t i=(size_t)y*W+x; f.c[i]+=s_[4*x];f.c[N+i]+=s_[4*x+1];f.c[2*N+i]+=s_[4*x+2]; } }); }
  void end(Frame&f,float k){ int N=W*H; int ch=64*1024; par((N+ch-1)/ch,[&](int i){ ispc::merge_splats(b.data(),nt,f.c.data(),N,i*ch,min(N,(i+1)*ch),k); }); } };
// post -----------------------------------------------------------------
struct Post { int W=0,H=0; struct L{int w,h;vector<float>d;}; vector<L> lv; vector<float> bl,st; int sw=0,sh=0; vector<float> R,G,B;
  void init(int w,int h){ if(w==W&&h==H)return; W=w;H=h; lv.clear(); int a=w,b=h; for(int i=0;i<8;i++){ a=(a+1)/2;b=(b+1)/2; lv.push_back({a,b,vector<float>(3*a*b)}); if(a<8||b<8)break; } bl.resize(3*w*h); sw=lv[1].w;sh=lv[1].h; st.resize(3*sw*sh); R.resize(w*h);G=R;B=R; }
  void run(Frame&f,const ispc::Grade&g,D streakThr=1.5,D streakLen=0.965,D bloomSpread=1.0){ mend(f); init(f.W,f.H); int nl=lv.size();
    for(int i=0;i<nl;i++){ const float*s=i?lv[i-1].d.data():f.c.data(); int sw_=i?lv[i-1].w:W,sh_=i?lv[i-1].h:H; auto&d=lv[i]; par(3*d.h,[&](int j){ int k=j/d.h,y=j%d.h; ispc::down2_row(s+(size_t)k*sw_*sh_,sw_,sh_,d.d.data()+(size_t)k*d.w*d.h,d.w,y); }); }
    if(g.streak>0){ st=lv[1].d; D dec=pow(streakLen,480.0/sw); par(3*sh,[&](int j){ int k=j/sh,y=j%sh; float kk[3]={0.55f,0.8f,1.35f}; ispc::streak_row(st.data()+(size_t)k*sw*sh+(size_t)y*sw,sw,(float)(dec+(1-dec)*(k==2?0.35:0.0)),(float)streakThr,kk[k],(float)g_streakCap); }); }
    // accumulate from coarse to fine; wider kernels get weight^level
    vector<D> w(nl); D sum=0; for(int i=0;i<nl;i++){ w[i]=pow(0.72*bloomSpread,i); sum+=w[i]; }
    for(int i=nl-2;i>=0;i--){ auto&s=lv[i+1];auto&d=lv[i]; float ks=1,kd=w[i]; if(i==nl-2){ for(auto&x:s.d)x*=w[nl-1]; } par(3*d.h,[&](int j){ int k=j/d.h,y=j%d.h; ispc::up2_row(s.d.data()+(size_t)k*s.w*s.h,s.w,s.h,d.d.data()+(size_t)k*d.w*d.h,d.w,d.h,y,kd,ks); }); }
    float inv=1/sum; par(3*H,[&](int j){ int k=j/H,y=j%H; ispc::up2_row(lv[0].d.data()+(size_t)k*lv[0].w*lv[0].h,lv[0].w,lv[0].h,bl.data()+(size_t)k*W*H,W,H,y,0,inv); });
    par(H,[&](int y){ ispc::grade_row(f.c.data(),bl.data(),st.data(),sw,sh,W,H,y,g,&R[y*W],&G[y*W],&B[y*W]); }); }
  // one NaN would become a black hole a thousand pixels wide once the bloom has seen it. Integer tests, because fast-math believes NaN does not exist.
  static void mend(Frame&f){ const size_t N=(size_t)f.W*f.H; const int W=f.W,H=f.H; std::atomic<int> bad{0}; auto nf=[](const float*q){ uint32_t u; memcpy(&u,q,4); return (u&0x7F800000u)==0x7F800000u; };
    par(H,[&](int y){ uint32_t any=0; for(int k=0;k<3;k++){ const uint32_t*q=(const uint32_t*)(f.c.data()+k*N+(size_t)y*W); for(int x=0;x<W;x++) any|=(q[x]&0x7F800000u)==0x7F800000u; } for(int k=0;k<2;k++) if(f.mv.size()>=2*N){ float*q=f.mv.data()+k*N+(size_t)y*W; for(int x=0;x<W;x++) if(nf(q+x)) q[x]=0; } if(!any) return;
      for(int x=0;x<W;x++){ size_t i=(size_t)y*W+x; if(!nf(&f.c[i])&&!nf(&f.c[N+i])&&!nf(&f.c[2*N+i])) continue; bad++; for(int k=0;k<3;k++){ float s=0; int n=0; for(int e=1;e<4&&!n;e++) for(int d=0;d<4;d++){ int X=x+(d==0?e:d==1?-e:0),Y=y+(d==2?e:d==3?-e:0); if(X<0||Y<0||X>=W||Y>=H) continue; float v; memcpy(&v,&f.c[k*N+(size_t)Y*W+X],4); if(!nf(&v)){ s+=v; n++; } } f.c[k*N+i]=n?s/n:0; } } });
    if(bad) fprintf(stderr,"mended %d px\n",(int)bad); }
  static void blur(Frame&f,int taps=28,D maxlen=0.22){ mend(f); f.tmp.resize(f.c.size()); par(f.H,[&](int y){ ispc::vblur_row(f.c.data(),f.mv.data(),f.W,f.H,y,g_frame,taps,(float)(maxlen*f.H),f.tmp.data()); }); f.c.swap(f.tmp); f.mb=false; }
  void rgb8(vector<uint8_t>&o){ o.resize(3*W*H); par(H,[&](int y){ ispc::rgb8_row(&R[y*W],&G[y*W],&B[y*W],W,&o[3*y*W]); }); }
  void yuv10(vector<uint16_t>&o){ o.resize(W*H*3/2); par(H,[&](int y){ ispc::luma10_row(&R[y*W],&G[y*W],&B[y*W],W,&o[y*W]); }); par(H/2,[&](int y){ ispc::chroma10_row(&R[2*y*W],&G[2*y*W],&B[2*y*W],W,&o[W*H+y*(W/2)],&o[W*H+W*H/4+y*(W/2)]); }); } };
// text -----------------------------------------------------------------
struct Glyph{int x,y,w,h;const uint8_t*d;}; struct Str{int w,h;vector<Glyph>g;};
struct Text { vector<uint8_t> raw; std::map<string,Str> m; std::map<string,std::map<int,std::pair<Glyph,int>>> atlas;
  void load(const char*fn){ FILE*f=fopen(fn,"rb"); if(!f){fprintf(stderr,"no text %s\n",fn);return;} fseek(f,0,SEEK_END); raw.resize(ftell(f)); rewind(f); if(fread(raw.data(),1,raw.size(),f)!=raw.size())exit(1); fclose(f);
    const uint8_t*p=raw.data(); auto rd=[&]{int v;memcpy(&v,p,4);p+=4;return v;}; int n=rd(); for(int i=0;i<n;i++){ int l=rd(); string k((const char*)p,l);p+=l; Str s; s.w=rd();s.h=rd(); int g=rd(); for(int j=0;j<g;j++){Glyph q;q.x=rd();q.y=rd();q.w=rd();q.h=rd();q.d=p;p+=q.w*q.h;s.g.push_back(q);} m[k]=s; }
    int na=rd(); for(int i=0;i<na;i++){ int l=rd(); string k((const char*)p,l);p+=l; int c=rd(); for(int j=0;j<c;j++){ int cp=rd(),adv=rd(); Glyph q;q.x=rd();q.y=rd();q.w=rd();q.h=rd();q.d=p;p+=q.w*q.h; atlas[k][cp]={q,adv}; } } }
  struct Cmd{Glyph g;D x,y,sc;float c[3];D a;}; vector<Cmd> q;
  void blit(Frame&f,const Glyph&g,D x,D y,D sc,const float col[3],D a){ if(a>0&&g.w>0) q.push_back({g,x,y,sc,{col[0],col[1],col[2]},a}); }
  void flush(int W,int H,float*pl[3]){ for(auto&c:q) blit_(W,H,pl,c.g,c.x,c.y,c.sc,c.c,c.a); q.clear(); }
  static void blit_(int W,int H,float*pl[3],const Glyph&g,D gx,D gy,D sc,const float col[3],D a){ // gx,gy: top-left in 1080p space; area-sampled
    if(a<=0||g.w==0)return; D S=H/1080.0; D x0=gx*S,y0=gy*S,x1=(gx+g.w*sc)*S,y1=(gy+g.h*sc)*S; int X0=max(0,(int)floor(x0)),X1=min(W-1,(int)ceil(x1)),Y0=max(0,(int)floor(y0)),Y1=min(H-1,(int)ceil(y1)); D inv=1/(S*sc); int ss=S*sc<0.8?3:(S*sc<1.01?2:3);
    for(int y=Y0;y<=Y1;y++)for(int x=X0;x<=X1;x++){ D s=0; for(int j=0;j<ss;j++)for(int i=0;i<ss;i++){ D u=(x+(i+.5)/ss-x0)*inv-.5,v=(y+(j+.5)/ss-y0)*inv-.5; int iu=(int)floor(u),iv=(int)floor(v); D fu=u-iu,fv=v-iv; auto at=[&](int q,int r)->D{return q<0||r<0||q>=g.w||r>=g.h?0:g.d[r*g.w+q];}; s+=(at(iu,iv)*(1-fu)+at(iu+1,iv)*fu)*(1-fv)+(at(iu,iv+1)*(1-fu)+at(iu+1,iv+1)*fu)*fv; } s*=a/(255.0*ss*ss); if(s<=0)continue; int o=y*W+x; for(int k=0;k<3;k++){ float&q=pl[k][o]; q=q*(1-s)+col[k]*s; } } }
  // centred string, per-glyph staggered fade, slow tracking drift
  void draw(Frame&f,const string&k,D cx,D cy,D sc,const float col[3],D t,D in,D out,D stag=0.09,D fin=0.7,D fout=0.6,D track=0.0){ auto it=m.find(k); if(it==m.end()){static std::map<string,int>w;if(!w[k]++)fprintf(stderr,"missing text %s\n",k.c_str());return;} Str&s=it->second; int n=s.g.size(); if(t<in||t>out+fout+0.01)return;
    for(int i=0;i<n;i++){ D a=ss(in+i*stag,in+i*stag+fin,t)*(1-ss(out,out+fout,t)); D mx=(s.g[i].x+s.g[i].w*.5-s.w*.5); D gx=cx+(mx*(1+track*(t-in)/(out-in))-s.g[i].w*.5)*sc; blit(f,s.g[i],gx,cy+(s.g[i].y-s.h*.5)*sc,sc,col,a); } }
  // dynamic ascii (numbers). align: 0 left, .5 centre, 1 right
  void num(Frame&f,const string&at,const string&str,D x,D y,D sc,const float col[3],D a,D align=0.5){ auto&A=atlas[at]; D w=0; for(char c:str)w+=A[(int)c].second; D px=x-w*sc*align; for(char c:str){ auto&g=A[(int)c]; blit(f,g.first,px+g.first.x*sc,y+g.first.y*sc,sc,col,a); px+=g.second*sc; } } };
