# 有限域契约验证

- 实现提交 `7d938eca1324d98b78d4ed847b3d367b68c5ff50`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为选择 k3s agent 的 HTTP、HTTPS、SOCKS5 代理端点，支持环境变量开关、IPv4/IPv6 CIDR、端口、域名后缀与回环直连。显式输入规则出错保留旧路由。仅支持 ASCII 主机、无凭据的代理地址，不进行 DNS、代理拨号或系统环境修改。
- [独立判据及枚举](model.k) 生成 448 个观察值，期望为真的有 387 个，为假的有 61 个。
- 输入边界为八个主机、七类直连规则、代理开关、两个目标端口、有效和非法代理，独立位图核对结果及失败保留。另测 .svc、集群域名、Pod 和 Service 网段、IPv6 代理与非法前缀。未验证真实代理连接。
- 契约文件 SHA-256 为 `95f6d8573aab54092890ea7bfd58b78c4edfff4d99d654cc9b4ffb8c8c6d0784`。

## 结果

```text
states: 895 generated, 448 distinct, 0 left on queue, depth 2
actions (times enabled): Done=447 Evaluate=447
VERDICT: PASS
states: 897 generated, 449 distinct, 0 left on queue, depth 2
actions (times enabled): Done=448 Evaluate=448
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `skip == 0 && item.host` 改为 `skip != 0 && item.host` 后，第 4 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
