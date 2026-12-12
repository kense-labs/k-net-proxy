namespace net_proxy;
import std;
import .internal.proxy_ip;
import os;
struct Route { scheme: u8[..8] = "", host: u8[..253] = "", port: i64 = 0 }
fn proxy_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "invalid destination"; } if rc == 2 { return "invalid proxy endpoint"; } return "invalid exclusion";
}
fn lower(s: const u8[:]) -> u8[>..] {
    var v = str(""); for c in s { v.push(if c >= 65 && c <= 90 { c + 32 } else { c }); } return v;
}
fn dns(s: const u8[:]) -> bool {
    if s.len == 0 || s.len > 253 || s[0] == 46 || ends_with(s, ".") { return false; }
    var numeric = true;
    for part in split(s, 46) {
        if part.len == 0 || part.len > 63 || part[0] == 45 || part[part.len - 1] == 45 { return false; }
        for c in part { if c >= 48 && c <= 57 { continue; } numeric = false; if !(c >= 97 && c <= 122) && c != 45 { return false; } }
    }
    return !numeric;
}
fn port_number(raw: const u8[:]) -> i64 {
    if raw.len == 0 || raw.len > 5 { return -1; } var v = 0; for c in raw { if c < 48 || c > 57 { return -1; } v = v * 10 + c - 48; }
    if v == 0 || v > 65535 { return -1; } return v;
}
fn endpoint(s: const u8[:], fallback: i64, out: Route&) -> bool {
    if s.len == 0 || s.len > 263 { return false; }
    var ip: u8[16] = [0; 16]; var host = str(""); var port = fallback;
    if s[0] == 91 {
        let end = find(s, "]"); if end < 2 || proxy_ip::parse(s[1..end], ip) != 16 { return false; } host.append(s[1..end]);
        if end + 1 < s.len { if s[end + 1] != 58 { return false; } port = port_number(s[end + 2..]); }
    } else {
        let name, p, has = split_once(s, 58); host.append(name); if has { port = port_number(p); }
        if ends_with(host, ".") { host.pop(); }
        if proxy_ip::parse(host, ip) != 4 && !dns(host) { return false; }
    }
    if port < 0 { return false; } out.host = host; out.port = port; return true;
}
fn rule(raw: const u8[:], dest: const Route&) -> i64 {
    if raw[..] == "*" { return 1; }
    var ip: u8[16] = [0; 16]; var target: u8[16] = [0; 16]; let family = proxy_ip::parse(dest.host, target);
    if contains(raw, 47) {
        let base, mask, has = split_once(raw, 47); let n = proxy_ip::parse(base, ip);
        if n == 0 || mask.len == 0 || mask.len > 3 { return -1; }
        var width = 0; for c in mask { if c < 48 || c > 57 { return -1; } width = width * 10 + c - 48; }
        if width > 8 * n { return -1; }
        return if proxy_ip::contains_ip(raw, dest.host) { 1 } else { 0 };
    }
    var item = Route { .. }; let skip = if starts_with(raw, "*.") { 2 } else { if starts_with(raw, ".") { 1 } else { 0 } };
    if proxy_ip::parse(raw, ip) == 16 { item.host = raw; } else if !endpoint(raw[skip..], 0, item) { return -1; }
    if item.port != 0 && item.port != dest.port { return 0; }
    let kind = proxy_ip::parse(item.host, ip);
    if kind != 0 || family != 0 {
        if skip != 0 || kind != family { return 0; }
        for i in kind { if ip[i] != target[i] { return 0; } } return 1;
    }
    if skip == 0 && item.host[..] == dest.host[..] { return 1; }
    let ending = str(".", item.host); return if ends_with(dest.host, ending) { 1 } else { 0 };
}
fn select_proxy(url: const u8[:], enabled: bool, http: const u8[:], https: const u8[:], exclude: const u8[:], out: Route&) -> i64 {
    if url.len > 8192 || exclude.len > 16384 { return 1; }
    for c in url { if c <= 32 || c == 127 || c == 92 { return 1; } }
    let scheme, rest, ok = split_once(url, "://"); if !ok || (scheme != "https" && scheme != "http") { return 1; }
    var end = 0; while end < rest.len && rest[end] != 47 && rest[end] != 63 && rest[end] != 35 { end += 1; }
    var dest = Route { .. }; if !endpoint(lower(rest[0..end]), if scheme == "https" { 443 } else { 80 }, dest) { return 1; }
    let proxy = if scheme == "https" { https } else { http };
    var bypass = !enabled || proxy.len == 0 || dest.host[..] == "localhost" || proxy_ip::contains_ip("127.0.0.0/8", dest.host) || proxy_ip::contains_ip("::1/128", dest.host);
    if !bypass {
        for part in split(exclude, 44) {
            let token = lower(trim(part)); if token.len == 0 { continue; }
            let verdict = rule(token, dest); if verdict < 0 { return 3; } if verdict == 1 { bypass = true; }
        }
    }
    if bypass { out = Route { .. }; return 0; }
    if proxy.len > 280 { return 2; }
    let proto, authority, given = split_once(proxy, "://"); let kind = if given { proto } else { "http" };
    if kind != "http" && kind != "https" && kind != "socks5" { return 2; }
    let port = if kind == "https" { 443 } else { if kind == "http" { 80 } else { 1080 } };
    var selected = Route { .. }; if !endpoint(lower(if given { authority } else { proxy }), port, selected) { return 2; }
    selected.scheme = kind; out = selected; return 0;
}
fn setting(upper: const u8[:], small: const u8[:]) -> u8[>..] {
    var v = str(""); if !env(upper, v) || v.len == 0 { let exists = env(small, v); } return v;
}
fn agent_proxy(url: const u8[:], out: Route&) -> i64 {
    var flag = str(""); let set = env("K3S_AGENT_HTTP_PROXY_ALLOWED", flag); let v = lower(flag);
    return select_proxy(url, set && (v[..] == "true" || v[..] == "t" || v[..] == "1"), setting("HTTP_PROXY", "http_proxy"), setting("HTTPS_PROXY", "https_proxy"), setting("NO_PROXY", "no_proxy"), out);
}
