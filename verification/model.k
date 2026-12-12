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
}
