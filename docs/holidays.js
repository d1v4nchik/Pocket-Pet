// The holiday versions of the website. Each one shows up and goes away on its own days, the same days as in the app
// (Seasons.swift), and the normal website comes back by itself. index.html paints with whatever is in `Holiday.today`.
// To look at one on any day, add its name to the address: ?holiday=halloween (or ?holiday=none).
const Holiday = (() => {
  // ---- the days ----
  // Lunar New Year and Holi from 2026 on, as month * 100 + day
  const LUNAR = [217, 206, 126, 213, 203, 123, 211, 131, 219, 208, 128, 215, 204, 124, 212, 201, 122, 210, 130, 217, 206, 126, 214, 202, 123];
  const HOLI = [304, 322, 311, 301, 320, 309];
  const listed = (list, year) => { const d = list[year - 2026]; return d && [Math.floor(d / 100), d % 100]; };
  function easter(year) {                               // Easter Sunday, by the Gregorian rule
    const f = Math.floor, a = year % 19, b = f(year / 100), c = year % 100;
    const h = (19 * a + b - f(b / 4) - f((b - f((b + 8) / 25) + 1) / 3) + 15) % 30;
    const l = (32 + 2 * (b % 4) + 2 * f(c / 4) - h - c % 4) % 7;
    const n = h + l - 7 * f((a + 11 * h + 22 * l) / 451) + 114;
    return [f(n / 31), n % 31 + 1];
  }
  function hanukkah(year) {                             // the 25th of Kislev
    const hebrew = new Intl.DateTimeFormat('en-u-ca-hebrew', { month: 'long', day: 'numeric' });
    for (let n = 0; n < 45; n++) {
      const d = new Date(year, 10, 20 + n, 12), text = hebrew.format(d);
      if (text.includes('Kislev') && /\b25\b/.test(text)) return [d.getMonth() + 1, d.getDate()];
    }
  }
  // the first and last day of the one that starts in `year`; a day can run over the end of its month
  const around = (day, from, to) => day && [[day[0], day[1] + from], [day[0], day[1] + to]];
  const DAYS = {
    newYear: () => [[12, 31], [12, 32]],
    lunarNewYear: y => around(listed(LUNAR, y), -1, 6),
    valentines: () => [[2, 10], [2, 14]],
    stPatricks: () => [[3, 15], [3, 17]],
    holi: y => around(listed(HOLI, y), -1, 0),
    easter: y => around(easter(y), -2, 1),
    halloween: () => [[10, 24], [10, 31]],
    hanukkah: y => around(hanukkah(y), -1, 7),
    christmas: () => [[12, 18], [12, 26]],
  };
  function on(date) {                                   // earlier ones in DAYS go first when two meet
    const day = new Date(date.getFullYear(), date.getMonth(), date.getDate()), year = day.getFullYear();
    return Object.keys(DAYS).find(name => [year - 1, year].some(y => {
      const days = DAYS[name](y);
      return days && day >= new Date(y, days[0][0] - 1, days[0][1]) && day <= new Date(y, days[1][0] - 1, days[1][1]);
    }));
  }

  // ---- brushes: R(color, x, y, width, height) paints one block ----
  const stamp = (R, x, y, rows, inks) => rows.forEach((row, j) => [...row].forEach((c, i) => { if (inks[c]) R(inks[c], x + i, y + j); }));
  function disc(R, cx, cy, r, color) {
    for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
      if (Math.hypot(x, y) > r + .25) continue;
      const c = typeof color === 'function' ? color(x, y) : color;
      if (c) R(c, cx + x, cy + y);
    }
  }
  // a round tree crown: light on top, darker underneath
  function crown(R, balls, [color, light, dark]) {
    const inside = (x, y) => balls.some(([a, b, r]) => Math.hypot(x - a, y - b) <= r + .25);
    for (const [a, b, r] of balls) for (let y = b - r; y <= b + r; y++) for (let x = a - r; x <= a + r; x++) {
      if (inside(x, y)) R(!inside(x, y + 2) ? dark : !inside(x - 1, y - 2) ? light : color, x, y);
    }
  }
  const sag = (x, every, top, dip) => Math.round(top + dip * Math.sin(Math.PI * (x % every) / every));
  const string = (R, w, every, top, dip, color) => { for (let x = 0; x < w; x++) R(color, x, sag(x, every, top, dip)); };
  // something soft lying along the top edge: snow, or colored powder
  function eave(R, w, tone) {
    const low = x => Math.round(6 + 2 * Math.sin(x / 9) + 1.6 * Math.sin(x / 4 + 2) + Math.sin(x / 23));
    for (let x = 0; x < w; x++) {
      const [color, shade, edge] = tone(x), y = low(x);
      R(color, x, 0, 1, y - 1); R(shade, x, y - 1); R(edge, x, y);
    }
    return low;
  }
  const HEART = ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...'];
  const heart = (R, x, y, color, light) => { stamp(R, x, y, HEART, { '#': color }); R(light, x + 1, y + 1, 2, 1); R(light, x + 1, y + 2); };
  const BLOSSOM = ['..ppp..', '..ppp..', 'ppdpdpp', 'pppyppp', '.dpypd.', 'ppp.ppp', '.pp.pp.'];
  const trunk = (R, x, y, h, color) => R(color, x, y - h, 3, h);

  // ---- plants: like the trees on the normal desktop, standing at x, y ----
  function pine(R, x, y, h, lights) {
    R('#6e5246', x - 1, y - 3, 3, 3);
    for (let k = 0; k < h; k++) {                       // k counts rows from the tip, five to a layer of branches
      const tier = k % 5, half = Math.max(0, Math.round(k * .34 + (tier - 1.5) * .7)), row = y - 3 - h + k;
      R('#4d8f80', x - half, row, half * 2 + 1); R('#3a7369', x + Math.ceil(half * .3), row, half - Math.ceil(half * .3) + 1);
      if (k < 2) R('#fff', x - half, row, half * 2 + 1);
      else if (tier === 0) R('#fff', x - half, row, half + 1);
      if (lights && tier === 3) for (let i = -half + 2 + k % 2; i < half; i += 5) R(lights[(k + i + 60) % lights.length], x + i, row, 2, 2);
    }
  }
  const roundTree = (colors, bark) => (R, x, y) => { trunk(R, x - 1, y, 14, bark); crown(R, [[x, y - 21, 8], [x - 6, y - 16, 5], [x + 6, y - 16, 5]], colors); };
  function bareTree(R, x, y) {
    const c = '#4a3358';
    R(c, x - 1, y - 24, 3, 24); R(c, x - 2, y - 2, 5, 2);
    for (let i = 0; i < 8; i++) { R(c, x - 2 - i, y - 15 - i, 2, 2); R(c, x + 2 + i, y - 19 - i, 2, 2); }
    for (let i = 0; i < 5; i++) { R(c, x - 6 - i, y - 18, 1, 2); R(c, x - i, y - 24 - i, 2, 2); R(c, x + 6 + i, y - 23, 1, 2); }
  }
  function heartTree(R, x, y, r) {
    trunk(R, x - 1, y, r + 6, '#8f5850');
    const inside = (p, q) => { const X = p / r, Y = -q / r; return (X * X + Y * Y - 1) ** 3 - X * X * Y ** 3 <= 0; };
    for (let q = -r * 2; q < r * 2; q++) for (let p = -r * 2; p < r * 2; p++) {
      if (inside(p, q)) R(!inside(p + 2, q + 2) ? '#dd4a78' : !inside(p - 2, q - 2) ? '#ff9dba' : '#f56b93', x + p, y - r * 2 - 3 + q);
    }
  }
  function present(R, x, y, w, h, color, ribbon) {
    R(color, x, y - h, w, h); R('rgba(40, 20, 40, .18)', x, y - h + 3, w, 1); R(ribbon, x + (w >> 1) - 1, y - h, 2, h);
    R(ribbon, x + (w >> 1) - 4, y - h - 2, 3, 2); R(ribbon, x + (w >> 1) + 1, y - h - 2, 3, 2);
  }

  // ---- the holidays ----
  // sky (five bands, top to bottom), hills [far, near, rim], ground [color, rim], specks (what lies in the grass),
  // page: the site's own colors; menu: the look the app's menu wears that day, only where the app has one.
  // top(R, w, hangs) hangs things from the top edge, back(R, w, y) stands behind the hills, plant(R, x, y) replaces the
  // trees and scene(R, x, y) is the one big thing on the ground.
  const EGGS = [['#ff9fc0', '#ffd3e1'], ['#8fd0f5', '#d0edff'], ['#ffd86b', '#fff0b8'], ['#a8e08a', '#d9f5c8'], ['#c0a4f5', '#e4d6ff']];
  const LOOKS = {
    christmas: {
      hello: 'Merry Christmas',
      sky: ['#a9cbe8', '#b7d5ed', '#c6dff1', '#d6e9f5', '#e6f2f9'], clouds: ['#fff', '#e2eef7'],
      hills: ['#c9dff2', '#dcebf8', '#fff'], ground: ['#eef6fc', '#fff'], specks: ['#cfe1f1', '#dbe9f6'],
      page: { pink: '#c0323a', 'pink-d': '#9f252d', paper: '#eef4f9', select: '#dcebf8', dock: '#e4eff8', hill: '#dcebf8', 'far-hill': '#c9dff2' },
      menu: { sky: '#dcebf9, #eef6fd 55%, #e3eefa', ink: '#1b2a41', dim: '#55677f', ac: '#2f7fd0', tint: 'rgba(255, 255, 255, .7)' },
      top(R, w) {
        const low = eave(R, w, () => ['#fff', '#dcebf8', '#a9c8e6']);
        for (let x = 5, i = 0; x < w - 4; x += 7 + i * 5 % 11, i++) { const n = 3 + i * 7 % 6; R('#c4e2f7', x, low(x), 1, n); R('#93bfe4', x, low(x) + n); R('#93bfe4', x + 1, low(x), 1, n >> 1); }
      },
      plant: (R, x, y) => pine(R, x, y, 28),
      scene(R, x, y) {
        pine(R, x, y, 44, ['#ffd45e', '#e8505b', '#fff', '#5fb0ee']);
        stamp(R, x - 4, y - 53, ['....y....', '...yyy...', 'yyyywyyyy', '.yywwwyy.', '..yyyyy..', '.yyy.yyy.', '.y.....y.'], { y: '#f7bd35', w: '#fff0b0' });
        present(R, x - 25, y, 13, 9, '#d8434b', '#ffe08a'); present(R, x + 13, y, 11, 12, '#3f83cc', '#fff'); present(R, x + 26, y, 9, 7, '#3f9a68', '#ffd9dd');
      },
      menuScene(R, x, y) { pine(R, x - 13, y, 13); pine(R, x, y, 18); pine(R, x + 14, y, 12); },
    },
    newYear: {
      hello: 'Happy New Year',
      sky: ['#1f1b4a', '#28235a', '#322b69', '#3f3479', '#4f3f89'], stars: ['#fff3c4', '#cfc6ff'],
      hills: ['#6a589f', '#7c69b0', '#8f7dc0'], ground: ['#6b5a9c', '#8f7dc0'], specks: ['#ffd15c', '#ff86ad', '#7fd4ee'],
      page: { pink: '#8f5d08', 'pink-d': '#744a04', paper: '#f7f1e6', select: '#f5e6c4', dock: '#ece7f7', hill: '#b9aadb', 'far-hill': '#d8cfec' },
      menu: { sky: '#fff8e6, #fdf1d8 58%, #f7e2c6', ink: '#3a2a4d', dim: '#75637a', ac: '#9c680c', tint: 'rgba(255, 255, 255, .72)', hills: ['#ecd3b4', '#c9a59b', '#b8918c'] },
      top(R, w, hangs) {
        for (let x = 0; x < w; x++) R(['#f3c14b', '#ffe39a', '#d99c2b'][x % 3], x, 0, 1, 5 + x * 7 % 4);
        R('#fff0b8', 0, 0, w, 1);
        hangs.forEach((x, i) => {
          const y = i % 2 ? 15 : 12;
          R('#e6ae3c', x, 5, 1, y - 5);
          if (i % 2) stamp(R, x - 3, y, ['...y...', '..yyy..', 'yyyyyyy', '.yyyyy.', '.yy.yy.'], { y: '#ffd15c' });
          else { disc(R, x, y + 3, 3, i % 4 ? '#58b4e6' : '#f0609a'); R('#fff', x - 1, y + 1); }
        });
      },
      back(R, w, y, menu) {
        const [far, near, lit] = menu ? ['#ecd3b4', '#c9a59b', '#fff0cf'] : ['#38306e', '#2a2458', '#ffd877'];
        for (let x = 0, i = 0; x < w; i++) { const b = 9 + i * 5 % 9, h = (menu ? 9 : 34) + i * 13 % (menu ? 9 : 23); R(far, x, y - h - (menu ? 4 : 8), b + 2, h + 60); x += b; }
        for (let x = -3, i = 0; x < w; i++) {
          const b = 11 + i * 7 % 8, h = (menu ? 7 : 24) + i * 11 % (menu ? 8 : 21);
          R(near, x, y - h, b, h + 60);
          for (let r = 3; r < h - 2; r += 5) for (let c = 2; c < b - 2; c += 4) if ((i * 3 + r * 7 + c * 5) % 4 < 2) R(lit, x + c, y - h + r, 2, 2);
          x += b;
        }
      },
      scene(R, x, y, small) {
        const year = String(new Date().getFullYear() + (new Date().getMonth() > 5 ? 1 : 0)), k = 2;
        const DIGITS = ['####.##.##.####', '.#.##..#..#.###', '###..#####..###', '###..####..####', '#.##.####..#..#', '####..###..####', '####..####.####', '###..#..#..#..#', '####.#####.####', '####.####..####'];
        const wide = 15 * k + 2, left = x - Math.round(wide / 2) - (small ? 44 : 0), top = y - (small ? 27 : 30);
        [...year].forEach((n, i) => {
          R('#7a5a3a', left + i * 4 * k + k, top + 5 * k, 1, y - top - 5 * k);
          [...DIGITS[n]].forEach((c, j) => { if (c === '#') R(j < 6 ? '#ffe08a' : '#f3b93c', left + i * 4 * k + (j % 3) * k, top + Math.floor(j / 3) * k, k, k); });
        });
        const burst = (cx, cy, r, color, light) => {
          for (let a = 0; a < 12; a++) for (let d = 3; d <= r; d += 2) R(d > r - 3 ? light : color, cx + Math.cos(a * Math.PI / 6) * d, cy + Math.sin(a * Math.PI / 6) * d);
          R('#fff', cx - 1, cy); R('#fff', cx + 1, cy); R('#fff', cx, cy - 1); R('#fff', cx, cy + 1);
        };
        if (small) { burst(x - 4, y - 24, 6, '#f0609a', '#f7a8c6'); burst(x + 14, y - 28, 9, '#e6ae3c', '#f3c76a'); }
        else { burst(x - 52, y - 66, 12, '#ff86ad', '#ffd0df'); burst(x + 44, y - 58, 15, '#ffd15c', '#fff0b8'); }
      },
    },
    lunarNewYear: {
      hello: 'Happy Lunar New Year',
      sky: ['#ffe3c4', '#ffe9d0', '#ffeeda', '#fff2e2', '#fff6ea'], clouds: ['#fffaf2', '#ffdcc0'],
      hills: ['#ffd3b8', '#f9b99b', '#f2a586'], ground: ['#e98d72', '#f6ad92'], specks: ['#ffe0c8', '#ffd873', '#ffc2b0'],
      page: { pink: '#c4262a', 'pink-d': '#a11b20', paper: '#fdf3e7', select: '#fbdcd0', dock: '#fde9dc', hill: '#f9b99b', 'far-hill': '#ffd3b8' },
      menu: { sky: '#fff3e2, #ffeada 58%, #ffd9c4', ink: '#4a1519', dim: '#8f5b55', room: '124px', ac: '#cf2b2b', tint: 'rgba(255, 255, 255, .7)' },
      top(R, w, hangs) {
        R('#d5403b', 0, 0, w, 4); R('#b22c2c', 0, 3, w, 1); R('#f3c04b', 0, 4, w, 1);
        const lantern = ['....g....', '...ggg...', '..rRrrr..', '.rRrrdrr.', 'rRrrrdrrr', 'rRrrrdrrr', 'rRrrrdrrr', '.rRrrdrr.', '..rRrrr..', '...ggg...', '....g....', '....g....', '...g.g...'];
        hangs.forEach((x, i) => { const y = i % 2 ? 11 : 7; R('#f3c04b', x, 5, 1, y - 5); stamp(R, x - 4, y, lantern, { g: '#e9b038', r: '#d92f2c', R: '#ff8068', d: '#b01f24' }); });
      },
      plant: roundTree(['#ffb3c0', '#ffd3da', '#f08a9f'], '#8a5a4e'),
      scene(R, x, y) {                                  // a gate with a tiled roof, four posts and two lanterns
        const [red, light, dark] = ['#dc4a42', '#f07a6a', '#b03330'], tiles = ['#3f8f88', '#6bb8ac', '#2b6e6c'], gold = '#f3c04b';
        const roof = (cx, top, half, h) => {
          for (let j = 0; j < h; j++) { const r = Math.round(half * (.62 + .38 * j / (h - 1))); for (let i = -r; i <= r; i++) R(j === 0 ? tiles[1] : j === h - 1 || (i + 99) % 3 === 0 ? tiles[2] : tiles[0], cx + i, top + j); }
          for (const s of [-1, 1]) { [[1, -1], [2, -2], [2, -3], [1, 0]].forEach(([a, b]) => R(tiles[1], cx + s * (half + a), top + h - 1 + b)); R(gold, cx + s * (half + 3), top + h - 5); }
        };
        for (const [px, h] of [[-29, 23], [-13, 33], [10, 33], [26, 23]]) { R(red, x + px, y - h, 4, h); R(light, x + px, y - h, 1, h); R(dark, x + px + 3, y - h, 1, h); R('#cfc3c2', x + px - 1, y - 3, 6, 3); }
        R(red, x - 31, y - 23, 63, 3); R(light, x - 31, y - 23, 63, 1); R(red, x - 15, y - 33, 31, 9); R(light, x - 15, y - 33, 31, 1);
        R(gold, x - 6, y - 32, 13, 7); R(dark, x - 5, y - 31, 11, 5); R(gold, x - 3, y - 29, 7, 1);
        roof(x - 23, y - 29, 9, 6); roof(x + 23, y - 29, 9, 6); roof(x, y - 40, 20, 7); roof(x, y - 45, 10, 4);
        for (const s of [-5, 5]) stamp(R, x + s - 3, y - 20, ['...g...', '..ggg..', '.rRrrd.', 'rRrrrrd', 'rRrrrrd', '.rRrrd.', '..ggg..', '...g...'], { g: gold, r: '#e8413a', R: '#ff8a72', d: '#b8282a' });
      },
    },
    valentines: {
      hello: "Happy Valentine's Day",
      sky: ['#ffcfdf', '#ffd8e5', '#ffe1eb', '#ffeaf1', '#fff2f6'], clouds: ['#fff', '#ffdfe9'],
      hills: ['#ffc6d8', '#ffafc8', '#f798b6'], ground: ['#ee86a8', '#ffa9c3'], specks: ['#ffd9e5', '#fff', '#d94f7e'],
      page: { paper: '#fdf1f4', select: '#fbdde8', dock: '#fde6ee', hill: '#ffafc8', 'far-hill': '#ffcfde' },
      menu: { sky: '#ffeef4, #fff5f8 55%, #ffd9e6', ink: '#4d1830', dim: '#8c5a70', room: '124px', ac: '#dc3d74', tint: 'rgba(255, 255, 255, .72)' },
      top(R, w, hangs) {
        for (let x = 0; x < w; x++) { const u = x % 12 - 5.5, h = Math.round(2 + Math.sqrt(Math.max(0, 36 - u * u)) * .7); R('#fff', x, 0, 1, h); R('#ffe3ec', x, h - 1); R('#f5a8c1', x, h); }
        for (let x = 5; x < w; x += 12) R('#f5a8c1', x, 3, 2, 1);
        hangs.forEach((x, i) => { const y = i % 2 ? 16 : 12; R('#f5a8c1', x, 6, 1, y - 5); heart(R, x - 3, y, i % 2 ? '#ff8fb4' : '#f0507f', '#ffd2df'); });
      },
      plant: (R, x, y) => heartTree(R, x, y, 8),
      scene(R, x, y) {
        heartTree(R, x, y, 13);
        R('#e88aab', x - 34, y - 12, 19, 12); R('#fff', x - 33, y - 11, 17, 10);
        for (let i = 0; i < 9; i++) { R('#e88aab', x - 33 + i, y - 11 + (i >> 1)); R('#e88aab', x - 17 - i, y - 11 + (i >> 1)); }
        stamp(R, x - 27, y - 8, ['.#.#.', '#####', '.###.', '..#..'], { '#': '#e23b52' });
      },
    },
    stPatricks: {
      hello: "Happy St. Patrick's Day",
      sky: ['#b9e6d0', '#c6ecd6', '#d3f1dd', '#e0f6e6', '#ecfaee'], clouds: ['#fff', '#e0f3e8'],
      hills: ['#a8dca6', '#84cc8a', '#6fbc78'], ground: ['#56a866', '#7cc983'], specks: ['#a5e3a0', '#8ad58c', '#ffe48a'],
      page: { pink: '#1f7a43', 'pink-d': '#176235', paper: '#f1f6ea', select: '#d5efd4', dock: '#e2f3df', hill: '#84cc8a', 'far-hill': '#b9e2b5' },
      top(R, w) {
        string(R, w, 53, 1, 5, '#4f9f5e'); string(R, w, 53, 2, 5, '#4f9f5e');
        for (let x = 2; x < w; x += 15) stamp(R, x, sag(x + 3, 53, 1, 5) - 1, ['.aa.aa.', 'aabaaba', 'aaaaaaa', '.aaaaa.', 'aaaaaaa', 'aabcaba', '.aacaa.'], { a: '#48ab60', b: '#8bdb99', c: '#357f49' });
      },
      plant: roundTree(['#4f9f63', '#7cc48a', '#3a8250'], '#6b5240'),
      scene(R, x, y) {                                  // a rainbow that ends in a pot of gold
        const bands = ['#f58a86', '#fbbb7c', '#fbe58a', '#8ad592', '#86bff0', '#b49fe8'];
        for (let q = -46; q <= 0; q++) for (let p = -46; p <= 46; p++) { const k = Math.floor((45.6 - Math.hypot(p, q)) / 3); if (k >= 0 && k < 6) R(bands[k], x + p, y + q); }
        const px = x - 38;
        for (let i = 0; i < 12; i++) { const m = Math.round(9 - Math.abs(i - 4) * .6); R('#3a3548', px - m, y - 1 - i, m * 2 + 1); R('#5a5468', px - m, y - 1 - i, 4); }
        R('#5a5468', px - 9, y - 13, 19, 2);
        for (let i = -7; i <= 7; i++) { const h = Math.round(4 - Math.abs(i) / 2.2); if (h > 0) R((i + 8) % 3 ? '#ffcf45' : '#ffe48a', px + i, y - 13 - h, 1, h); }
      },
    },
    holi: {
      hello: 'Happy Holi',
      sky: ['#d9ecfb', '#e6effb', '#f3eefa', '#fdeef5', '#fff3ec'], clouds: ['#fff', '#f3e2f0'],
      hills: ['#fbd3e6', '#ffb9d6', '#ff9cc3'], ground: ['#f590bb', '#ffc4db'], specks: ['#ffd483', '#93d5f2', '#c9a4f0', '#fff'],
      page: { pink: '#c4236f', 'pink-d': '#a0195a', paper: '#fcf4f8', select: '#fbdcea', dock: '#fde6f1', hill: '#ffb9d6', 'far-hill': '#fbdcea' },
      menu: { sky: '#ffffff, #fffafc 60%, #fff6ec', ink: '#3a2247', dim: '#7d6a88', ac: '#d92c80', tint: '#f4ecf8' },
      top: (R, w) => { eave(R, w, x => [['#ff9cc3', '#f17dab', '#dc5f94'], ['#ffd483', '#f3b957', '#dc9b35'], ['#93d5f2', '#6bbbe0', '#489fc9']][Math.floor(x / 53) % 3]); },
      plant: roundTree(['#7cc48a', '#a5dcaa', '#5aa870'], '#8a5e52'),
      scene(R, x, y, small) {                           // three piles of colored powder
        const k = small ? 1 : 2.2;
        for (const [at, tall, c, light, dark] of [[-15, 13, '#ffd483', '#ffe9bb', '#f3b957'], [14, 12, '#93d5f2', '#c4eafa', '#6bbbe0'], [0, 17, '#f97fb0', '#ffb3d1', '#e0609a']]) {
          for (let j = 0; j < tall * k; j++) { const half = tall * k * .8 * (1 - j / (tall * k)) ** .8; for (let i = -Math.round(half); i <= half; i++) R(i > half * .5 ? dark : i < -half * .55 ? light : c, x + at * k + i, y - 1 - j); }
        }
      },
    },
    easter: {
      hello: 'Happy Easter',
      sky: ['#cfdcfa', '#dae1fb', '#e6e7fc', '#f1edfb', '#faf3f8'], clouds: ['#fff', '#e8e6f7'],
      hills: ['#c4e8b6', '#a5dc98', '#8dce84'], ground: ['#79c078', '#a3dc98'], specks: ['#fff', '#ffc4d8', '#ffe28a', '#cdb8f7'],
      page: { pink: '#7350bf', 'pink-d': '#5d3fa1', paper: '#f7f4fb', select: '#e6dcf9', dock: '#ece8fa', hill: '#a5dc98', 'far-hill': '#cdebc2' },
      top(R, w) {
        string(R, w, 53, 1, 5, '#b9a6e4');
        for (let x = 3, i = 0; x < w; x += 13, i++) for (let k = 0; k < 9; k++) R(EGGS[i % 5][k < 2 ? 1 : 0], x + (k >> 1), sag(x + 4, 53, 1, 5) + 1 + k, 9 - (k >> 1) * 2);
      },
      plant: roundTree(['#ffc0d1', '#ffdfe8', '#f598b2'], '#8a5e52'),
      scene(R, x, y) {
        const egg = (cx, base, i, r) => {
          const [c, light] = EGGS[i], band = EGGS[(i + 2) % 5][0];
          for (let j = -r * 1.4; j <= r * 1.1; j++) {
            const m = Math.round(r * Math.sqrt(Math.max(0, 1 - (j / (j < 0 ? r * 1.45 : r * 1.2)) ** 2)));
            for (let p = -m; p <= m; p++) R(j >= -2 && j <= 2 ? ((p + Math.round(j) + 40) % 5 < 2 ? '#fff' : band) : p < -m + 4 && j < 2 ? light : c, cx + p, base - r * 1.1 + j);
          }
        };
        egg(x - 22, y, 4, 12); egg(x + 23, y, 2, 12); egg(x, y, 0, 16);
        for (let i = -38; i <= 38; i++) R(i % 2 ? '#79c078' : '#8dce84', x + i, y - 2 - (i * i * 7 + 90) % 4, 1, 6);
      },
    },
    halloween: {
      hello: 'Happy Halloween',
      sky: ['#5b4488', '#775397', '#a0669b', '#cf8291', '#f0a982'],
      hills: ['#8d5f92', '#79528a', '#6a467d'], ground: ['#5a3b70', '#7d5794'], specks: ['#f0a04a', '#7d5794', '#8d67a5'],
      page: { pink: '#b84a08', 'pink-d': '#973b04', paper: '#f7f0ec', select: '#f9dfca', dock: '#f1e6f2', hill: '#a884ba', 'far-hill': '#d8c0dc' },
      moon: '#ffe9b4',
      top(R, w) {
        for (const [ox, s] of [[0, 1], [w - 1, -1]]) {  // a web in each corner: threads, and the rings between them
          const ends = [0, 1, 2, 3, 4].map(i => [Math.cos(i * Math.PI / 8), Math.sin(i * Math.PI / 8)]);
          const line = (a, b, c, d, color) => { const n = Math.max(Math.abs(c - a), Math.abs(d - b), 1); for (let i = 0; i <= n; i++) R(color, ox + s * Math.round(a + (c - a) * i / n), b + (d - b) * i / n); };
          for (const r of [9, 17, 25]) for (let i = 0; i < 4; i++) { const [a, b] = ends[i], [c, d] = ends[i + 1], mx = (a + c) / 2 * r * .86, my = (b + d) / 2 * r * .86; line(a * r, b * r, mx, my, '#bfa9d6'); line(mx, my, c * r, d * r, '#bfa9d6'); }
          for (const [a, b] of ends) line(0, 0, a * 29, b * 29, '#d9c9ea');
        }
        const bat = ['..a.......a..', '.aa..a.a..aa.', 'aaaa.aaa.aaaa', 'aaaaaaaaaaaaa', 'a.aaaaaaaaa.a', '...a.aaa.a...', '......a......'];
        for (const [x, y] of [[.3, 9], [.54, 24], [.72, 13]]) stamp(R, Math.round(x * w), y, bat, { a: '#3d2a5e' });
      },
      plant: bareTree,
      scene(R, x, y) {
        const c = '#3f2a55', lit = '#ffc85e';
        R(c, x - 13, y - 24, 27, 24); for (let i = 0; i < 13; i++) R(c, x - 16 + i, y - 24 - i, 33 - i * 2);
        R(c, x + 6, y - 42, 5, 14); R(c, x + 5, y - 43, 7, 2);
        R(c, x + 14, y - 16, 13, 16); for (let i = 0; i < 6; i++) R(c, x + 13, y - 16 - i, 16 - i * 2);
        for (const [a, b, h] of [[-8, 19, 6], [4, 19, 6], [18, 11, 5], [-2, 31, 4]]) { R(lit, x + a, y - b, 5, h); R(c, x + a + 2, y - b, 1, h); }
        R('#6a467d', x - 3, y - 10, 7, 10); R(lit, x + 2, y - 5);
        const pumpkin = (px, py) => stamp(R, px, py - 11, ['......s......', '.....ss......', '..OoodooodoO.', '.OoodoooodooO', 'Oookodoodokoo', 'ookkkooookkko', 'oodoookkooodo', 'okkoooooookko', 'oodkkokkokkdo', '.oodkkkkkkdo.', '..oodoodooo..'], { s: '#5f8a3a', o: '#ee7d1c', O: '#ffab4d', d: '#cf6410', k: '#ffe27a' });
        pumpkin(x - 31, y); pumpkin(x + 32, y);
      },
    },
    hanukkah: {
      hello: 'Happy Hanukkah',
      sky: ['#1b3270', '#24407f', '#2f5091', '#4064a3', '#567ab5'], stars: ['#fff0b4', '#bcd0fb'],
      hills: ['#7b9bcf', '#9ab5df', '#c3d5f0'], ground: ['#dbe6f8', '#fff'], specks: ['#b9cdec', '#c9d9f2'],
      page: { pink: '#2557bd', 'pink-d': '#1c4599', paper: '#eff4fc', select: '#dbe7fb', dock: '#e4edfb', hill: '#c4d4f3', 'far-hill': '#dfe9fa' },
      menu: { sky: '#e6eefc, #f5f8ff 55%, #d5e2f8', ink: '#1a2b57', dim: '#5b6d99', room: '124px', ac: '#2557bd', tint: 'rgba(255, 255, 255, .72)' },
      top(R, w, hangs) {
        string(R, w, 53, 1, 6, '#8fa8dc');
        for (let x = 1; x < w; x += 6) if (x % 53 > 4 && x % 53 < 50) { const y = sag(x, 53, 1, 6); R('#ffd46b', x - 1, y + 1, 3, 2); R('#e6ae3c', x, y + 3); }
        hangs.forEach((x, i) => {                       // a six-pointed star: two triangles
          const y = i % 2 ? 16 : 14, c = i % 2 ? '#6f9af0' : '#ffd46b';
          R('#8fa8dc', x, sag(x, 53, 1, 6), 1, y - 5 - sag(x, 53, 1, 6));
          for (let t = 0; t <= 7; t++) { const half = Math.round(t * 4 / 7); for (const s of [-half, half]) { R(c, x + s, y - 5 + t); R(c, x + s, y + 5 - t); } }
          R(c, x - 4, y + 2, 9); R(c, x - 4, y - 2, 9);
        });
      },
      plant: (R, x, y) => pine(R, x, y, 28),
      scene(R, x, y) {
        const [gold, light, dark] = ['#e6ae3c', '#ffdf8c', '#a8741a'], top = y - 26;
        R(dark, x - 11, y - 2, 23, 2); R(gold, x - 8, y - 4, 17, 2); R(light, x - 8, y - 4, 8, 1);
        R(gold, x - 1, top - 4, 3, 24); R(light, x - 1, top - 4, 1, 24);
        for (let k = 1; k <= 4; k++) for (let a = 0; a <= 180; a++) { const px = x + Math.round(Math.cos(a * Math.PI / 180) * k * 7), py = Math.round(top + Math.sin(a * Math.PI / 180) * k * 4); R(px < x ? light : gold, px, py); R(dark, px, py + 1); }
        for (let k = -4; k <= 4; k++) {
          const cx = x + k * 7, cy = k ? top : top - 5;
          R(light, cx - 2, cy, 5, 1); R(k % 2 ? '#6a97ea' : '#fff', cx - 1, cy - 7, 3, 7); R(k % 2 ? '#4a78cf' : '#c3d0ee', cx + 1, cy - 7, 1, 7);
          stamp(R, cx - 1, cy - 11, ['.o.', 'oyo', 'oyo', '.o.'], { o: '#ff9a2e', y: '#ffe27a' });
        }
        stamp(R, x - 46, y - 13, ['.....k.....', '.....k.....', '.....k.....', '.bbbbbbbbb.', '.bBBBBBBBb.', '.bBBwwwBBb.', '.bBBBBwBBb.', '.bBBwBwBBb.', '.bBBwBwBBb.', '.bBBBBBBBb.', '..bbbbbbb..', '...bbbbb...', '.....b.....'], { k: dark, b: '#3f73d8', B: '#6f9af0', w: '#fff' });
      },
    },
  };

  const asked = new URLSearchParams(location.search).get('holiday');
  const name = asked ?? on(new Date()), today = Object.hasOwn(LOOKS, name) ? LOOKS[name] : null;
  if (today) {
    const root = document.documentElement;
    root.dataset.holiday = name;
    for (const [k, v] of Object.entries(today.page)) root.style.setProperty('--' + k, v);
    for (const [k, v] of Object.entries(today.menu ?? {})) if (typeof v === 'string') root.style.setProperty('--menu-' + k, v);
  }
  return { name: today && name, today, on, disc };
})();
