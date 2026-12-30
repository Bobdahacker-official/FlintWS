export function landscape(canvas, index) {
  let ctx = canvas.getContext("2d"),
    w = (canvas.width = 480),
    h = (canvas.height = 180);
  let seed = 300 + index,
    random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  let palettes = [
    [
      "#284546",
      "#b4d584",
      "#fffec5",
      "#678452",
      "#395647",
      "#193737",
      "#102226",
    ],
    [
      "#38306b",
      "#ec96a2",
      "#ffdd9f",
      "#a46ba4",
      "#634887",
      "#362f64",
      "#161932",
    ],
    [
      "#164779",
      "#86d8eb",
      "#ddfbff",
      "#4886ae",
      "#285792",
      "#153560",
      "#0c1e39",
    ],
    [
      "#982f26",
      "#ffa953",
      "#fff4bc",
      "#d36032",
      "#903433",
      "#521e30",
      "#250f21",
    ],
  ];
  let p = palettes[index % 4],
    g = ctx.createLinearGradient(0, 0, 0, 145);
  g.addColorStop(0, p[0]);
  g.addColorStop(1, p[1]);
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, w, h);
  ctx.fillStyle = p[2];
  for (let i = 0; i < 120; i++) ctx.fillRect(random() * w, random() * 85, 1, 1);
  let cx = [310, 180, 320, 210][index % 4];
  ctx.beginPath();
  ctx.arc(cx, 75, 37, 0, 7);
  ctx.fill();
  for (let j = 0; j < 4; j++) {
    let noise = 0;
    for (let x = 0; x < w; x++) {
      noise = noise * 0.94 + random() * 5 - 2.5;
      let y =
        89 +
        j * 24 +
        Math.sin(x / 53 + index + j) * 18 +
        Math.cos(x / 23 + j) * 7 +
        noise -
        Math.abs(x - cx) * 0.14;
      if (index % 4 === 1 && j === 2) y = Math.floor(y / 12) * 12;
      ctx.fillStyle = p[j + 3];
      ctx.fillRect(x, y | 0, 1, h);
      if (j > 1 && random() < 0.19 && index % 4 !== 1) {
        let t = random() ** 2 * (j === 3 ? 59 : 24) + 4;
        for (let z = 0; z < t; z++) {
          let d = z * (0.08 + random() * 0.1);
          ctx.fillRect(x - d, y - t + z, 2 * d + 1, 2);
        }
      } else if (index % 4 === 1 && j === 2 && x % 10 === 0) {
        let t = random() * 40;
        ctx.fillRect(x, y - t, 11, h);
        ctx.fillStyle = p[2];
        for (let z = 3; z < t; z += 5)
          if (random() > 0.4) ctx.fillRect(x + 2, y - t + z, 2, 2);
      }
    }
  }
}
export function terrain(c) {
  const ctx = c.getContext("2d");
  c.width = 1400;
  c.height = 860;
  ctx.scale(2, 2);
  const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
  let last = -100;
  function frame(t) {
    if (!c.isConnected) return;
    if (!reduced) requestAnimationFrame(frame);
    if (t - last < 48) return;
    last = t;
    ctx.clearRect(0, 0, 700, 430);
    let prev = [];
    for (let j = 0; j < 88; j++) {
      let line = [];
      for (let i = 0; i <= 126; i++) {
        let x = i * 6 - 42 + j * 0.85,
          y = j * 4.15 + 86;
        let peak = (a, b, d, e) =>
          Math.exp(-(((x - a) / d) ** 2 + ((j - b) / e) ** 2));
        let z =
          191 * peak(385, 37, 97, 21) +
          89 * peak(530, 49, 100, 17) +
          93 * peak(219, 52, 96, 16) +
          49 * peak(650, 30, 73, 18);
        z *=
          1 +
          0.09 * Math.sin(x * 0.043 + j * 0.11 + t * 0.00043) +
          0.045 * Math.cos(x * 0.09 - j * 0.16) +
          0.034 * Math.sin(x * 0.143 + j * 0.45);
        line.push([x, y - z + 10 * Math.sin(x / 48 + j * 0.09 + t * 0.0004)]);
      }
      ctx.beginPath();
      line.forEach(([x, y]) => ctx.lineTo(x, y));
      ctx.lineTo(800, 500);
      ctx.lineTo(-100, 500);
      ctx.fillStyle = "#101610";
      ctx.fill();
      ctx.beginPath();
      line.forEach(([x, y]) => ctx.lineTo(x, y));
      ctx.strokeStyle =
        "rgba(186,252,106," +
        (0.22 + 0.67 * Math.exp(-(((j - 42) / 24) ** 2))) +
        ")";
      ctx.lineWidth = 0.85;
      ctx.stroke();
      if (prev.length) {
        ctx.beginPath();
        line.forEach(([x, y], i) => {
          ctx.moveTo(x, y);
          ctx.lineTo(...prev[i]);
        });
        ctx.globalAlpha = 0.48;
        ctx.stroke();
        ctx.globalAlpha = 1;
      }
      prev = line;
    }
  }
  frame(0);
}
