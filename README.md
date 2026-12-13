# k-net-proxy

K0410 · 代理环境解析 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

选择 k3s agent 的 HTTP、HTTPS、SOCKS5 代理端点，支持环境变量开关、IPv4/IPv6 CIDR、端口、域名后缀与回环直连。显式输入规则出错保留旧路由。仅支持 ASCII 主机、无凭据的代理地址。新增 Supervisor 直连和 HTTP CONNECT，严格识别 HTTP/1.0、1.1 的 200 响应。 支持无需认证的 SOCKS5 Supervisor TCP 拨号，按回复类型确定读取长度。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-proxy` 和 `k lock`，然后在源码中使用 `import net_proxy;`。

[实现](net_proxy.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

八个主机、七类直连规则、代理开关、两个目标端口、有效和非法代理，独立位图核对结果及失败保留。另测 .svc、集群域名、Pod 和 Service 网段、IPv6 代理与非法前缀。126 组版本、状态、字段和终止符组合，8 组目标及规范报文。模型不执行套接字或 DNS。 8 组 SOCKS5 目标报文，288 组版本、状态、保留字节和绑定地址组合。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
