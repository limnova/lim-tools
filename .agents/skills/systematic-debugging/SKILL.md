---
name: systematic-debugging
description: 定位跨前后端的异常、间歇失败或回归，适用于需要复现并查明根因的调试任务。
---

# 复现和定位

1. 固定触发输入、版本和环境，记录预期、实际结果与最短复现步骤。先检查错误堆栈和近期变更。
2. 沿实际请求逐层比对证据。Vite 应用可核对浏览器请求、代理目标、Go 响应和仓储结果。Next.js 示例页则核对静态路由、本地 mock 与浏览器交互。采集日志时去除敏感参数。
3. 从异常点[向上回溯](references/root-cause-tracing.md)，对照正常样例。一次验证一个可证伪的假设。异步问题优先[等待可观察条件](references/condition-based-waiting.md)。
4. 将复现转成回归测试，修改最早产生错误状态的位置。用相同输入复验并检查相邻场景。需要跨层约束时参考[分层校验](references/defense-in-depth.md)。

改编自 [Superpowers](../../licenses/superpowers.txt)。
