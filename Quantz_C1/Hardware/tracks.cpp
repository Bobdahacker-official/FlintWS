// C1 octilinear grid router. Dimensions are millimetres. A blocked cell stores
// its owning net, or -1 when clearances from two different nets intersect.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <queue>
#include <vector>
using namespace std;
constexpr int R = 20, W = 114 * R + 1, H = 96 * R + 1, N = W * H, L = 6;
constexpr double width[] = {.10, .25, .48};
static int16_t field[3][L * N], drill[N];
static int distanceTo[L * N], parentNode[L * N];
static int altDistance[L * N], altParent[L * N];
static uint16_t altStamp[L * N];
static uint16_t stamp[L * N], stampId;
static uint8_t nearPair[L * N];
static int16_t viaNet[N];
static int preVia[L * N];
static int grid(double v) { return int(round(v * R)); }
static int xp(int i) { return i % W; }
static int yp(int i) { return i % N / W; }
static void mark(int16_t &v, int n) { v = !v || v == n ? n : -1; }
void copper(int n, int l, double x, double y, double w, double h, double radius,
            bool pad) {
  double outer = radius + .55;
  for (int iy = max(0, grid(y - h - outer));
       iy <= min(H - 1, grid(y + h + outer)); iy++)
    for (int ix = max(0, grid(x - w - outer));
         ix <= min(W - 1, grid(x + w + outer)); ix++) {
      double dx = max(0., abs(ix / double(R) - x) - w),
             dy = max(0., abs(iy / double(R) - y) - h);
      double d = sqrt(dx * dx + dy * dy) - radius;
      int i = iy * W + ix;
      if (d < .34)
        mark(drill[i], pad ? -1 : n);
      for (int a = 0; a < 3; a++)
        if (d < .135 + width[a] / 2)
          for (int z = 0; z < L; z++)
            if (l < 0 || z == l)
              mark(field[a][i + z * N], n);
    }
}
struct Step {
  int i, g, f;
  bool operator<(const Step &o) const { return f > o.f; }
};
vector<int> search(int n, int a, int start, int end, bool fan, bool coupled,
                   int maxVisits) {
  stampId++;
  priority_queue<Step> open;
  int seen = 0;
  priority_queue<Step> other;
  bool rev = false;
  auto score = distanceTo, prev = parentNode;
  auto visited = stamp;
  int tx = xp(end), ty = yp(end);
  auto push = [&](int i, int g, int p) {
    if (visited[i] == stampId && score[i] <= g)
      return;
    int x = xp(i), y = yp(i);
    if (x < 13 || x > W - 14 || y < 13 || y > H - 14)
      return;
    if (field[a][i] && field[a][i] != n)
      return;
    int dx = abs(tx - x), dy = abs(ty - y);
    int heuristic = fan ? 0
                        : (29 * max(dx, dy) + 12 * min(dx, dy) +
                           (i / N != end / N ? 520 : 0));
    visited[i] = stampId;
    score[i] = g;
    prev[i] = p;
    open.push({i, g, g + heuristic});
  };
  if (!fan && viaNet[start % N] == n) {
    for (int z = 0; z < L; z++)
      push(z * N + start % N, 0, -1);
  } else
    push(start, 0, -1);
  constexpr int step[] = {1, -1, W, -W, W + 1, W - 1, 1 - W, -1 - W};
  auto change = [&]() {
    rev = !rev;
    open.swap(other);
    score = rev ? altDistance : distanceTo;
    prev = rev ? altParent : parentNode;
    visited = rev ? altStamp : stamp;
    tx = xp(rev ? start : end);
    ty = yp(rev ? start : end);
  };
  if (!fan) {
    change();
    if (viaNet[end % N] == n) {
      for (int z = 0; z < L; z++)
        push(z * N + end % N, 0, -1);
    } else
      push(end, 0, -1);
    change();
  }
  while (!open.empty() && seen++ < maxVisits) {
    if (!fan && !other.empty() && seen % 48 == 0)
      change();
    auto [i, g, f] = open.top();
    open.pop();
    if (g != score[i])
      continue;
    if (!fan && stamp[i] == stampId && altStamp[i] == stampId) {
      vector<int> path;
      for (int j = i; j != -1; j = parentNode[j])
        path.push_back(j);
      reverse(path.begin(), path.end());
      for (int j = altParent[i]; j != -1; j = altParent[j])
        path.push_back(j);
      return path;
    }
    int j = i % N, x = xp(i), y = yp(i);
    bool via = (!drill[j] || drill[j] == n) && x >= 16 && x < W - 16 &&
               y >= 16 && y < H - 16;
    if (fan && via) {
      vector<int> path;
      while (i != -1) {
        path.push_back(i);
        i = parentNode[i];
      }
      reverse(path.begin(), path.end());
      return path;
    }
    for (int k = 0; k < 8; k++) {
      int u = i + step[k];
      int bend = prev[i] >= 0 && i - prev[i] != step[k] ? 31 : 0;
      push(u,
           g + (k < 4 ? 10 : 14) + bend +
               (coupled ? min(3, abs(6 - int(nearPair[u]))) : 0),
           i);
    }
    if (!fan && via)
      for (int l = 0; l < L; l++)
        if (i / N != l)
          push(l * N + j, g + 195, i);
  }
  return {};
}
void viaAt(int n, int i) {
  viaNet[i % N] = n;
  copper(n, -1, xp(i) / double(R), yp(i) / double(R), 0, 0, .2, true);
  for (int y = -16; y <= 16; y++)
    for (int x = -16; x <= 16; x++)
      if (x * x + y * y < 256)
        drill[i % N + y * W + x] = -1;
  cout << "V " << n << " " << xp(i) << " " << yp(i) << "\n";
}
int main() {
  int count;
  cin >> count;
  for (int t = 0; t < count; t++) {
    int n, l;
    double x, y, w, h;
    cin >> n >> l >> x >> y >> w >> h;
    copper(n, l, x, y, w / 2, h / 2, 0, true);
    if (l < 0 && n > 0)
      viaNet[grid(y) * W + grid(x)] = n;
  }
  vector<int> escape(L * N, 0);
  int n, a, l, z, kind;
  double x, y, X, Y;
  vector<int> last;
  while (cin >> n >> a >> l >> x >> y >> z >> X >> Y >> kind) {
    int s = l * N + grid(y) * W + grid(x), t = z * N + grid(Y) * W + grid(X);
    bool fan = kind == 1 || kind == 5 || kind == 6;
    if (kind == 8) {
      if (!drill[t % N]) {
        int dir = t > s ? W : -W;
        bool ok = true;
        for (int j = s; j != t + dir; j += dir)
          if (field[0][j] && field[0][j] != n)
            ok = false;
        if (ok) {
          for (int j = s; j != t + dir; j += dir)
            copper(n, l, xp(j) / double(R), yp(j) / double(R), 0, 0, .05,
                   false);
          cout << "T " << n << " 0.1 " << l << " " << xp(s) << " " << yp(s)
               << " " << xp(t) << " " << yp(t) << "\n";
          viaAt(n, t);
          preVia[s] = escape[s] = t;
        }
      }
      continue;
    }
    if (preVia[s] && fan)
      continue;
    if (!fan && kind != 4) {
      if (escape[s])
        s = escape[s];
      if (escape[t])
        t = escape[t];
    }
    if (kind == 5) {
      bool free = true;
      for (int u = 0; u < L; u++)
        if (field[2][s % N + u * N] && field[2][s % N + u * N] != n)
          free = false;
      if (free) {
        viaAt(n, s);
        continue;
      }
    }
    if (kind == 4) {
      int dir = (t > s ? 1 : -1) * (abs(t - s) > W / 2 ? W : 1);
      int last = s;
      for (int j = s; j != t + dir; j += dir) {
        if (field[0][j] && field[0][j] != n)
          break;
        last = j;
      }
      for (int j = s; j != last + dir; j += dir)
        copper(n, l, xp(j) / double(R), yp(j) / double(R), 0, 0, .05, false);

      continue;
    }
    if (kind == 3)
      for (int u : last)
        for (int dx = -12; dx <= 12; dx++)
          for (int dy = -12; dy <= 12; dy++) {
            int v = u + dx + dy * W;
            int d = round(sqrt(dx * dx + dy * dy));
            if (!nearPair[v] || d < nearPair[v])
              nearPair[v] = d;
          }
    vector<int> path;
    for (; a >= 0; --a) {
      path = search(n, a, s, t, fan, kind == 3, fan ? 42000 : 1450000);
      if (path.empty() && !fan) {
        path = search(n, a, t, s, false, kind == 3, 390000);
        reverse(path.begin(), path.end());
      }
      if (!path.empty())
        break;
    }
    if (kind == 3)
      for (int u : last)
        for (int d = -12; d <= 12; d++)
          fill(nearPair + u + d * W - 12, nearPair + u + d * W + 13, 0);
    if (kind == 2)
      last = path;
    if (path.empty() && kind == 6) {
      bool free = true;
      for (int u = 0; u < L; u++)
        if (field[2][s % N + u * N] && field[2][s % N + u * N] != n)
          free = false;
      if (free)
        viaAt(n, s);
      continue;
    }
    if (path.empty()) {
      cout << "F " << n << " " << x << " " << y << " " << X << " " << Y << "\n";
      continue;
    }
    int prev = path.front();
    for (size_t i = 0; i < path.size(); ++i) {
      int v = path[i];
      copper(n, v / N, xp(v) / double(R), yp(v) / double(R), 0, 0, width[a] / 2,
             false);
      if (!i || (i + 1 < path.size() && path[i + 1] - v == v - path[i - 1]))
        continue;
      if (v / N != prev / N)
        viaAt(n, v);
      else
        cout << "T " << n << " " << width[a] << " " << v / N << " " << xp(prev)
             << " " << yp(prev) << " " << xp(v) << " " << yp(v) << "\n";
      prev = v;
    }
    if (fan) {
      viaAt(n, path.back());
      escape[s] = path.back();
    }
  }
}
