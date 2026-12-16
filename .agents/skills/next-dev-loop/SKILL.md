---
name: next-dev-loop
description: 在 solution-designs 中用运行中的 Next.js 开发服务器和 Playwright 核对路由、编译、浏览器错误、键盘和窄屏交互。
---

# Next.js 页面验证

从 [应用目录](../../../solution-designs/) 执行命令。先核对 [项目要求](../../../solution-designs/AGENTS.md)、[页面入口](../../../solution-designs/app/) 和 [Playwright 配置](../../../solution-designs/playwright.config.ts)。查看已安装版本的 Next.js 文档。

1. 确认已有服务的端口和页面标题，避免把其他项目当成目标。需要新实例时使用 `pnpm dev --hostname 127.0.0.1 --port <空闲端口>`。记录实际地址，只清理自己为验证启动的临时进程。
2. 访问受影响的具体路由。观察编译输出、浏览器控制台、请求状态与可见 DOM。有 Next.js 开发工具时，先看 `/_next/mcp` 可用工具，再按需使用路由和错误信息。浏览器交互以实际页面为准。
3. 用已有的 [浏览器用例](../../../solution-designs/tests/e2e/public.spec.ts) 验证。复用实例可执行 `PLAYWRIGHT_BASE_URL=http://127.0.0.1:<端口> pnpm test:e2e`。无运行实例时直接使用 `pnpm test:e2e`。验证移动导航、目录、搜索和复制代码，关注键盘焦点、水平溢出和控制台错误。
4. 如需验证生产行为，先执行 `pnpm build`，再以独立空闲端口运行 `CI=1 PORT=<端口> PLAYWRIGHT_PRODUCTION=1 pnpm test:e2e`。报告已覆盖的路由和未验证项。
