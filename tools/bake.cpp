// Offline baker: eroded island height maps, surface maps and sound loops.
// clang++ -O2 -std=c++17 tools/bake.cpp -o /tmp/bake && /tmp/bake baked
#include <cmath>
#include <cstdio>
#include <cstdint>
#include <vector>
#include <random>
#include <string>
#include <algorithm>
using namespace std;
const int N=1536; float CELL=8.f;         // metres per point: 8, or 16 for the big island
typedef vector<float> F;
static uint32_t H(int x,int y,int s){uint32_t h=x*374761393u+y*668265263u+s*2246822519u;h=(h^(h>>13))*1274126177u;h^=h>>16;h*=2654435761u;return h^(h>>15);}
static float grad(int ix,int iy,float fx,float fy,int s){float a=(H(ix,iy,s)&0xffff)/65536.f*6.2831853f;return cosf(a)*fx+sinf(a)*fy;}
static float noise(float x,float y,int s){int ix=floorf(x),iy=floorf(y);float fx=x-ix,fy=y-iy;float u=fx*fx*fx*(fx*(fx*6-15)+10),v=fy*fy*fy*(fy*(fy*6-15)+10);
 float a=grad(ix,iy,fx,fy,s),b=grad(ix+1,iy,fx-1,fy,s),c=grad(ix,iy+1,fx,fy-1,s),d=grad(ix+1,iy+1,fx-1,fy-1,s);
 return 1.5f*((a+(b-a)*u)+((c+(d-c)*u)-(a+(b-a)*u))*v);}
static float fbm(float x,float y,int o,int s){float a=.5,r=0;for(int i=0;i<o;i++){r+=a*noise(x,y,s+i);x=x*2.03f+17;y=y*2.03f+9;a*=.5;}return r;}
static float ridged(float x,float y,int o,int s){float a=.5,r=0,w=1;for(int i=0;i<o;i++){float n=1-fabsf(noise(x,y,s+i));n*=n;n*=w;w=min(1.f,max(0.f,n*1.6f));r+=a*n;x=x*2.07f+31;y=y*2.07f+5;a*=.5;}return r;}
static float ss(float a,float b,float x){float t=min(1.f,max(0.f,(x-a)/(b-a)));return t*t*(3-2*t);}
static float mix(float a,float b,float t){return a+(b-a)*t;}
struct Isl{const char*name;float ax,az;float rx,rz,hdg,elev;float mx,mz,mr,mh;float tx,tz,tw,tl;int seed;float hill;
 // options for the newer islands: coral reef and lagoon, second mountain, valley width, how much forest
 int atoll=0;float lx=0,lz=0,lr=0;float nx=0,nz=0,nr=0,nh=0;float v0=250,v1=2100;float fk=1;int hub=0;int ice=0;};        // ice: a short airfield on a cliff, open to the sea on one side only
// The big island's roads, in metres from its centre. Same numbers as ROADS in world/map.gd
static const float ROAD[][4]={{-936,1200,-936,5640},{936,1200,936,5640},{-936,5640,936,5640},
 {-2200,-1900,2200,-1900},{2200,-1900,2200,1500},{2200,1500,-2200,1500},{-2200,1500,-2200,-1900},
 {-2200,-200,2200,-200},{0,-1900,0,1500},{2200,-200,7200,600},{-2200,-200,-7000,-900},{0,-1900,600,-6200}};
static float roadd(float x,float z){float b=1e9;for(auto&r:ROAD){float dx=r[2]-r[0],dz=r[3]-r[1],t=min(1.f,max(0.f,((x-r[0])*dx+(z-r[1])*dz)/(dx*dx+dz*dz)));b=min(b,hypotf(x-r[0]-dx*t,z-r[1]-dz*t));}return b;}
static float boxd(float u,float v,float u0,float u1,float v0,float v1){float dx=max(max(u0-u,u-u1),0.f),dy=max(max(v0-v,v-v1),0.f);return sqrtf(dx*dx+dy*dy);}
F blur(const F&h,int r){F t(N*N),o(N*N);for(int y=0;y<N;y++){double s=0;for(int x=-r;x<=r;x++)s+=h[y*N+clamp(x,0,N-1)];for(int x=0;x<N;x++){t[y*N+x]=s/(2*r+1);s+=h[y*N+min(N-1,x+r+1)]-h[y*N+max(0,x-r)];}}
 for(int x=0;x<N;x++){double s=0;for(int y=-r;y<=r;y++)s+=t[clamp(y,0,N-1)*N+x];for(int y=0;y<N;y++){o[y*N+x]=s/(2*r+1);s+=t[min(N-1,y+r+1)*N+x]-t[max(0,y-r)*N+x];}}return o;}
void erode(F&h,F&flow,int drops,int seed){mt19937 g(seed);uniform_real_distribution<float>U(2,N-4);const float S=600;for(auto&v:h)v/=S;
 for(int d=0;d<drops;d++){float x=U(g),y=U(g),dx=0,dy=0,sp=1,w=1,sed=0;if(h[(int)y*N+(int)x]<0.005f)continue;
  for(int l=0;l<90;l++){int ix=x,iy=y;float fx=x-ix,fy=y-iy;int i=iy*N+ix;float a=h[i],b=h[i+1],c=h[i+N],e=h[i+N+1];
   float gx=(b-a)*(1-fy)+(e-c)*fy,gy=(c-a)*(1-fx)+(e-b)*fx,hh=a*(1-fx)*(1-fy)+b*fx*(1-fy)+c*(1-fx)*fy+e*fx*fy;
   dx=dx*.1f-gx*.9f;dy=dy*.1f-gy*.9f;float L=sqrtf(dx*dx+dy*dy);if(L<1e-9f)break;dx/=L;dy/=L;x+=dx;y+=dy;if(x<3||y<3||x>N-5||y>N-5)break;
   int jx=x,jy=y;float ux=x-jx,uy=y-jy;int j=jy*N+jx;float nh=h[j]*(1-ux)*(1-uy)+h[j+1]*ux*(1-uy)+h[j+N]*(1-ux)*uy+h[j+N+1]*ux*uy;float dh=nh-hh;
   flow[i]+=w;float cap=max(-dh,.0006f)*sp*w*5.f;
   if(sed>cap||dh>0){float q=dh>0?min(dh,sed):(sed-cap)*.3f;sed-=q;h[i]+=q*(1-fx)*(1-fy);h[i+1]+=q*fx*(1-fy);h[i+N]+=q*(1-fx)*fy;h[i+N+1]+=q*fx*fy;}
   else{float q=min((cap-sed)*.3f,-dh);sed+=q;float W[25],t=0;for(int k=0;k<25;k++){float r=3-hypotf(k%5-2,k/5-2);W[k]=max(0.f,r);t+=W[k];}
     for(int k=0;k<25;k++){int X=ix+k%5-2,Y=iy+k/5-2;if(X>=0&&Y>=0&&X<N&&Y<N)h[Y*N+X]-=q*W[k]/t;}}
   sp=sqrtf(max(0.f,sp*sp-dh*4));w*=.985f;if(nh<0.002f)break;}}
 for(auto&v:h)v*=S;}
void save(string f,const void*p,size_t n){FILE*o=fopen(f.c_str(),"wb");fwrite(p,1,n,o);fclose(o);}
string only;
void island(const Isl&I,string out){if(only!=""&&only!=I.name)return;CELL=I.hub?16.f:8.f;const float V0=I.hub?-1150.f:I.ice?-250.f:-680.f,V1=I.hub?900.f:I.ice?80.f:130.f,U1=I.ice?930.f:1850.f; // the flat airport, across the runway and along it
 F h(N*N),flow(N*N,0);float hr=I.hdg*M_PI/180,dx=sinf(hr),dz=-cosf(hr),vx=cosf(hr),vz=sinf(hr);
 auto loc=[&](int i,int j,float&x,float&z,float&u,float&v){x=(i-N/2)*CELL;z=(j-N/2)*CELL;u=(x-I.rx)*dx+(z-I.rz)*dz;v=(x-I.rx)*vx+(z-I.rz)*vz;};
 for(int j=0;j<N;j++)for(int i=0;i<N;i++){float x,z,u,v;loc(i,j,x,z,u,v);
  float wx=x+900*fbm(x/2300,z/2300,4,I.seed),wz=z+900*fbm(x/2300,z/2300,4,I.seed+50);
  float r=sqrtf(wx*wx/(I.ax*I.ax)+wz*wz/(I.az*I.az));float m=(1-r)*min(I.ax,I.az); // metres inland, approx
  float cap=(I.ice?150:330)-boxd(u,v,-U1-50,U1+50,V0-20,V1-70)+(I.ice?45:90)*fbm(x/500,z/500,3,I.seed+9);m=max(m,cap);
  m+=120*fbm(x/420,z/420,4,I.seed+70);
  float land=m>0? 14*ss(0,420,m)+5*ss(0,60,m) : max(-70.f,m*.06f);
  if(I.atoll)land=m>0? 5.2f*ss(0,330,m)+1.6f*ss(0,700,m) : -2.8f*ss(0,170,-m)-1.2f*ss(0,650,-m)-60*ss(650,1250,-m);
  if(I.ice)land=m>0? 30*ss(0,70,m)+26*ss(60,900,m)+10*fbm(x/260,z/260,4,I.seed+3)*ss(60,300,m) : max(-70.f,m*.30f);      // ice cliffs straight out of the sea
  float in=ss(150,I.ice?800:1500,m);
  float ad=I.ice?boxd(u,v,-6000,1000,-190,60):boxd(u,v,-5200,5200,-500,I.hub?1100:400);float clear=ss(I.v0,I.v1,ad);if(I.hub)clear*=ss(300,2300,boxd(x,z,-2300,2300,-2000,1600));
  float md=hypotf(wx-I.mx,wz-I.mz)/I.mr;float mt=exp(-md*md*1.6f),m2=0;if(I.nr>0){float e=hypotf(wx-I.nx,wz-I.nz)/I.nr;m2=exp(-e*e*1.6f)*I.nh;}
  float rg=ridged(x/2600+3,z/2600+8,7,I.seed+20);
  land+=in*(I.hill*(0.55f+fbm(x/1300,z/1300,6,I.seed+30))*mix(.12f,1,clear)+clear*mt*I.mh*(.25f+1.05f*rg));
  if(m2>mt*I.mh)land+=in*clear*(m2-mt*I.mh)*(.25f+1.05f*rg);
  if(I.lr>0){float q=hypotf(wx-I.lx,wz-I.lz)/I.lr+.35f*fbm(x/500,z/500,4,I.seed+77);land=mix(land,-3.2f-2.5f*(1-min(q,1.f)),(1-ss(.72f,1.0f,q))*(1-ss(.30f,.42f,fbm(x/330,z/330,3,I.seed+5))));}
  h[j*N+i]=land;}
 erode(h,flow,900000,I.seed);
 F b=blur(h,1);for(int i=0;i<N*N;i++)h[i]=mix(h[i],b[i],.45f);
 // town bench + airport platform
 F bl=blur(h,24);
 for(int j=0;j<N;j++)for(int i=0;i<N;i++){float x,z,u,v;loc(i,j,x,z,u,v);float&q=h[j*N+i];
  if(I.tw>0){float d=boxd(x,z,I.tx-I.tw,I.tx+I.tw,I.tz-I.tl,I.tz+I.tl);q=mix(mix(26.f,bl[j*N+i],.35f),q,ss(0,420,d));}
  float d=boxd(u,v,-U1,U1,V0,V1);float t=I.ice?ss(8,150,d):ss(20,d>0&&v>V1?260:520,d);if(I.hub){float rd=roadd(x,z);q=mix(bl[j*N+i],q,ss(30,260,rd));}q=mix(I.elev,q,t);}
 if(I.atoll||I.nr>0||I.hub||I.ice)for(auto&q:h)q=roundf(q*32)/32; // whole 1/32 m steps pack much smaller
 // maps
 vector<uint8_t> sf(N*N*4),fo(N*N);F b1=blur(h,6),b2=blur(h,30);F fl=blur(flow,1);
 for(int j=0;j<N;j++)for(int i=0;i<N;i++){int k=j*N+i;int l=j*N+max(0,i-1),r=j*N+min(N-1,i+1),t=max(0,j-1)*N+i,d=min(N-1,j+1)*N+i;
  float nx=(h[l]-h[r])/(2*CELL),nz=(h[t]-h[d])/(2*CELL),L=1/sqrtf(1+nx*nx+nz*nz);
  float ao=1-clamp((b1[k]-h[k])/26.f,0.f,.5f)-clamp((b2[k]-h[k])/170.f,0.f,.4f);
  sf[k*4]=clamp(nx*L*127.5f+127.5f,0.f,255.f);sf[k*4+1]=clamp(nz*L*127.5f+127.5f,0.f,255.f);sf[k*4+2]=clamp(ao*255,0.f,255.f);sf[k*4+3]=clamp(log2f(1+fl[k])*26,0.f,255.f);
  float x,z,u,v;loc(i,j,x,z,u,v);float slope=1-L;
  float f=ss(-.12f,.16f,fbm(x/900,z/900,5,I.seed+90)+.08f*log2f(1+fl[k])/8)*(I.atoll?ss(3.2f,5.2f,h[k]):ss(7,16,h[k]))*I.fk*(1-ss(I.mh*.5f,I.mh*.75f,h[k]))*(1-ss(.10f,.22f,slope));
  f*=ss(40,200,boxd(u,v,-1850,1850,V0,V1))*ss(60,220,boxd(u,v,-3200,3200,-90,I.hub?850:90));if(I.hub)f*=ss(25,70,roadd(x,z));
  if(I.tw>0)f*=mix(.0f,1,ss(0,130,boxd(x,z,I.tx-I.tw,I.tx+I.tw,I.tz-I.tl,I.tz+I.tl)));
  if(I.hub&&boxd(x,z,430,818,12,380)<=0)f=.30f+.5f*ss(-.1f,.2f,fbm(x/90,z/90,3,7)); // the city park
  fo[k]=clamp(f*255,0.f,255.f);}
 save(out+"/"+I.name+"_height.bin",h.data(),N*N*4);save(out+"/"+I.name+"_surf.bin",sf.data(),sf.size());save(out+"/"+I.name+"_forest.bin",fo.data(),fo.size());
 printf("%s max %.0f m\n",I.name,*max_element(h.begin(),h.end()));}
// ---- sound loops, 16-bit mono 22050
const int SR=22050;
void snd(string f,vector<float> s,float peak){float m=1e-6;for(float v:s)m=max(m,fabsf(v));vector<int16_t>o;for(float v:s)o.push_back(v/m*peak*32767);save(f,o.data(),o.size()*2);}
vector<float> loopn(int n,float lo,float hi,int seed){ // band noise, crossfaded so it loops
 mt19937 g(seed);normal_distribution<float>G;int x=4000;vector<float>r(n+x);float a=0,b=0,ka=1-expf(-6.283f*hi/SR),kb=1-expf(-6.283f*lo/SR),a2=0;
 for(auto&v:r){float w=G(g);a+=ka*(w-a);a2+=ka*(a-a2);b+=kb*(a2-b);v=a2-b;}
 vector<float>o(r.begin(),r.begin()+n);for(int i=0;i<x;i++){float t=i/(float)x;o[i]=r[i]*sqrtf(t)+r[n+i]*sqrtf(1-t);}return o;}
void sounds(string d){int n=SR*4;
 auto norm=[](vector<float>v){double s=0;for(float q:v)s+=q*q;s=sqrt(s/v.size());for(float&q:v)q/=s;return v;};
 auto lo=norm(loopn(n,25,170,1)),mid=norm(loopn(n,300,1500,2)),hi=norm(loopn(n,1500,6000,3));
 vector<float> a(n),b(n),w(n),ab(n);
 for(int i=0;i<n;i++){float t=i/(float)SR;auto S=[&](float f){return sinf(6.2831853f*roundf(f*4)/4*t);};
  a[i]=.9f*lo[i]+.35f*mid[i]+.08f*hi[i];                                         // exhaust roar
  b[i]=.5f*S(880)+.3f*S(1320.5)+.22f*S(1768)+.12f*S(2650)+.35f*S(220)*(.7f+.3f*S(2))+.12f*hi[i]; // fan whine
  w[i]=.5f*mid[i]+.6f*hi[i]+.2f*lo[i];
  ab[i]=lo[i]*1.2f*(1+.35f*S(23))+.5f*mid[i]*(1+.4f*S(31));}
 snd(d+"/snd_roar.bin",a,.8);snd(d+"/snd_fan.bin",b,.6);snd(d+"/snd_wind.bin",w,.6);snd(d+"/snd_burner.bin",ab,.9);
 mt19937 g(5);normal_distribution<float>G;vector<float>c(SR*.5),e(SR*3),st(SR),be(SR*.5),ck(SR*.35);float p=0,q=0;
 for(size_t i=0;i<c.size();i++){float t=i/(float)SR;c[i]=(sinf(6.28f*(1150-500*t)*t)*.7f+G(g)*.5f)*expf(-t*11)*min(1.f,t*200);}
 for(size_t i=0;i<e.size();i++){float t=i/(float)SR;float k=.35f*expf(-t*2)+.02f;p+=k*(G(g)-p);q+=.02f*(G(g)-q);e[i]=(p*1.4f+q*4)*expf(-t*1.6f);}
 // stall horn: a reed that wavers a little, pulsing
 for(size_t i=0;i<st.size();i++){float t=i/(float)SR,u=fmodf(t*5,1),r=0;for(int h=1;h<9;h++)r+=sinf(6.28318f*h*(415*t+.35f*sinf(6.28318f*5*t)))/(h==1?1.6f:h);st[i]=r*min(1.f,u*25)*min(1.f,max(0.f,(.74f-u)*25));}
 // overspeed clacker: 11 hard wooden knocks a second
 vector<float> kl(SR);{float m=0;for(size_t i=0;i<kl.size();i++){float u=fmodf(i/(float)SR*11,1)/11;m+=.55f*(G(g)-m);kl[i]=(m*1.2f+sinf(6.28318f*1650*u)+.8f*sinf(6.28318f*2480*u)+.5f*sinf(6.28318f*760*u))*expf(-u*95)*min(1.f,u*3000);}}
 // chimes: struck tones, each {start, pitch}
 auto chime=[&](vector<pair<float,float>> l,float len){vector<float>o(SR*len);for(auto&q:l)for(size_t i=q.first*SR;i<o.size();i++){float t=i/(float)SR-q.first;o[i]+=(sinf(6.28318f*q.second*t)+.35f*sinf(6.28318f*q.second*2.01f*t)*expf(-t*5)+.12f*sinf(6.28318f*q.second*3.9f*t)*expf(-t*12))*expf(-t*4.5f)*min(1.f,t*300)*min(1.f,(len-t-q.first)*12);}return o;};
 snd(d+"/snd_rotate.bin",chime({{0,1175}},.7),.5);snd(d+"/snd_your_landing.bin",chime({{0,784},{.18f,988},{.36f,1175},{.72f,1175}},1.4),.55);
 snd(d+"/snd_you_have_control.bin",chime({{0,1175},{.22f,784}},1.0),.55);snd(d+"/snd_hook_down.bin",chime({{0,587}},.6),.45);
 // sonic boom: two cracks from the nose and tail shock, then rumble. thump: the same from inside
 vector<float> bo(SR*3),th(SR*.9);float b1=0,b2=0,r1=0,r2=0;
 for(size_t i=0;i<bo.size();i++){float t=i/(float)SR,s=0,x=G(g);for(float at:{0.f,.14f}){float u=t-at;if(u<0)continue;float k=.55f*expf(-u*38)+.03f;b1+=k*(x-b1);s+=b1*expf(-u*13)*2.2f+sinf(6.28318f*(48*u+9*(1-expf(-u*9))))*expf(-u*6.5f)*min(1.f,u*500)*1.1f;}
  r1+=.035f*(x-r1);r2+=.05f*(r1-r2);b2=r1*3+r2*5;s+=b2*(1-expf(-t*9))*expf(-t*1.9f)*.75f;bo[i]=tanhf(s*1.5f)*min(1.f,(3-t)*4);}
 for(size_t i=0;i<th.size();i++){float t=i/(float)SR;r1+=.03f*(G(g)-r1);float s=0;for(float at:{0.f,.11f}){float u=t-at;if(u>0)s+=(sinf(6.28318f*(52*u+5*(1-expf(-u*12))))+.5f*sinf(6.28318f*128*u)*expf(-u*9))*expf(-u*8)*min(1.f,u*250);}th[i]=tanhf((s+r1*1.6f*expf(-t*7))*1.3f)*min(1.f,(.9f-t)*10);}
 snd(d+"/snd_overspeed.bin",kl,.6);snd(d+"/snd_sonic.bin",bo,.97);snd(d+"/snd_thump.bin",th,.9);
 for(size_t i=0;i<be.size();i++){float t=i/(float)SR;be[i]=t<.2f?sinf(6.28318f*980*t)*min(1.f,(.2f-t)*50):0;}
 for(size_t i=0;i<ck.size();i++){float t=i/(float)SR;ck[i]=(sinf(6.28f*90*t)+.4f*G(g))*expf(-t*26);}
 vector<float> cl(SR*.06),ao(SR*.9);
 for(size_t i=0;i<cl.size();i++){float t=i/(float)SR;cl[i]=(sinf(6.28f*1900*t)*.6f+G(g)*.6f)*expf(-t*150)+.5f*sinf(6.28f*420*t)*expf(-t*90);}
 for(size_t i=0;i<ao.size();i++){float t=i/(float)SR;float k=fmodf(t,.3f);ao[i]=k<.24f?sinf(6.28318f*(k<.12f?1180:880)*t)*min(1.f,k*80)*min(1.f,(.24f-k)*80):0;}
 snd(d+"/snd_click.bin",cl,.6);snd(d+"/snd_apoff.bin",ao,.5);
 snd(d+"/snd_chirp.bin",c,.7);snd(d+"/snd_crash.bin",e,.95);snd(d+"/snd_stall.bin",st,.5);snd(d+"/snd_beep.bin",be,.5);snd(d+"/snd_clunk.bin",ck,.7);}
// Engine voices, one 4 second loop for each character. sound.gd mixes them, louder and higher with the power.
void voices(string d){int n=SR*4;
 auto norm=[](vector<float>v){double s=0;for(float q:v)s+=q*q;s=sqrt(s/v.size());for(float&q:v)q/=s;return v;};
 auto T=[](float f,float t,float ph=0){return sinf(6.2831853f*(roundf(f*4)/4*t+ph));};         // whole turns in 4 s, so it loops
 mt19937 g(77);uniform_real_distribution<float>U(0,1);normal_distribution<float>G;
 vector<float> ru(n),bz(n),ho(n),cr(n),ol(n),wh(n);
 {// rumble: big slow fans. Deep, breathing a little, with a soft hush on top
  auto lo=norm(loopn(n,18,85,21)),md=norm(loopn(n,90,260,22)),up=norm(loopn(n,500,1600,23)),mi=norm(loopn(n,240,620,24));          // the middle is there for small speakers, which leave out the deep part
  for(int i=0;i<n;i++){float t=i/(float)SR;ru[i]=.80f*lo[i]*(1+.22f*T(1.25f,t)+.12f*T(3.25f,t,.3f))+.80f*md[i]*(1+.15f*T(2.5f,t,.6f))+.42f*mi[i]*(1+.12f*T(1.75f,t))+.12f*up[i];}}
 {// buzz: the saw of a big fan whose blade tips pass the speed of sound: every turn 24 slightly different blades
  float amp[40],ph[40];for(int k=0;k<40;k++){amp[k]=(.35f+U(g))*expf(-powf((k-9)/13.f,2));ph[k]=U(g);}
  for(int i=0;i<n;i++){float t=i/(float)SR,r=0;for(int k=1;k<40;k++)r+=amp[k]*T(52.f*k,t,ph[k]);bz[i]=tanhf(r*.22f)*(1+.10f*T(1.5f,t));}}
 {// howl: a fighter's intake: close high tones that beat against each other over a tearing noise
  auto md=norm(loopn(n,650,2300,31)),hi=norm(loopn(n,2500,7000,32)),lo=norm(loopn(n,60,240,33));
  for(int i=0;i<n;i++){float t=i/(float)SR;float w=.30f*T(1046,t)+.26f*T(1053,t,.2f)+.20f*T(1571,t,.4f)+.17f*T(1577.5f,t)+.12f*T(2093,t,.7f)+.10f*T(3140,t);
   ho[i]=w*(1+.25f*T(5.5f,t)+.15f*T(9,t,.3f))+.34f*md[i]*(1+.2f*T(4,t))+.13f*hi[i]+.38f*lo[i];}}
 {// crackle: reheat. The shocks in a very fast jet arrive as sharp cracks: a steep rise, a slow fall, at random, over a hard rumble
  auto lo=norm(loopn(n,22,120,41)),md=norm(loopn(n,180,900,42));vector<float> sp(n,0);
  for(int k=0;k<4*115;k++){int at=U(g)*n;float a=powf(U(g),2.4f)*1.0f+.12f,len=SR*(.0025f+.006f*U(g));for(int j=0;j<len*6;j++)sp[(at+j)%n]+=a*(expf(-j/len)-.28f*expf(-j/(len*3)));}
  sp=norm(sp);for(int i=0;i<n;i++){float t=i/(float)SR;float b=1+.30f*T(11.25f,t)+.22f*T(17.5f,t,.4f)+.15f*T(3.75f,t);cr[i]=tanhf((lo[i]*b*.55f+.26f*md[i]*b+.95f*sp[i])*.26f);}}
 {// olympus: Concorde's and the Blackbird's straight jets without a big fan: a full hard roar with a low hollow tone in it
  auto lo=norm(loopn(n,35,190,51)),md=norm(loopn(n,260,1100,52)),hi=norm(loopn(n,1400,5200,53));
  for(int i=0;i<n;i++){float t=i/(float)SR;ol[i]=.85f*lo[i]*(1+.16f*T(6.25f,t))+.62f*md[i]*(1+.12f*T(2.75f,t))+.22f*hi[i]+.26f*T(318,t)+.20f*T(322.5f,t,.4f)+.10f*T(954,t);}}
 {// whine: small modern fans: smooth, high and light
  auto hi=norm(loopn(n,2200,6500,61)),md=norm(loopn(n,300,1000,62));
  for(int i=0;i<n;i++){float t=i/(float)SR;wh[i]=.34f*T(740,t)+.22f*T(1111,t,.2f)+.18f*T(1484,t,.5f)+.12f*T(2226,t)+.07f*T(2968,t,.3f)+.10f*T(743.5f,t)+.20f*hi[i]*(1+.1f*T(1,t))+.22f*md[i];}}
 // piston engines as they are: one bang after the other, each cylinder a little different from the next, the same again every second turn
 auto bangs=[&](int fire,int cyl,vector<array<float,3>> ring,float spread,float hiss,int seed){          // fire: bangs in 4 s; ring: {pitch, how fast it dies, loudness} of what each one makes ring
  mt19937 h(seed);uniform_real_distribution<float>Q(0,1);normal_distribution<float>N;vector<float>o(n,0),am(cyl),of(cyl);for(int k=0;k<cyl;k++){am[k]=(1-spread+2*spread*Q(h))*(cyl%2||k%2?1.f:.52f);of[k]=(Q(h)-.5f)*.30f;}          // the one bank of a V sounds nearer than the other
  float each=n/(float)fire;int len=SR*.07f;
  for(int f=0;f<fire;f++){float at=(f+of[f%cyl])*each,a=am[f%cyl]*(1+.10f*N(h));int i0=(int)floorf(at);float fr=at-i0,nz=0;
   for(int j=0;j<len;j++){float t=(j+1-fr)/SR,v=0;for(auto&r:ring)v+=r[2]*sinf(6.2831853f*r[0]*t)*expf(-t*r[1]);nz+=.35f*(N(h)-nz);v+=hiss*nz*expf(-t*190);o[((i0+1+j)%n+n)%n]+=a*v*min(1.f,(len-j)/200.f);}}
  return norm(o);};
 vector<float> me(n),ro(n);
 {// merlin: twelve cylinders at 3000 turns a minute, 300 bangs a second run together into a growl; the four blades beat on top, the blower sings
  auto e=bangs(1200,12,{{104,48,1.f},{212,85,.70f},{431,150,.50f},{887,260,.30f},{1530,380,.14f}},.46f,1.5f,81);auto lo=norm(loopn(n,40,170,82)),hi=norm(loopn(n,1600,5200,83));
  for(int i=0;i<n;i++){float t=i/(float)SR,b=1+.24f*T(84,t)+.10f*T(168,t,.2f)+.06f*T(1.5f,t);me[i]=tanhf((.78f*e[i]*b+.30f*lo[i]*b+.10f*T(84,t)+.05f*hi[i]+.035f*T(2150,t)+.025f*T(2162,t,.3f))*.75f);}}
 {// rotary: nine cylinders that whirl round with the propeller, each one a separate pop, and the wind of it all
  auto e=bangs(414,9,{{71,40,1.f},{158,75,.75f},{352,120,.55f},{810,240,.28f}},.45f,2.2f,91);auto lo=norm(loopn(n,30,140,92)),hi=norm(loopn(n,1200,4600,93));
  for(int i=0;i<n;i++){float t=i/(float)SR,b=1+.20f*T(46,t)+.12f*T(23,t,.4f)+.08f*T(1.25f,t);ro[i]=tanhf((.90f*e[i]*b+.26f*lo[i]*b+.10f*hi[i]*(1+.5f*T(46,t)))*.72f);}}
 snd(d+"/snd_merlin.bin",me,.85);snd(d+"/snd_rotary.bin",ro,.85);
 snd(d+"/snd_rumble.bin",ru,.85);snd(d+"/snd_buzz.bin",bz,.6);snd(d+"/snd_howl.bin",ho,.7);snd(d+"/snd_crackle.bin",cr,.95);snd(d+"/snd_olympus.bin",ol,.85);snd(d+"/snd_whine.bin",wh,.55);}
int main(int c,char**a){string o=c>1?a[1]:"baked";
 if(c>2){only=a[2];if(only=="sounds"){sounds(o);voices(o);return 0;}if(only=="voices"){voices(o);return 0;}} // a second argument bakes one island ("e"), only the sounds or only the engine voices
 //        name ax   az    runway x,z hdg elev  mountain x,z radius height  town x,z half-w half-l seed hill
 island({"a",5300,4300, 0,2200,90,14,  500,-1500,2600,620, -2300,200,520,330, 11, 95},o);
 island({"b",4500,5000, -2500,2750,135,12, 700,-900,2700,1250, 0,0,0,0, 431, 110},o);
 //        coral atoll: low, reef shelf, lagoon north of the runway. No mountain, a few green hills
 island({"c",5000,4100, 0,1500,60,6,  -600,-2700,900,70, 0,0,0,0, 77, 14, 1, 500,-1750,2350, 0,0,0,0, 250,1400, 1.25f},o);
 //        frozen peaks on both sides of a valley that is open to the sea at both ends
 island({"d",5200,5000, 0,0,20,22,  2750,950,2300,1350, 0,0,0,0, 913, 120, 0, 0,0,0, -3000,-1050,2100,1500, 260,1500, .45f},o);
 //        the big one: a city on flat ground in the middle, three runways by the south beach, hills in the north
 {Isl e{"e",10200,9300, 0,6500,90,12,  -2600,-5600,3000,330, 0,-200,1750,1450, 2027, 70};e.nx=4300;e.nz=-5200;e.nr=2600;e.nh=270;e.hub=1;island(e,o);}
 //        all ice: a glacier with one short runway by the cliffs, a mountain behind its far end and ridges on both sides
 {Isl f{"f",4700,4500, 2250,2680,320,44,  -260,-420,2500,1240, 0,0,0,0, 611, 250};f.nx=3300;f.nz=-900;f.nr=1500;f.nh=560;f.v0=60;f.v1=900;f.fk=0;f.ice=1;island(f,o);}
 if(only==""){sounds(o);voices(o);}}
