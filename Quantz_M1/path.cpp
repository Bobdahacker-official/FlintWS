// Shortest legal octilinear route, with a bend cost and optional inner-layer escape.
#include <vector>
#include <queue>
#include <algorithm>
#include <cmath>
using namespace std;
struct Node {int i,c,f;bool operator<(const Node& o)const{return f>o.f;}};
extern "C" int solve(int W,int H,int L,unsigned char* mask,int s,int t,int* out){
 int n=W*H,N=n*L,tx=t%W,ty=t%n/W;
 auto dist=[&](int i){int dx=abs(i%W-tx),dy=abs(i%n/W-ty);return 10*max(dx,dy)+4*min(dx,dy);};
 vector<int> g(N,1<<30),prev(N,-1);priority_queue<Node> q;
 q.push({s,0,dist(s)});g[s]=0;
 int dirs[]={1,W,-1,-W,1+W,1-W,-1-W,W-1};
 while(!q.empty()){
  auto [i,c,f]=q.top();q.pop();
  if(c!=g[i])continue;
  if(i==t){int k=0;for(;i!=-1 && k<40000;i=prev[i])out[k++]=i;return k;}
  auto push=[&](int j,int cost){
    if(mask[j]||g[j]<=c+cost)return;
    g[j]=c+cost;prev[j]=i;q.push({j,g[j],g[j]+dist(j)});
  };
  for(int j=0;j<8;j++)push(i+dirs[j],((j<4?10:14)*(i>=2*n?3:1))+(prev[i]>=0&&i-prev[i]!=dirs[j]?40:0));
  if(!mask[n*3+i%n])for(int l=0;l<L;l++)if(l!=i/n)push(l*n+i%n,1000);
 }
 return 0;
}
