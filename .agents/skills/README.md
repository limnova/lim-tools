# lim-tools 项目技能

三个子项目通过 `.agents -> ../.agents` 共享下列技能。开发与验证约定见 [AGENTS.md](../../AGENTS.md)。

| 适用范围 | 技能 | 使用场景 |
| --- | --- | --- |
| Go | [go-backend](go-backend/SKILL.md) | 模块、[Gin 路由和中间件](go-backend/references/gin.md)、OpenAPI、错误、并发与测试 |
| PostgreSQL | [pg-migrations](pg-migrations/SKILL.md) | Goose 迁移、升级与回退演练 |
| PostgreSQL | [supabase-postgres-best-practices](supabase-postgres-best-practices/SKILL.md) | SQL、索引、分页、事务、锁和连接池 |
| Vite | [ant-design](ant-design/SKILL.md) | frontend 的 Ant Design 6 组件、主题和表单 |
| React | [vercel-composition-patterns](vercel-composition-patterns/SKILL.md) | 组件接口、组合方式和共享状态 |
| React | [vercel-react-best-practices](vercel-react-best-practices/SKILL.md) | 渲染、缓存和数据获取 |
| Next.js | [next-dev-loop](next-dev-loop/SKILL.md) | 验证 solution-designs 路由和交互，排查浏览器错误 |
| Next.js | [next-bundle-optimizer](next-bundle-optimizer/SKILL.md) | 分析首屏包体、重复依赖和按需加载 |
| 两个前端 | [performance](performance/SKILL.md) | 网页整体性能测量，定位网络、资源和主线程瓶颈 |
| 两个前端 | [core-web-vitals](core-web-vitals/SKILL.md) | 专项诊断 LCP、INP、CLS |
| 工程质量 | [karpathy-guidelines](karpathy-guidelines/SKILL.md) | 检查改动范围、过度设计和验收条件 |
| 工程质量 | [clean-code](clean-code/SKILL.md) | 审查命名、职责和代码可读性 |
| 工程质量 | [refactoring-patterns](refactoring-patterns/SKILL.md) | 在保持行为的前提下分步重构 |
| 工程质量 | [systematic-debugging](systematic-debugging/SKILL.md) | 复现问题、定位原因、验证修复 |
| 架构 | [codebase-design](codebase-design/SKILL.md) | 模块边界、接口和依赖设计 |
| 架构 | [improve-codebase-architecture](improve-codebase-architecture/SKILL.md) | 仅显式调用，扫描架构并生成可视化报告 |
| 需求与计划 | [brainstorming](brainstorming/SKILL.md) | 讨论需求与方案取舍 |
| 需求与计划 | [writing-plans](writing-plans/SKILL.md) | 拆解已确定的需求，编写实施与验证步骤 |
| 需求与计划 | [review-plan-summary](review-plan-summary/SKILL.md) | 从已有方案提炼评审简版 |

从 lim-tools 或任一子项目根目录启动 Codex，例如 `$go-backend 检查并发取消与测试覆盖`。技能更新后可新开会话刷新清单。在没有 Git 根目录的深层目录，可用 `codex -c 'project_root_markers=[".git","AGENTS.md"]'` 沿上级查找技能。

## 来源与维护

同一任务的补充资料放在对应技能内。更新时保留许可、相对链接和[架构扫描的显式调用设置](improve-codebase-architecture/agents/openai.yaml)。

- Go 与 PostgreSQL 基础资料见[架构指南](../../ARCHITECTURE.md#技能来源与维护)。Go 示例来自 zima-hr 项目中的 samber/cc-skills-golang（MIT），涵盖代码风格 1.3.0、并发 1.2.1、错误 1.3.1 和测试 1.4.0。
- [Ant Design](ant-design/LICENSE)、网页性能（web-quality-skills 2.0，MIT）与 Next.js 验证和包体资料来自本机 novel-studio。
- 需求讨论、计划与调试改编自本机 [Superpowers](../licenses/superpowers.txt)，评审简版参考本机个人技能。

从 solution-designs 引入的资料按以下上游版本维护。

- 改动范围检查参考 [forrestchang/andrej-karpathy-skills · 2c60614](https://github.com/forrestchang/andrej-karpathy-skills/tree/2c606141936f1eeef17fa3043a72095b4765b9c2/skills/karpathy-guidelines)。
- 代码审查和重构参考 [wondelai/skills · 436074a](https://github.com/wondelai/skills/tree/436074a61568d7805e94607bdedec4a73784a6da) · [MIT](../licenses/wondelai.txt)。
- 模块设计与架构报告参考 [mattpocock/skills · 26fa27a](https://github.com/mattpocock/skills/tree/26fa27ad68141638ee4bc87a99b37dbca79a13da/skills/engineering) · [MIT](../licenses/mattpocock.txt)。
- [PostgreSQL 补充资料](supabase-postgres-best-practices/references/upstream/guide.md)参考 [supabase-community/supabase-plugin · 016bf5b](https://github.com/supabase-community/supabase-plugin/tree/016bf5b36670f7ad189ca90223513bd10406392d)。
- React 渲染与组合模式（MIT）参考 [vercel-labs/agent-skills · 5a37a63](https://github.com/vercel-labs/agent-skills/tree/5a37a6329fbad3666c3207392a6a7c0110e92efb)。
