// map: bird's-eye chart of terrain above the clouds (scouting a flight path). map out.ppm x0 z0 size
#include "../src/engine.h"
#include "peaks_ispc.h"
int g_frame=0;
int main(int c,char**a){ D x0=atof(a[2]),z0=atof(a[3]),S=atof(a[4]); int N=900; vector<uint8_t> o(3*N*N); ispc::PeakP p; memset(&p,0,sizeof p); p.top=1.75; par(N,[&](int j){ for(int i=0;i<N;i++){ D x=x0+S*i/N,z=z0+S*(N-1-j)/N; D h=ispc::peak_h(x,z),t=ispc::peak_top(p,x,z); D hx=ispc::peak_h(x+S/N,z); D sh=cl(0.5+(h-hx)*N/S*0.5); D v[3]; if(h<t){ D k=cl((t-1.4)/1.4); v[0]=0.25+0.4*k;v[1]=0.3+0.4*k;v[2]=0.45+0.4*k; } else { D k=cl((h-1.6)/2.2); v[0]=(0.3+0.7*k)*sh*1.4;v[1]=(0.25+0.7*k)*sh*1.3;v[2]=(0.2+0.75*k)*sh*1.3; } D gx=fmod(x+1000,5.0),gz=fmod(z+1000,5.0); if(gx<S/N||gz<S/N){v[0]*=0.5;v[1]*=0.5;v[2]*=0.5;} for(int k=0;k<3;k++)o[3*(j*N+i)+k]=255*cl(v[k]); } }); FILE*f=fopen(a[1],"wb"); fprintf(f,"P6 %d %d 255\n",N,N); fwrite(o.data(),1,o.size(),f); fclose(f); }
