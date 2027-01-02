// Demo data for the gallery: deterministic pseudo-random series so screenshots are stable.
.pragma library

var icon = "qrc:/qt/qml/Gallery/assets/hx-pxy.png";
var studioIcon = "qrc:/qt/qml/Gallery/assets/hxloli-studio.png";

function rng(seed) {
    var s = seed >>> 0;
    return function () {
        s = (s * 1664525 + 1013904223) >>> 0;
        return s / 4294967296;
    };
}

// n points of a smooth random walk around base, within [lo, hi]
function series(seed, n, base, spread, lo, hi) {
    var r = rng(seed), out = [], v = base;
    for (var i = 0; i < n; ++i) {
        v += (r() - 0.5) * spread;
        v = v * 0.85 + base * 0.15;
        out.push(Math.max(lo, Math.min(hi, v)));
    }
    return out;
}

function nodes() {
    var names = [
        ["香港 01", "Shadowsocks · UDP", 48], ["香港 02 IPLC", "Trojan · UDP", 63], ["台湾 01", "VMess · WS", 92],
        ["日本 東京 01", "Shadowsocks", 118], ["日本 大阪 02", "Hysteria2", 141], ["新加坡 01", "Trojan", 156],
        ["美国 洛杉矶", "VLESS · Reality", 212], ["美国 圣何塞 03", "Shadowsocks", 238], ["韩国 首尔", "VMess", 87],
        ["英国 伦敦", "Trojan · gRPC", 356], ["德国 法兰克福", "Shadowsocks", 412], ["土耳其 伊斯坦布尔", "VMess", 611],
        ["澳大利亚 悉尼", "Hysteria2", -1], ["阿根廷 01 (超时)", "Trojan", -1], ["自动选择", "url-test · 12 个节点", 48],
        ["直连 DIRECT", "内置", 2]
    ];
    return names.map(function (n) { return { title: n[0], subtitle: n[1], delay: n[2] }; });
}

function connections() {
    var hosts = ["api.github.com", "www.bilibili.com", "music.163.com", "registry.npmjs.org", "fonts.gstatic.com",
                 "objects.githubusercontent.com", "copilot-proxy.githubusercontent.com", "i0.hdslb.com",
                 "telegram.org", "cdn.jsdelivr.net", "ghcr.io", "pypi.org", "steamcdn-a.akamaihd.net",
                 "update.code.visualstudio.com", "dl.google.com"];
    var rules = ["GEOSITE,github", "DOMAIN-SUFFIX,bilibili.com", "GEOIP,CN", "MATCH", "DOMAIN-KEYWORD,google"];
    var chains = ["香港 01", "DIRECT", "DIRECT", "日本 東京 01", "新加坡 01"];
    var r = rng(7), out = [];
    for (var i = 0; i < hosts.length; ++i) {
        var k = Math.floor(r() * rules.length);
        out.push({ host: hosts[i], rule: rules[k], chain: chains[k], down: Math.round(r() * 48e6),
                   up: Math.round(r() * 3e6), time: Math.round(r() * 3600) });
    }
    return out;
}

var yaml = [
    "mixed-port: 7890",
    "allow-lan: false",
    "mode: rule",
    "log-level: info",
    "dns:",
    "  enable: true",
    "  enhanced-mode: fake-ip",
    "  nameserver:",
    "    - https://doh.pub/dns-query",
    "   - https://dns.alidns.com/dns-query",
    "proxies:",
    "  - name: 香港 01",
    "    type: ss",
    "    server: hk1.example.com",
    "    port: 8388",
    "    cipher: 2022-blake3-aes-256-gcm",
    "rules:",
    "  - GEOSITE,github,香港 01",
    "  - GEOIP,CN,DIRECT",
    "  - MATCH,自动选择"
].join("\n");

// ---- downloads ----
var MB = 1048576, GB = 1073741824;

// n byte segments of a multi-connection download over total bytes: some done, live ones part way, one failed
function segments(total, states, fractions) {
    var n = states.length, out = [];
    for (var i = 0; i < n; ++i) {
        var b = Math.floor(total * i / n), e = Math.floor(total * (i + 1) / n);
        out.push({ begin: b, end: e, done: Math.floor((e - b) * fractions[i]), state: states[i] });
    }
    return out;
}

// pieces of a torrent as 0..255: have in clumps (rarest-first leaves gaps), a few partial pieces at the edges
function pieces(seed, n, have) {
    var r = rng(seed), out = [], on = false;
    for (var i = 0; i < n; ++i) {
        if (r() < 0.08) on = r() < have;
        out.push(on ? 255 : (r() < 0.04 ? Math.floor(r() * 254) : 0));
    }
    return out;
}

// bytes per second, one sample a second: a speed that ramps up, wobbles and dips once
function speedSeries(seed, n, base, spread, dipAt) {
    var r = rng(seed), out = [], v = base * 0.2;
    for (var i = 0; i < n; ++i) {
        var target = i < 6 ? base * (0.2 + i * 0.14) : base;
        if (dipAt >= 0 && i >= dipAt && i < dipAt + 4) target = base * 0.35;
        v += (target - v) * 0.5 + (r() - 0.5) * spread;
        out.push(Math.max(0, v));
    }
    return out;
}

function torrentFiles() {
    var show = "[Nekomoe kissaten] Sousou no Frieren [1080p]";
    var out = [];
    for (var e = 1; e <= 6; ++e)
        out.push({ path: show + "/Season 1/Frieren - " + (e < 10 ? "0" : "") + e + " [1080p][HEVC].mkv", size: Math.round((1.28 + 0.07 * (e % 3)) * GB) });
    out.push({ path: show + "/Season 1/Subs/Frieren - 01.ass", size: 48213 });
    out.push({ path: show + "/Season 1/Subs/Frieren - 02.ass", size: 51877 });
    out.push({ path: show + "/Extras/NCOP.mkv", size: 214 * MB });
    out.push({ path: show + "/Extras/NCED.mkv", size: 198 * MB });
    out.push({ path: show + "/Extras/Scans/cover.png", size: 6.4 * MB });
    out.push({ path: show + "/README.txt", size: 2140 });
    return out;
}
