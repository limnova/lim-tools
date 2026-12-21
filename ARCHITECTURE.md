# Go 与 PostgreSQL 架构指南

项目采用**按业务拆分的模块化单体**。现在只有一个 HTTP 服务和一个迁移命令。模块边界由 Go 包、存储接口和数据所有权共同维护。启动方式见 [后端说明](backend/README.md)，新增模块的文件位置见 [模块开发指南](backend/docs/modules.md)。

## 一次请求经过哪里

```mermaid
flowchart LR
  UI["React + Ant Design"] -->|"Clerk 会话令牌"| HTTP["Gin + net/http"]
  HTTP --> Identity["/api/v1 会话校验"]
  Identity --> Handler["projects/httpapi"]
  Handler --> Core["projects.Service"]
  Core --> Port["projects.Repository"]
  PG["projects/postgres"] -.->|实现| Port
  PG --> Pool["database/sql + pgx"]
  Pool --> DB[("PostgreSQL")]
  Migrator["cmd/migrate + Goose"] -->|独立执行迁移| DB
```

[登录中间件](backend/internal/app/session.go)通过 [identity](backend/internal/platform/identity/) 验证 Clerk 会话，将用户 ID 和配置决定的所有者状态保存在请求上下文。每个部署只有一个工作区。[项目模块](backend/internal/modules/projects/shares.go)管理邀请和访问权限，查询先按账号过滤再分页，领取时用一次条件更新绑定用户并清除邀请摘要。

以修改项目为例，HTTP 层解析版本号，服务校验名称，仓储用同一条 SQL 检查编辑权限、比较版本并更新数据。重名和版本冲突都返回 409，前端通过 `type` 选择提示。可顺序阅读 [接口](backend/internal/modules/projects/httpapi/handler.go)、[业务规则](backend/internal/modules/projects/service.go)、[仓储](backend/internal/modules/projects/postgres/repository.go) 和 [并发测试](backend/tests/api/projects_test.go)。

Gin 路由由 [internal/app](backend/internal/app/router.go) 组装。服务端沿用 `net/http` 生命周期和已有的请求日志、超时及异常恢复。[OpenAPI](backend/internal/app/openapi.yaml) 随二进制发布，修改接口时同步维护。路由与文档的方法和路径由[对照测试](backend/internal/app/docs_test.go)检查。

## 增加第二个业务时如何做决定

| 遇到的问题 | 在本仓库的做法 | 什么时候再拓展 |
| --- | --- | --- |
| 订单需要确认项目是否存在 | 在订单侧定义所需的查询接口，在 `internal/app` 接线。订单模块不直接引入项目的 PostgreSQL 实现 | 存在跨模块强一致性要求时，先确定事务和约束由谁维护 |
| 一个用例同时更新订单和明细 | 由用例确定提交范围，仓储在同一个事务中执行，失败时整体回滚 | 多个仓储反复共享事务时才提取公共事务封装 |
| 订单提交后需可靠发送通知 | 区分允许丢失的通知和必须交付的任务。后者可评估同事务入队，消费者按业务键去重 | 出现重试、积压或独立扩容需求时，再增加 worker 和监控 |
| 大表增加必填列或索引 | 评估锁等待、新旧程序兼容性、历史数据回填和回退损失。在一次性库先验证迁移 | 上线前用有代表性的数据量测量耗时。当前迁移命令整次调用只有两分钟 |

## 从开源项目看具体代码

| 参考项目 | 建议先读 | 与当前项目的对应关系 |
| --- | --- | --- |
| [Ardan Labs Service](https://github.com/ardanlabs/service) | [HTTP 应用层](https://github.com/ardanlabs/service/blob/1bb579cbba7d380ec1e92395da31e9f651f270f7/app/domain/userapp/userapp.go) 和 [用户业务包](https://github.com/ardanlabs/service/blob/1bb579cbba7d380ec1e92395da31e9f651f270f7/business/domain/userbus/userbus.go) | 比较接口输入、错误转换与业务操作各自归属。保留本项目按业务聚合的目录 |
| [Three Dots Labs Wild Workouts](https://github.com/ThreeDotsLabs/wild-workouts-go-ddd-example) | [由业务定义的存储接口](https://github.com/ThreeDotsLabs/wild-workouts-go-ddd-example/blob/8ecfcdf05b1462c4757bd2dcac9086c78e9f7791/internal/trainer/domain/hour/repository.go) | 比较更新回调和本项目的条件更新。复杂状态变更时先定义并发语义 |
| [Gin](https://github.com/gin-gonic/gin) | [绑定与校验](https://gin-gonic.com/en/docs/binding/binding-and-validation/) | Gin 负责路由和参数绑定，HTTP 适配器控制错误状态码和响应格式。项目约定见 [Gin 开发与审查](.agents/skills/go-backend/references/gin.md) |
| [pgx](https://github.com/jackc/pgx) 与 [Goose](https://github.com/pressly/goose) | [stdlib 适配器](https://pkg.go.dev/github.com/jackc/pgx/v5/stdlib) 和 [SQL 文件注解](https://pressly.github.io/goose/reference/annotations/) | 运行时复用连接池。迁移单独构建，SQL 嵌入二进制 |
| [River](https://github.com/riverqueue/river) | [事务内入队](https://riverqueue.com/docs/transactional-enqueueing) | 供将来评估可靠后台任务。当前项目没有引入队列 |

## 本地检查

下列命令在 `lim-tools/` 根目录执行。

```bash
go run .agents/skills/go-backend/scripts/check-boundaries.go
.agents/skills/pg-migrations/scripts/rehearse.sh
```

第一条检查当前构建下 `backend/internal/` 非测试包的直接导入关系。它可以发现业务层导入 HTTP 框架、公共组件依赖业务、跨模块依赖存储实现等问题。涉及数据库所有权、事务和行为的判断仍需看代码及测试。

第二条会启动仅供本次使用的 PostgreSQL，验证迁移重放、最近一条回退、重新升级及接口集成测试，然后清理实例。需要 Go、Bash 和 PostgreSQL 服务端工具。它会执行仓库中的迁移和测试代码，请先确认待执行内容可信。若只需要阅读，直接打开 [迁移审查步骤](.agents/skills/pg-migrations/SKILL.md)。

另有 [分页执行计划实验](.agents/skills/supabase-postgres-best-practices/references/projects.md)，用临时表对比 OFFSET 和游标分页。比较下层节点的实际行数和缓冲区读写，再决定是否加索引。

## 官方文档速查

- Go 服务端布局与代码审查可查 [模块组织](https://go.dev/doc/modules/layout#server-project) 和 [Go Code Review Comments](https://go.dev/wiki/CodeReviewComments)。
- 数据访问可查 [事务](https://go.dev/doc/database/execute-transactions)、[连接池](https://go.dev/doc/database/manage-connections)、[取消操作](https://go.dev/doc/database/cancel-operations) 和 [竞态检测](https://go.dev/doc/articles/race_detector)。
- PostgreSQL 18 的并发问题可查 [事务隔离](https://www.postgresql.org/docs/18/transaction-iso.html)、[显式锁](https://www.postgresql.org/docs/18/explicit-locking.html) 和 [约束](https://www.postgresql.org/docs/18/ddl-constraints.html)。
- PostgreSQL 18 的性能与发布问题可查 [执行计划](https://www.postgresql.org/docs/18/using-explain.html)、[多列索引](https://www.postgresql.org/docs/18/indexes-multicolumn.html)、[并发建索引](https://www.postgresql.org/docs/18/sql-createindex.html) 和 [索引状态](https://www.postgresql.org/docs/18/catalog-pg-index.html)。

## 技能来源与维护

按 [Codex 项目技能位置](https://developers.openai.com/codex/skills/) 放置在根目录的 `.agents/skills/`。下表记录参考版本。更新时先复核上游差异、项目版本和许可证，再替换需要的片段。

| 本地技能 | 来源 | 本地适配 |
| --- | --- | --- |
| [go-backend](.agents/skills/go-backend/SKILL.md) | [spf13/go-skills · 383c2f8](https://github.com/spf13/go-skills/tree/383c2f8916313b7f1260a6d15d92a468e4ecc89e/go) · [MIT](.agents/skills/go-backend/LICENSE) | 选用 HTTP、日志及测试示例，结合 Gin 官方文档补充本项目的接口约定与依赖检查 |
| [pg-migrations](.agents/skills/pg-migrations/SKILL.md) | 本项目编写，依据 PostgreSQL 18、Goose 和本地迁移机制 | 审查 DDL、回退与中断风险，提供独立演练脚本 |
| [supabase-postgres-best-practices](.agents/skills/supabase-postgres-best-practices/SKILL.md) | [supabase/agent-skills · c9be0e9](https://github.com/supabase/agent-skills/tree/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices) · [MIT](.agents/skills/supabase-postgres-best-practices/LICENSE) | 精选 SQL 示例并补充 PG 18 条件、Go 连接池和可复现实验。无需 Supabase 账号 |
