import std;
import net_proxy from "..";
fn main() {
    let exclude = ".svc,.cluster.local,10.42.0.0/16,10.43.0.0/16,fd42::/56,*.lab.test:6443";
    let endpoints = ["https://kubernetes.default.svc", "http://dns.kube-system.svc.cluster.local", "https://10.42.1.10:6443", "https://[fd42::20]:6443", "https://[::1]", "http://127.0.0.8", "https://api.lab.test:6443"];
    var route = net_proxy::Route { .. };
    for url in endpoints { assert(net_proxy::select_proxy(url, true, "proxy:8080", "http://proxy:8443", exclude, route) == 0 && route.port == 0); }
    assert(net_proxy::select_proxy("https://API.lab.test:443", true, "", "http://[2001:db8::1]:8080", exclude, route) == 0 && route.host[..] == "2001:db8::1" && route.port == 8080);
    assert(net_proxy::select_proxy("https://external", true, "", "bad proxy", exclude, route) == 2 && route.port == 8080);
    assert(net_proxy::select_proxy("https://external", true, "", "proxy", "10.0.0.0/33", route) == 3 && route.port == 8080);
    assert(net_proxy::select_proxy("http://external", false, "proxy:8080", "", exclude, route) == 0 && route.port == 0);
    assert(net_proxy::select_proxy("http://external", true, "socks5://Proxy:1080", "", exclude, route) == 0 && route.host[..] == "proxy" && route.scheme[..] == "socks5");
    assert(net_proxy::socks_request("127.0.0.1:6443") == "\x05\x01\x00\x01\x7f\x00\x00\x01\x19\x2b");
    route.scheme = "https";
    assert(net_proxy::dial_supervisor(route, "svc:6443") == -1);
    assert(net_proxy::dial_supervisor(route, "svc:6443", 0) == -1);
    assert(route.port == 1080);
    assert(net_proxy::connect_request("[::1]:6443") == "CONNECT [::1]:6443 HTTP/1.1\r\nHost: [::1]:6443\r\n\r\n");
    var head = str("HTTP/1.1 200 OK\r\nX: ");
    while head.len < 16380 { head.push(65); }
    assert(net_proxy::connect_ok(str(head, "\r\n\r\n")));
    assert(!net_proxy::connect_ok(str(head, "A\r\n\r\n")));
    assert(!net_proxy::connect_ok("HTTP/1.1 407 Proxy Authentication Required\r\n\r\n"));
    print("E2E OK");
}
