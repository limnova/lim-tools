# lim-tools 协作入口

从下列入口确认目标。路径相对 lim-tools 根目录。三个子项目的 `.agents` 都是指向根目录的相对链接。在 [.agents/skills](.agents/skills/README.md) 维护一份技能和配套资料，按任务选择所需技能。

## 前端

- `frontend/` 使用 npm、Vite、React 和 Ant Design。组件选型与主题使用 `ant-design`。
- `solution-designs/` 是独立的 Next.js 示例仓库，使用 pnpm 和 Base UI。遵循[应用约定](solution-designs/AGENTS.md)，运行时验证使用 `next-dev-loop`。
- 组件组合与共享状态使用 `vercel-composition-patterns`，渲染和数据获取使用 `vercel-react-best-practices`。
- 网页整体性能诊断使用 `performance`，LCP、INP、CLS 专项分析使用 `core-web-vitals`，Next.js 首屏包体分析使用 `next-bundle-optimizer`。

## Go 后端

- Go 业务、接口、依赖、并发、错误处理和测试均使用 [go-backend](.agents/skills/go-backend/SKILL.md)。改动路由、校验或中间件时参考 [Gin 开发与审查](.agents/skills/go-backend/references/gin.md)。从 [项目模块](backend/internal/modules/projects/) 和 [架构指南](ARCHITECTURE.md) 确认边界。
- 表结构、Goose 迁移或回退演练使用 [pg-migrations](.agents/skills/pg-migrations/SKILL.md)。
- SQL、索引、分页、锁或连接池问题使用 [supabase-postgres-best-practices](.agents/skills/supabase-postgres-best-practices/SKILL.md)。

后端沿用模块化单体。业务模块持有自己的规则和存储接口，HTTP 与 PostgreSQL 适配器通过 `internal/app` 组装。跨模块操作先明确数据归属与事务边界。接口变化时核对 OpenAPI 和前端调用。

## 按改动验证

- Go 代码在 `backend/` 执行 `go vet ./...` 和 `go test -count=1 ./...`。模块边界变化时从根目录运行 `go run .agents/skills/go-backend/scripts/check-boundaries.go`。
- 需要验证真实 SQL 时，使用专用测试库或一次性演练实例。普通 Go 测试会在没有测试连接串时跳过数据库场景。区分审查、隔离测试与目标库部署，避免在既有数据库上执行未授权变更。连接串和密钥留在本地。
- Vite 前端改动在根目录执行 `npm --prefix frontend run lint` 和 `npm --prefix frontend run build`。
- Next.js 改动在 `solution-designs/` 执行 `pnpm lint`、`pnpm test`、`pnpm build`，涉及页面交互时运行 `pnpm test:e2e`。

## 共用技能

- 讨论需求使用 `brainstorming`，拆解实施步骤使用 `writing-plans`，整理已有方案的评审简版使用 `review-plan-summary`。
- 检查改动范围与验收条件使用 `karpathy-guidelines`，审查可读性使用 `clean-code`，分步重构使用 `refactoring-patterns`，排查故障使用 `systematic-debugging`。
- 跨模块接口设计使用 `codebase-design`。仅在用户显式调用 `improve-codebase-architecture` 时执行架构扫描。提交、推送和发布按用户授权执行。
