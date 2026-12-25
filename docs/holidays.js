// The holiday versions of the website. Each one shows up and goes away on its own days, the same days as in the app
// (Seasons.swift), and the normal website comes back by itself. index.html paints with whatever is in `Holiday.today`.
// To look at one on any day, add its name to the address: ?holiday=halloween (or ?holiday=none).
const Holiday = (() => {
  // ---- the days ----
  // the ones that follow the moon, from 2026 on, as month * 100 + day
  const LUNAR = [217, 206, 126, 213, 203, 123, 211, 131, 219, 208, 128, 215, 204, 124, 212, 201, 122, 210, 130, 217, 206, 126, 214, 202, 123];
  const HOLI = [304, 322, 311, 301, 320, 309];
  const MID_AUTUMN = [925, 915, 1003, 922, 912, 1001, 919, 908, 927, 916, 1004, 924, 913, 1002, 920];
  const DIWALI = [1108, 1029, 1017, 1105, 1026, 1114, 1102, 1022, 1110, 1030, 1019, 1107, 1027, 1017, 1104, 1025, 1112, 1101];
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
  function eids(year) {                                 // Eid al-Fitr and Eid al-Adha; the sighting can move them by a day
    const islamic = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura', { month: 'numeric', day: 'numeric' }), found = [];
    for (let n = 1; n <= 366; n++) {
      const d = new Date(year, 0, n, 12), part = Object.fromEntries(islamic.formatToParts(d).map(p => [p.type, +p.value]));
      if (d.getFullYear() === year && (part.month === 10 && part.day === 1 || part.month === 12 && part.day === 10)) found.push([d.getMonth() + 1, d.getDate()]);
    }
    return found;
  }
  // the first and last day, for each time one starts in `year`; a day can run over the end of its month
  const around = (day, from, to) => day ? [[[day[0], day[1] + from], [day[0], day[1] + to]]] : [];
  const DAYS = {                                        // when two meet, the earlier one here goes first
    newYear: () => around([12, 31], 0, 1),
    eid: y => eids(y).flatMap(day => around(day, 0, 2)),
    lunarNewYear: y => around(listed(LUNAR, y), -1, 6),
    valentines: () => around([2, 14], -4, 0),
    stPatricks: () => around([3, 17], -2, 0),
    holi: y => around(listed(HOLI, y), -1, 0),
    easter: y => around(easter(y), -2, 1),
    tanabata: () => around([7, 7], -2, 0),
    midAutumn: y => around(listed(MID_AUTUMN, y), -1, 1),
    diwali: y => around(listed(DIWALI, y), -1, 1),
    dayOfTheDead: () => around([11, 1], 0, 1),
    halloween: () => around([10, 31], -7, 0),
    hanukkah: y => around(hanukkah(y), -1, 7),
    christmas: () => around([12, 25], -7, 1),
  };
  function on(date) {
    const year = date.getFullYear(), day = new Date(year, date.getMonth(), date.getDate());
    return Object.keys(DAYS).find(name => [year - 1, year].some(y => DAYS[name](y).some(([first, last]) =>
      day >= new Date(y, first[0] - 1, first[1]) && day <= new Date(y, last[0] - 1, last[1]))));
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
  function bamboo(R, x, y, h) {
    for (let j = 0; j < h; j++) { const joint = j % 9 === 8; R(joint ? '#4f9862' : '#a0d8a4', x, y - j); R(joint ? '#4f9862' : '#6cb47c', x + 1, y - j, 2, 1); }
    for (const [s, at] of [[1, h - 3], [-1, h - 9], [1, h - 18]]) for (let i = 0; i < 8; i++) { R('#a0d8a4', x + 1 + s * (i + 1), y - at + i / 2); R('#6cb47c', x + 1 + s * (i + 1), y - at + 1 + i / 2); }
  }
  // a wish: a strip of colored paper on a thread
  function wish(R, x, y, i, from) {
    const paper = ['#ef6b62', '#ffd35c', '#fff', '#a486e8', '#66c48a'][i % 5];
    R('#dfe6ff', x, from, 1, y - from); R(paper, x - 2, y, 5, 12);
    for (const j of [3, 5, 8]) R(i % 5 === 1 || i % 5 === 2 ? '#c08a30' : '#fff', x - 1, y + j, 3, 1);
  }
  function lamp(R, x, y, k) {                           // a clay lamp with a flame
    for (let j = 0; j < 5 * k; j++) { const m = Math.round(8 * k - j * 1.3); R(j ? '#b4532a' : '#f7b65a', x - m, y - Math.round(5 * k) + j, m * 2 + 1); if (j) R('#d8743a', x - m, y - Math.round(5 * k) + j, Math.round(m * .7)); }
    for (let i = -Math.round(4 * k); i <= 4 * k; i += 3) R('#ffe08a', x + i, y - Math.round(2.5 * k));
    const top = y - Math.round(5 * k), h = Math.round(9 * k);
    for (let j = 0; j < h; j++) { const m = Math.sin(Math.PI * Math.min(1, (j + 1) / (h + 1)) ** 1.7) * 2.6 * k; R('#ff9a2e', x - Math.round(m), top - h + j, Math.round(m) * 2 + 1); if (m > 1.4) R('#ffdc5a', x - Math.round(m * .6), top - h + j, Math.round(m * .6) * 2 + 1); if (m > 2 && j > h * .55) R('#fffbe0', x - Math.round(m * .25), top - h + j, Math.round(m * .25) * 2 + 1); }
  }
  function present(R, x, y, w, h, color, ribbon) {
    R(color, x, y - h, w, h); R('rgba(40, 20, 40, .18)', x, y - h + 3, w, 1); R(ribbon, x + (w >> 1) - 1, y - h, 2, h);
    R(ribbon, x + (w >> 1) - 4, y - h - 2, 3, 2); R(ribbon, x + (w >> 1) + 1, y - h - 2, 3, 2);
  }

  function marigold(R, x, y, r, [color, light, dark]) { disc(R, x, y, r, (a, b) => Math.hypot(a, b) < 1 ? dark : (Math.abs(a) + Math.abs(b)) % 2 ? color : light); }
  const ORANGE = ['#ff9a1f', '#ffb83d', '#e87410'], YELLOW = ['#ffd13d', '#ffe47a', '#f0a81c'];
  const flame = (R, x, y) => stamp(R, x - 2, y - 7, ['..o..', '..o..', '.oyo.', 'oyyyo', 'oywyo', '.oyo.', '..k..'], { o: '#ff9a2e', y: '#ffdc5a', w: '#fffbe0', k: '#5a2a1a' });
  function crescent(R, cx, cy, r, color) {
    for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (Math.hypot(x, y) <= r + .3 && Math.hypot(x - r * .5, y + r * .25) > r * .82) R(color, cx + x, cy + y);
  }

  // ---- the holidays ----
  // sky (five bands, top to bottom), hills [far, near, rim], ground [color, rim], specks (what lies in the grass),
  // page: the site's own colors; menu: the look the app's menu wears that day, and art is its row in
  // img/menu-looks.png, the app's own drawings (the others draw theirs here).
  // river(R, w, y) runs across the sky, top(R, w, hangs) hangs things from the top edge, back(R, w, y) stands behind the
  // hills, plant(R, x, y) replaces the trees, scene(R, x, y) is the one big thing on the ground and front(R, w, y) lies
  // in the grass.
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
      menu: { art: 0, sky: '#e9f8e6, #f6fbe8 55%, #d6f0c6', ink: '#163b26', dim: '#557a62', ac: '#1b8543', tint: 'rgba(255, 255, 255, .66)' },
      top(R, w) {
        string(R, w, 53, 1, 5, '#4f9f5e'); string(R, w, 53, 2, 5, '#4f9f5e');
        for (let x = 2; x < w; x += 18) stamp(R, x, sag(x + 4, 53, 1, 5) - 1, ['..aa.aa..', '..abaaa..', '..aaaaa..', '.aa.a.aa.', 'abaacaaaa', 'aaaacaaaa', '.aa.c.aa.', '....c....', '...cc....'], { a: '#48ab60', b: '#8bdb99', c: '#357f49' });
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
      menu: { art: 1, sky: '#f3edff, #fff7fb 52%, #e7f8dc', ink: '#3a2f5c', dim: '#78709a', ac: '#7d5bd6', tint: 'rgba(255, 255, 255, .66)' },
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
      menu: { art: 7, sky: '#e9def6, #f8e4dd 58%, #ffd3a3', ink: '#35204a', dim: '#77607f', ac: '#d9620b', tint: 'rgba(255, 255, 255, .6)' },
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
    eid: {
      hello: 'Eid Mubarak',
      sky: ['#bfe0dc', '#cfe8df', '#dfefe0', '#eef3dd', '#fbf1d6'], clouds: ['#fffdf6', '#e4eee2'],
      hills: ['#c4dfd2', '#a3cdbf', '#8dbcae'], ground: ['#78ab9c', '#a3cdbf'], specks: ['#f3d68a', '#fff', '#c8e4d6'],
      page: { pink: '#13706a', 'pink-d': '#0d5752', paper: '#f7f5ea', select: '#d6ebe4', dock: '#e6f1ea', hill: '#a3cdbf', 'far-hill': '#cfe5da' },
      menu: { art: 2, sky: '#e6f3f1, #f4f3e4 55%, #f9e4b9', ink: '#173b43', dim: '#55767a', ac: '#0f7a74', tint: 'rgba(255, 255, 255, .66)' },
      top(R, w, hangs) {
        for (let x = 0; x < w; x++) { const u = x % 16 - 7.5, h = Math.round(1 + 5 * (1 - Math.abs(u) / 7.5) ** .6); R('#ecca74', x, 0, 1, h); R('#cf9d38', x, h); }
        hangs.forEach((x, i) => {
          R('#cf9d38', x, 5, 1, i % 2 ? 4 : 5);
          if (i % 2) stamp(R, x - 4, 9, ['....g....', '...g.g...', '....g....', '...ggg...', '..ggggg..', '.gyyYyyg.', '.gyYwYyg.', '.gyYwYyg.', '.gyyYyyg.', '..gyyyg..', '...ggg...', '....g....'], { g: '#c08d2c', y: '#ffb84a', Y: '#ffe08a', w: '#fffbe0' });
          else crescent(R, x, 15, 5, '#dba63a');
        });
      },
      plant: roundTree(['#5fa58d', '#8cc5ab', '#478b75'], '#7a5f4a'),
      scene(R, x, y) {                                  // a mosque at sunrise
        const wall = '#f4ead0', shade = '#dccda6', dome = '#3f9a91', light = '#74bfb3', gold = '#d8a53c', door = '#2f7a74';
        const cap = (cx, base, r) => {
          for (let j = 0; j <= r * 1.1; j++) { const m = Math.round((r + .6) * Math.sqrt(1 - (j / (r * 1.1)) ** 2)); R(dome, cx - m, base - j, m * 2 + 1); R(light, cx - m + 1, base - j, Math.round(m * .5)); }
          const tip = Math.round(base - r * 1.1); R(gold, cx, tip - 5, 1, 5);
        };
        for (const s of [-34, 34]) {
          R(wall, x + s - 2, y - 44, 5, 44); R(shade, x + s + 2, y - 44, 1, 44); R(shade, x + s - 3, y - 30, 7, 2); R(shade, x + s - 3, y - 44, 7, 2); cap(x + s, y - 45, 3);
        }
        R(wall, x - 25, y - 19, 51, 19); R(shade, x - 25, y - 19, 51, 1); R(wall, x - 14, y - 26, 29, 8); R(shade, x - 14, y - 26, 29, 1);
        cap(x - 20, y - 20, 5); cap(x + 20, y - 20, 5); cap(x, y - 27, 13); crescent(R, x, y - 48, 3, gold);
        for (const [a, h, half] of [[0, 15, 4], [-13, 11, 2], [13, 11, 2], [-21, 11, 2], [21, 11, 2]]) { R(door, x + a - half, y - h + half, half * 2 + 1, h - half); for (let i = 0; i < half; i++) R(door, x + a - i, y - h + i, i * 2 + 1); }
      },
    },
    tanabata: {
      hello: 'Happy Tanabata',
      sky: ['#1d2560', '#28317a', '#37408f', '#4a52a3', '#646ab6'], stars: ['#fff3c4', '#cfdcff'],
      hills: ['#6d78bd', '#828fcd', '#9aa6dc'], ground: ['#6f7dc0', '#9aa6dc'], specks: ['#ffd76a', '#b9c6f5', '#f3a9c2'],
      page: { pink: '#4450b0', 'pink-d': '#343f94', paper: '#f3f4fc', select: '#dfe3fa', dock: '#e6e9fb', hill: '#aab8ea', 'far-hill': '#d3daf6' },
      menu: { art: 3, sky: '#dce8fb, #efe9fb 55%, #fbe6ee', ink: '#25305c', dim: '#66709a', ac: '#4a60c4', tint: 'rgba(255, 255, 255, .66)' },
      river(R, w, y) {                                  // the Milky Way, across the sky
        let n = 11; const roll = () => (n = n * 16807 % 2147483647) / 2147483647;
        for (let i = 0; i < w * 1.6; i++) { const x = roll() * w, off = (roll() + roll() + roll() - 1.5) * 26; R(['#7f8ad2', '#a9b4ee', '#5c66b4', '#fff'][i % 9 ? i % 3 : 3], x, y * .62 - x / w * y * .42 + off + 6 * Math.sin(x / 40), 1 + i % 2); }
      },
      top(R, w, hangs) {
        const y = x => Math.round(3 + 1.5 * Math.sin(x / 40));
        for (let x = 0; x < w; x++) { R('#8fd39c', x, y(x)); R('#5fa872', x, y(x) + 1); if (x % 26 === 13) R('#4a8f5f', x, y(x) - 1, 1, 4); }
        for (let x = 14; x < w; x += 26) for (const s of [1, -1]) for (let i = 0; i < 8; i++) { R('#8fd39c', x + s * i, y(x) + 2 + i * .6); if (i > 1 && i < 6) R('#5fa872', x + s * i, y(x) + 3 + i * .6); }
        hangs.forEach((x, i) => wish(R, x, i % 2 ? 14 : 10, i, 4));
      },
      plant(R, x, y) { bamboo(R, x - 5, y, 26); bamboo(R, x + 3, y, 34); },
      scene(R, x, y) {                                  // bamboo with wishes tied to it
        for (const [a, h] of [[-22, 42], [-8, 55], [7, 50], [21, 38]]) bamboo(R, x + a, y, h);
        [[-30, 34], [-16, 46], [-2, 38], [13, 45], [27, 32], [-22, 22], [18, 24]].forEach(([a, h], i) => wish(R, x + a, y - h + 3, i, y - h));
      },
    },
    midAutumn: {
      hello: 'Happy Mid-Autumn Festival',
      sky: ['#1c2c55', '#253968', '#31487b', '#43598b', '#5b6f9b'], stars: ['#fff0c0', '#b9c8ea'],
      hills: ['#5c7098', '#6d82a8', '#8597ba'], ground: ['#56698f', '#8597ba'], specks: ['#f5b03c', '#ffd98a', '#8fa3c8'],
      page: { pink: '#a35a0c', 'pink-d': '#834605', paper: '#f8f4ea', select: '#f6e6c3', dock: '#e8ecf4', hill: '#a9b9d6', 'far-hill': '#d2dbea' },
      menu: { art: 4, sky: '#e4ebf4, #f8f0dc 55%, #ffe2a6', ink: '#2f3350', dim: '#6f7086', ac: '#a9690f', tint: 'rgba(255, 255, 255, .66)' },
      top(R, w, hangs) {                                // an osmanthus branch with paper lanterns
        const y = x => Math.round(3 + 1.5 * Math.sin(x / 17));
        for (let x = 0; x < w; x++) R('#93765f', x, y(x), 1, 2);
        for (let x = 6, i = 0; x < w; x += 17, i++) { stamp(R, x - 3, y(x) + (i % 2 ? 1 : -3), ['..aa.', '.aaab', 'aaabb', 'abb..'], { a: '#74b494', b: '#549a78' }); R('#ffc85a', x + 4, y(x) + 2, 2, 1); R('#ffc85a', x + 4, y(x) + 3); }
        hangs.forEach((x, i) => {
          const top = i % 2 ? 14 : 10, [c, dark, light] = i % 2 ? ['#ffa35c', '#e07a38', '#ffd0a0'] : ['#ffc043', '#e8952a', '#fff0b0'];
          R('#93765f', x, y(x), 1, top - y(x)); disc(R, x, top + 5, 5, (a, b) => Math.abs(a) === 3 ? dark : a < -1 && b < 0 ? light : c);
          R('#8a5a2a', x - 2, top, 5, 1); R('#8a5a2a', x - 2, top + 10, 5, 1); R(dark, x, top + 11, 1, 3);
        });
      },
      plant: roundTree(['#4f8a78', '#74b494', '#3b7062'], '#6b5240'),
      scene(R, x, y) {                                  // the full moon and a plate of mooncakes
        disc(R, x, y - 29, 31, (a, b) => Math.hypot(a, b) > 29.4 || Math.hypot(a + 15, b + 14) < 6 || Math.hypot(a - 14, b + 16) < 4.4 || Math.hypot(a - 20, b - 2) < 3.4 || Math.hypot(a + 21, b - 5) < 3.4 ? '#f7dc98' : '#fff0bd');
        const cake = ['..lllllllll..', '.llalalalall.', 'allllalalllla', 'aaadaadaadaad', 'aaadaadaadaad', '.ddddddddddd.'], inks = { l: '#f0b871', a: '#d9934a', d: '#b06f30' };
        for (const [a, b] of [[-14, 15], [14, 15], [0, 27]]) cake.forEach((row, j) => [...row].forEach((c, i) => { if (inks[c]) R(inks[c], x - 13 + a + i * 2, y - b + j * 2, 2, 2); }));
        R('#7fa6c8', x - 30, y - 3, 61, 2); R('#5f88ae', x - 22, y - 1, 45, 2);
      },
    },
    diwali: {
      hello: 'Happy Diwali',
      sky: ['#331247', '#451a57', '#5b2466', '#773372', '#97477c'], stars: ['#ffe08a', '#e7a9d6'],
      hills: ['#84417a', '#9b4f86', '#b8669a'], ground: ['#7d376f', '#b8669a'], specks: ['#ff9a1f', '#ffd13d', '#ff7fb0'],
      page: { pink: '#b0246f', 'pink-d': '#8d1857', paper: '#fcf3ec', select: '#fbdfd0', dock: '#f7e6ef', hill: '#d597bb', 'far-hill': '#f0cfe0' },
      menu: { art: 5, sky: '#fff3dd, #ffe9d8 55%, #ffd0b0', ink: '#4a1a3c', dim: '#8a5a70', ac: '#b92a78', tint: 'rgba(255, 255, 255, .66)' },
      top(R, w, hangs) {
        for (let x = 2, i = 0; x < w + 2; x += 5, i++) marigold(R, x, sag(x, 53, 1, 7), 2, i % 2 ? ORANGE : YELLOW);
        hangs.forEach((x, i) => { for (let k = 0; k < (i % 2 ? 3 : 4); k++) marigold(R, x, sag(x, 53, 1, 7) + 4 + k * 5, 2, k % 2 ? ORANGE : YELLOW); });
      },
      plant: roundTree(['#5d4a7d', '#7d639a', '#48386a'], '#40264f'),
      scene(R, x, y) {                                  // three lamps in their own light
        for (let b = -40; b < 0; b++) for (let a = -46; a <= 46; a++) { const d = Math.hypot(a, (b + 14) * 1.4); if (d < 36 && (d < 26 || (a + b) % 2 === 0)) R('#a8567f', x + a, y + b); }
        lamp(R, x - 29, y, 1.3); lamp(R, x + 29, y, 1.3); lamp(R, x, y, 2);
      },
      front(R, w, y) { for (const at of [.07, .18, .3, .7, .82, .93]) lamp(R, Math.round(at * w), y + 17, 1); },
    },
    dayOfTheDead: {
      hello: 'Feliz Día de Muertos',
      sky: ['#ffc9a3', '#ffd3ae', '#ffddbb', '#ffe7c9', '#fff0d9'], clouds: ['#fff8ec', '#ffd9b8'],
      hills: ['#f9b99a', '#ee9a8d', '#dd8488'], ground: ['#c96a80', '#ee9a8d'], specks: ['#ffb52e', '#ffd13d', '#ff7a2e'],
      page: { pink: '#b82a72', 'pink-d': '#961c5a', paper: '#fdf4e8', select: '#fbdcd2', dock: '#fdeadf', hill: '#ee9a8d', 'far-hill': '#fad0b9' },
      menu: { art: 6, sky: '#fff4e3, #ffecdc 55%, #ffd3b4', ink: '#43203f', dim: '#87607a', ac: '#cf2a74', tint: 'rgba(255, 255, 255, .66)' },
      top(R, w) {                                       // paper banners with a pattern cut out of them
        const cut = ['.........................', '.........................', '......#....#....#........', '.....###..###..###.......', '......#....#....#........', '.........................', '...#...#...#...#...#.....'];
        R('#a8788a', 0, 0, w, 1);
        for (let i = 0, x = 1; x < w; i++, x += 26) for (let j = 0; j < 14; j++) for (let k = 0; k < 25; k++) if (!(j > 11 && (k + 1) % 5 < j - 10) && cut[j - 2]?.[k + 1] !== '#') R(['#ef5f95', '#ffab3d', '#3fb3c1', '#a272dc'][i % 4], x + k, 1 + j);
      },
      plant(R, x, y) {                                  // tall marigolds
        for (const [a, h, r] of [[-6, 15, 4], [0, 22, 5], [6, 13, 4]]) { R('#4f8a52', x + a, y - h, 1, h); R('#6fab68', x + a + 1, y - h + 7, 3, 1); R('#6fab68', x + a - 3, y - h + 10, 3, 1); marigold(R, x + a, y - h, r, a ? ORANGE : YELLOW); }
      },
      scene(R, x, y) {                                  // an altar: a sugar skull, candles and marigolds
        R('#a3265f', x - 36, y - 10, 73, 10); R('#c43d78', x - 36, y - 10, 73, 2); R('#b2306a', x - 24, y - 20, 49, 10); R('#d2508a', x - 24, y - 20, 49, 2);
        for (let i = -36; i < 36; i += 6) R('#ffc95e', x + i + 2, y - 6, 2, 2);
        const skull = ['..wwwwwww..', '.wwwwpwwww.', 'wwwwpypwwww', 'wwwwwpwwwww', 'wwbbwwwbbww', 'wbkkbwbkkbw', 'wwbbwkwbbww', 'wwwwwwwwwww', '.wrwwwwwrw.', '..wkwkwkw..', '..wwwwwww..'];
        const inks = { w: '#fffdf8', p: '#ff6fa2', y: '#ffd13d', b: '#45b6c6', k: '#3a2038', r: '#ff9a2e' };
        skull.forEach((row, j) => [...row].forEach((c, i) => { if (inks[c]) R(inks[c], x - 11 + i * 2, y - 42 + j * 2, 2, 2); }));
        for (const [a, base, h] of [[-19, 20, 12], [18, 20, 12], [-31, 10, 10], [30, 10, 10]]) { R('#ffe3ee', x + a - 2, y - base - h, 4, h); R('#e8a8c4', x + a + 1, y - base - h, 1, h); flame(R, x + a, y - base - h); }
        for (let i = -34, n = 0; i <= 34; i += 7, n++) marigold(R, x + i, y - 1, 3, n % 2 ? YELLOW : ORANGE);
        for (const i of [-22, -13, 13, 22]) marigold(R, x + i, y - 11, 2, YELLOW);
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
