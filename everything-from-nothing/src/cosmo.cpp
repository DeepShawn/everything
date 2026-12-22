// cosmo.cpp -- a real particle-mesh N-body universe: 256^3 particles, 512^3 force mesh, home-made FFT.
// Baked once (film --bake cosmo); the renderer later interpolates the dark-matter sheet between particles.
#include "film.h"
#include <complex>
static const int LN=16;
struct Fft { int n; vector<float> c,s; vector<int> br; Fft(int n_):n(n_){ c.resize(n);s.resize(n);br.resize(n); for(int i=0;i<n;i++){c[i]=cos(TAU_*i/n);s[i]=-sin(TAU_*i/n);} int b=0;while((1<<b)<n)b++; for(int i=0;i<n;i++){int r=0;for(int k=0;k<b;k++)if(i>>k&1)r|=1<<(b-1-k);br[i]=r;} }
  void run(float*__restrict re,float*__restrict im,bool inv)const{ // [n][16], in place
    for(int i=0;i<n;i++)if(br[i]>i)for(int l=0;l<LN;l++){std::swap(re[i*LN+l],re[br[i]*LN+l]);std::swap(im[i*LN+l],im[br[i]*LN+l]);}
    for(int len=2;len<=n;len<<=1){ int h=len/2,st=n/len; for(int i=0;i<n;i+=len)for(int j=0;j<h;j++){ float wr=c[j*st],wi=inv?-s[j*st]:s[j*st]; float*__restrict a=re+(i+j)*LN,*__restrict b=im+(i+j)*LN,*__restrict p=re+(i+j+h)*LN,*__restrict q=im+(i+j+h)*LN;
      #pragma GCC ivdep
      for(int l=0;l<LN;l++){ float tr=p[l]*wr-q[l]*wi,ti=p[l]*wi+q[l]*wr; p[l]=a[l]-tr;q[l]=b[l]-ti;a[l]+=tr;b[l]+=ti; } } } } };
typedef vector<float> VF;
static void fft3(VF&re,VF&im,int n,bool inv){ Fft F(n); size_t N=n;
  #pragma omp parallel
  { VF a(n*LN),b(n*LN);
    #pragma omp for schedule(static) collapse(2)
    for(int z=0;z<n;z++)for(int y0=0;y0<n;y0+=LN){ for(int l=0;l<LN;l++){ size_t o=(z*N+y0+l)*N; for(int x=0;x<n;x++){a[x*LN+l]=re[o+x];b[x*LN+l]=im[o+x];} } F.run(a.data(),b.data(),inv); for(int l=0;l<LN;l++){ size_t o=(z*N+y0+l)*N; for(int x=0;x<n;x++){re[o+x]=a[x*LN+l];im[o+x]=b[x*LN+l];} } }
    #pragma omp for schedule(static) collapse(2)
    for(int z=0;z<n;z++)for(int x0=0;x0<n;x0+=LN){ for(int y=0;y<n;y++){ size_t o=(z*N+y)*N+x0; memcpy(&a[y*LN],&re[o],4*LN);memcpy(&b[y*LN],&im[o],4*LN);} F.run(a.data(),b.data(),inv); for(int y=0;y<n;y++){ size_t o=(z*N+y)*N+x0; memcpy(&re[o],&a[y*LN],4*LN);memcpy(&im[o],&b[y*LN],4*LN);} }
    #pragma omp for schedule(static) collapse(2)
    for(int y=0;y<n;y++)for(int x0=0;x0<n;x0+=LN){ for(int z=0;z<n;z++){ size_t o=(z*N+y)*N+x0; memcpy(&a[z*LN],&re[o],4*LN);memcpy(&b[z*LN],&im[o],4*LN);} F.run(a.data(),b.data(),inv); for(int z=0;z<n;z++){ size_t o=(z*N+y)*N+x0; memcpy(&re[o],&a[z*LN],4*LN);memcpy(&im[o],&b[z*LN],4*LN);} } }
  if(inv){ float k=1.0f/((float)n*n*n); size_t T=N*N*N;
    #pragma omp parallel for
    for(size_t i=0;i<T;i++){re[i]*=k;im[i]*=k;} } }
static D bbks(D k){ D q=k/0.21; if(q<1e-9)return 1; return log(1+2.34*q)/(2.34*q)*pow(1+3.89*q+pow(16.1*q,2)+pow(5.46*q,3)+pow(6.71*q,4),-0.25); }
int bake_cosmo(const char*fn,int M){ // M: force mesh
  const int n=256; const size_t P=(size_t)n*n*n; const D Lbox=150; auto T0=std::chrono::steady_clock::now(); auto el=[&]{return std::chrono::duration<D>(std::chrono::steady_clock::now()-T0).count();};
  VF px(P),py(P),pz(P),vx(P),vy(P),vz(P); { // initial conditions: gaussian field -> Zel'dovich displacement
    VF re(P),im(P); 
    #pragma omp parallel for
    for(size_t i=0;i<P;i++){ D u=std::max(hsh(i*2+20261222u),1e-9),v=hsh(i*2+1+77777u); re[i]=sqrt(-2*log(u))*cos(TAU_*v); im[i]=0; } fft3(re,im,n,false);
    auto kk=[&](int i){return (D)(i<=n/2?i:i-n)*TAU_/Lbox;}; D var=0; 
    #pragma omp parallel for reduction(+:var)
    for(int z=0;z<n;z++)for(int y=0;y<n;y++)for(int x=0;x<n;x++){ D k=sqrt(kk(x)*kk(x)+kk(y)*kk(y)+kk(z)*kk(z)); if(k==0)continue; D T=bbks(k),Pk=k*T*T,kr=k*8,W=3*(sin(kr)-kr*cos(kr))/(kr*kr*kr); var+=Pk*W*W; }
    var/=(D)P; D A=0.95/sqrt(var); // sigma8 (white noise has |d_k|^2 = P, inverse FFT divides by P)
    for(int c=0;c<3;c++){ VF a(P),b(P);
      #pragma omp parallel for
      for(int z=0;z<n;z++)for(int y=0;y<n;y++)for(int x=0;x<n;x++){ size_t i=((size_t)z*n+y)*n+x; D kx=kk(x),ky=kk(y),kz=kk(z),k2=kx*kx+ky*ky+kz*kz; if(k2==0||x==n/2||y==n/2||z==n/2){a[i]=b[i]=0;continue;} D k=sqrt(k2),s=A*sqrt(k)*bbks(k),kc=c==0?kx:c==1?ky:kz; D f=s*kc/k2; a[i]=-im[i]*f; b[i]=re[i]*f; } // i*k/k^2*delta
      fft3(a,b,n,true); VF&d=c==0?px:c==1?py:pz; d.swap(a); } }
  D ms=0; for(size_t i=0;i<P;i+=97)ms+=px[i]*px[i]; fprintf(stderr,"[cosmo] IC ready %.1fs, rms displacement %.2f Mpc/h\n",el(),sqrt(3*ms/(P/97)));
  const float cell=(float)M/n, u=M/Lbox; D a0=0.06; // positions in mesh units
  #pragma omp parallel for
  for(int z=0;z<n;z++)for(int y=0;y<n;y++)for(int x=0;x<n;x++){ size_t i=((size_t)z*n+y)*n+x; float sx=px[i]*u,sy=py[i]*u,sz=pz[i]*u; D ah=a0+0.0; float pv=pow(ah,1.5); vx[i]=sx*pv;vy[i]=sy*pv;vz[i]=sz*pv; px[i]=x*cell+a0*sx;py[i]=y*cell+a0*sy;pz[i]=z*cell+a0*sz; }
  const size_t MM=(size_t)M*M*M; VF rho(MM),im(MM); FILE*f=fopen(fn,"wb"); int hdr[4]={n,M,0,0}; fwrite(hdr,4,4,f); vector<D> snapA={0.06,0.14,0.24,0.36,0.50,0.70,1.0}; size_t next=0; D a=a0; const int steps=44; D da=(1.0-a0)/steps; int ns=0; hdr[2]=snapA.size();
  vector<std::atomic<int>> locks(M);
  auto deposit=[&]{ std::fill(rho.begin(),rho.end(),0.0f); // CIC; threads own z-slabs
    #pragma omp parallel
    { int nt=omp_get_num_threads(),id=omp_get_thread_num(); int z0=(size_t)M*id/nt,z1=(size_t)M*(id+1)/nt; 
      for(size_t i=0;i<P;i++){ float Z=pz[i]; int iz=(int)floorf(Z); int w0=((iz%M)+M)%M,w1=w0+1==M?0:w0+1; bool A=w0>=z0&&w0<z1,B_=w1>=z0&&w1<z1; if(!A&&!B_)continue; float X=px[i],Y=py[i]; int ix=(int)floorf(X),iy=(int)floorf(Y); float fx=X-ix,fy=Y-iy,fz=Z-iz; ix=((ix%M)+M)%M;iy=((iy%M)+M)%M; int jx=ix+1==M?0:ix+1,jy=iy+1==M?0:iy+1;
        for(int q=0;q<2;q++){ if(!(q?B_:A))continue; size_t o=(size_t)(q?w1:w0)*M; float wz=q?fz:1-fz; float*r=&rho[(o+iy)*M],*s=&rho[(o+jy)*M]; r[ix]+=wz*(1-fy)*(1-fx);r[jx]+=wz*(1-fy)*fx;s[ix]+=wz*fy*(1-fx);s[jx]+=wz*fy*fx; } } } };
  auto snap=[&]{ deposit(); const float k0=(float)MM/P; vector<int16_t> o(P); for(int c=0;c<3;c++){ VF&d=c==0?px:c==1?py:pz; 
      #pragma omp parallel for
      for(int z=0;z<n;z++)for(int y=0;y<n;y++)for(int x=0;x<n;x++){ size_t i=((size_t)z*n+y)*n+x; float q=(c==0?x:c==1?y:z)*cell; o[i]=(int16_t)lrintf(std::max(-32767.f,std::min(32767.f,(d[i]-q)/M*4*32767))); } fwrite(o.data(),2,P,f); }
    vector<uint8_t> l(P); 
    #pragma omp parallel for
    for(size_t i=0;i<P;i++){ int ix=((int)lrintf(px[i])%M+M)%M,iy=((int)lrintf(py[i])%M+M)%M,iz=((int)lrintf(pz[i])%M+M)%M; float r=0; for(int dz=-1;dz<=1;dz++)for(int dy=-1;dy<=1;dy++){ size_t o2=((size_t)((iz+dz+M)%M)*M+(iy+dy+M)%M)*M; for(int dx=-1;dx<=1;dx++)r+=rho[o2+(ix+dx+M)%M]; } r*=k0/27; l[i]=(uint8_t)std::max(0.f,std::min(255.f,(log2f(r+0.05f)+4)*16)); } fwrite(l.data(),1,P,f); ns++; fprintf(stderr,"[cosmo] snapshot %d a=%.2f  %.1fs\n",ns,a,el()); };
  snap(); next=1;
  for(int st=0;st<steps;st++){ deposit(); const float k0=(float)MM/P; std::fill(im.begin(),im.end(),0.0f);
    #pragma omp parallel for
    for(size_t i=0;i<MM;i++)rho[i]=rho[i]*k0-1; fft3(rho,im,M,false);
    #pragma omp parallel for
    for(int z=0;z<M;z++)for(int y=0;y<M;y++){ D sz=sin(TAU_/2*z/M),sy=sin(TAU_/2*y/M); size_t o=((size_t)z*M+y)*M; for(int x=0;x<M;x++){ D sx=sin(TAU_/2*x/M),g=4*(sx*sx+sy*sy+sz*sz); float G=g>0?-1.5/(a*g):0; rho[o+x]*=G;im[o+x]*=G; } } fft3(rho,im,M,true);
    float Fk=sqrt(a)*da; if(st==0)Fk*=0.5f; D ah=a+da/2; float Fd=sqrt(ah)/(ah*ah)*da;
    #pragma omp parallel for schedule(static)
    for(size_t i=0;i<P;i++){ int ix=(int)floorf(px[i]),iy=(int)floorf(py[i]),iz=(int)floorf(pz[i]); float fx=px[i]-ix,fy=py[i]-iy,fz=pz[i]-iz; float g0=0,g1=0,g2=0; auto w=[&](int v){return ((v%M)+M)%M;}; for(int c=0;c<8;c++){ int X=w(ix+(c&1)),Y=w(iy+(c>>1&1)),Z=w(iz+(c>>2)); float wt=((c&1)?fx:1-fx)*((c>>1&1)?fy:1-fy)*((c>>2)?fz:1-fz); auto at=[&](int xx,int yy,int zz){return rho[((size_t)zz*M+yy)*M+xx];}; g0+=wt*(at(X+1==M?0:X+1,Y,Z)-at(X?X-1:M-1,Y,Z)); g1+=wt*(at(X,Y+1==M?0:Y+1,Z)-at(X,Y?Y-1:M-1,Z)); g2+=wt*(at(X,Y,Z+1==M?0:Z+1)-at(X,Y,Z?Z-1:M-1)); }
      vx[i]-=Fk*0.5f*g0;vy[i]-=Fk*0.5f*g1;vz[i]-=Fk*0.5f*g2; px[i]+=Fd*vx[i];py[i]+=Fd*vy[i];pz[i]+=Fd*vz[i]; }
    a+=da; if(next<snapA.size()&&a>=snapA[next]-da*0.51){ snapA[next]=a; snap(); next++; } if(st%10==0)fprintf(stderr,"[cosmo] step %d a=%.3f %.1fs\n",st,a,el()); }
  // densest halo (for the camera to fall into)
  deposit(); size_t best=0; float bv=0; for(size_t i=0;i<MM;i++)if(rho[i]>bv){bv=rho[i];best=i;} float hd[4]={(float)(best%M)/M,(float)(best/M%M)/M,(float)(best/M/M)/M,bv}; fwrite(hd,4,4,f); for(D v:snapA){float x=v;fwrite(&x,4,1,f);} fseek(f,8,SEEK_SET); int s=ns; fwrite(&s,4,1,f); fclose(f); fprintf(stderr,"[cosmo] done %.1fs, densest halo (%.3f %.3f %.3f) rho=%.0f, %d snapshots\n",el(),hd[0],hd[1],hd[2],bv,ns); return 0; }
