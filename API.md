# 代理环境解析接口草案

建议导入名为 `net_proxy`。以下为讨论用伪签名，未承诺 K ABI。

```text
select_proxy(input, options) -> Result
proxy_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 地址或网络事件，首个夹具使用「为代理环境解析构造最小有效地址或网络事件，调用 select_proxy。对照组覆盖回环端点、IPv6 和断开事件」 |
| 成功 | 返回规范地址或连接状态，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。非法地址和超时不得无限等待 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## K3s Supervisor 拨号

- select_proxy(url, enabled, http, https, exclude, out) 或 agent_proxy(url, out) 根据初始 URL 选择路由。返回 0 后才可拨号。
- dial_supervisor(route, address, ms = 10000) 接受选定的 Route 和带显式端口的目标，IPv6 使用方括号。空路由直连，http 路由发送 CONNECT。成功返回调用方负责关闭的 TCP 句柄，调用方仍需验证目标 TLS。错误返回 -1 并关闭已打开的连接。https 代理和代理认证暂未实现，选到这些路由时拒绝拨号。
- connect_request(address) 对无效地址返回空串。connect_ok(header) 只接受完整且不含后续数据的 HTTP/1.0 或 HTTP/1.1 200 响应头，最大 16384 字节。
- TCP 建连和握手共享毫秒预算。系统同步 DNS 解析可能超出预算。预算不含后续目标 TLS 和应用数据。

socks5 路由仅向已配置的代理提供无需认证方法，选择其他方法时关闭连接。socks_request(address) 生成 TCP CONNECT 报文，IPv4、IPv6 或 ASCII 域名由代理连接。域名不在本地解析。socks_boundary(reply) 返回固定头、域名长度或完整回复所需的总字节数，错误返回 -1。拒绝空域名回复，不解释绑定地址内容。握手与 TCP 连接共用截止时间。
