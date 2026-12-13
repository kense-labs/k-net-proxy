# 有限域契约验证

- 实现提交 `6be14525267461fa17c5d6f996d594087c28e395`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为选择 k3s agent 的 HTTP、HTTPS、SOCKS5 代理端点，支持环境变量开关、IPv4/IPv6 CIDR、端口、域名后缀与回环直连。显式输入规则出错保留旧路由。仅支持 ASCII 主机、无凭据的代理地址。新增 Supervisor 直连和 HTTP CONNECT，严格识别 HTTP/1.0、1.1 的 200 响应。 支持无需认证的 SOCKS5 Supervisor TCP 拨号，按回复类型确定读取长度。
- [独立判据及枚举](model.k) 生成 878 个观察值，期望为真的有 406 个，为假的有 472 个。
- 输入边界为八个主机、七类直连规则、代理开关、两个目标端口、有效和非法代理，独立位图核对结果及失败保留。另测 .svc、集群域名、Pod 和 Service 网段、IPv6 代理与非法前缀。126 组版本、状态、字段和终止符组合，8 组目标及规范报文。模型不执行套接字或 DNS。 8 组 SOCKS5 目标报文，288 组版本、状态、保留字节和绑定地址组合。
- 契约文件 SHA-256 为 `f48c36a3aa323690b3b76fe79ac1fbc0f6ee60a28f44e60fb22e388555ff8ef8`。

## 结果

```text
states: 1755 generated, 878 distinct, 0 left on queue, depth 2
actions (times enabled): Done=877 Evaluate=877
VERDICT: PASS
states: 1757 generated, 879 distinct, 0 left on queue, depth 2
actions (times enabled): Done=878 Evaluate=878
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `reply[1] != 0` 改为 `reply[1] == 0` 后，第 590 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
