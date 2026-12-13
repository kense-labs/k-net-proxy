import std;
import net_proxy from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    let hosts = ["svc", "k.svc", "notsvc", "10.42.0.1", "10.43.0.1", "[::1]", "localhost", "[fd00::1]"];
    let rules = [".svc", "svc", "*.svc:6443", "10.42.0.0/16", "fd00::/8", "*", ""];
    let masks = [2, 3, 2, 8, 128, 255, 0]; var n = 0;
    for i in 8 { for j in 7 { for use in 2 { for port in 2 { for bad in 2 {
        let url = str("https://", hosts[i], if port == 0 { ":6443" } else { ":443" });
        var route = net_proxy::Route { port: 77, .. };
        let rc = net_proxy::select_proxy(url, use == 1, "", if bad == 1 { "?" } else { "proxy:9999" }, rules[j], route);
        let bypass = use == 0 || i == 5 || i == 6 || ((masks[j] & (1 << i)) != 0 && !(j == 2 && port == 1));
        let ok = bad == 0 || bypass;
        law(n, ok, rc == 0, route.port == (if !ok { 77 } else { if bypass { 0 } else { 9999 } })); n += 1;
    } } } } }
    let versions = ["HTTP/1.1", "HTTP/1.0", "HTTP/2"];
    let statuses = ["200", "200 OK", "2000", "201", "407", "503", "200\tOK"];
    let suffixes = ["\r\n\r\n", "\r\nVia: local\r\n\r\n", "\r\n", "\r\nX: a\nb\r\n\r\n", "\r\nbad field: v\r\n\r\n", "\r\n\r\nK"];
    for i in 3 { for j in 7 { for k in 6 {
        let header = str(versions[i], " ", statuses[j], suffixes[k]);
        let before = str(header);
        law(n, i < 2 && j < 2 && k < 2, net_proxy::connect_ok(header), before == header); n += 1;
    } } }
    let targets = ["[::1]:443", "API.TEST:6443", "127.0.0.1:1", "a", "a:0", "b:65536", "a:80\r\nX:1", "a:b:9"];
    let names = ["[::1]:443", "api.test:6443", "127.0.0.1:1", "", "", "", "", ""];
    for i in 8 {
        let req = net_proxy::connect_request(targets[i]);
        let expected = str("CONNECT ", names[i], " HTTP/1.1\r\nHost: ", names[i], "\r\n\r\n");
        law(n, i < 3, req.len > 0, if i < 3 { req == expected } else { req.len == 0 }); n += 1;
    }
    let addresses = ["127.0.0.1:6443", "[::1]:443", "API.TEST:65535", "host:0", "host:65536", ":1", "[bogus]:2", "host"];
    let frames = ["\x05\x01\x00\x01\x7f\x00\x00\x01\x19\x2b", "\x05\x01\x00\x04\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x01\x01\xbb", "\x05\x01\x00\x03\x08api.test\xff\xff", "", "", "", "", ""];
    for i in 8 {
        let bytes = net_proxy::socks_request(addresses[i]);
        law(n, i < 3, bytes.len > 0, bytes[..] == frames[i]); n += 1;
    }
    let tails = ["\x01", "\x04", "\x03", "\x03\x00", "\x03\x01", "\x03\xff", "\x02", "\x05"];
    let sizes = [10, 22, 5, -1, 8, 262, -1, -1];
    for version in 2 { for status in 9 { for reserved in 2 { for i in 8 {
        var packet = str(""); packet.push((5 - version) as u8); packet.push(status as u8); packet.push(reserved as u8); packet.append(tails[i]);
        let expected = if version + status + reserved == 0 { sizes[i] } else { -1 };
        let got = net_proxy::socks_boundary(packet);
        law(n, expected > 0, got > 0, expected == got); n += 1;
    } } } }
}
