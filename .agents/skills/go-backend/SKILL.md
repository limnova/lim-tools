---
name: go-backend
description: 在 backend 开发和审查 Go 业务模块、Gin 路由与中间件、请求校验、OpenAPI 和依赖边界，处理错误映射、并发取消、竞态、单元测试和集成测试。
license: MIT
metadata:
  upstream: "spf13/go-skills/go"
  revision: "383c2f8916313b7f1260a6d15d92a468e4ecc89e"
---

# Go 业务模块

先看 [模块开发指南](../../../backend/docs/modules.md) 和 [go.mod](../../../backend/go.mod)。以模块声明的 Go 版本为兼容下限。项目有 API 和迁移两个入口，保留 `cmd/` 与 `internal/` 的布局。

## 跟踪改动

- 新需求先沿一条真实请求追踪。项目示例从 [router.go](../../../backend/internal/app/router.go) 进入 [httpapi](../../../backend/internal/modules/projects/httpapi/handler.go)，经过 [service.go](../../../backend/internal/modules/projects/service.go) 调用 [Repository](../../../backend/internal/modules/projects/project.go)，由 [postgres](../../../backend/internal/modules/projects/postgres/repository.go) 实现。
- 业务规则归功能模块所有。让需要持久化的业务代码定义小接口，构造函数返回具体实现。跨模块调用先明确谁拥有数据和一致性边界。新进程、消息队列或额外抽象应解决当前可描述的问题。
- 改动 HTTP 接口时查阅 [Gin 开发与审查](references/gin.md)。业务模块的 `httpapi` 负责注册路由和转换请求，`internal/app` 组装路由组。将 `c.Request.Context()` 传给业务方法。仓储映射数据库错误，接口层只返回可公开的信息。
- SQL 调用沿用 pgx 的 `database/sql` 适配层。涉及跨语句原子性时，明确一次提交所覆盖的业务操作，事务内共享同一个 `*sql.Tx`。写入并发条件放在数据库语句或约束里，使用真实 PostgreSQL 测试竞争结果。

## 验证

从项目根目录运行适配本次工作的检查。

```bash
go run .agents/skills/go-backend/scripts/check-boundaries.go
(cd backend && go vet ./... && go test -count=1 ./...)
```

第一条用 `go list` 检查当前构建配置下非测试包的直接依赖。出现违规时先看具体导入关系，评估应在哪一侧定义接口。它不检查 SQL 访问了谁的表，也不判断事务语义。改动接口时同步维护 [OpenAPI](../../../backend/internal/app/openapi.yaml)，核对调用方和 HTTP 测试。

数据库集成测试需专用实例。已启动本地测试库时可执行 `backend/scripts/dev-db.sh test`。普通的 `go test` 未配置专用测试库时会跳过 PostgreSQL 测试。并发改动在支持的环境中加 `-race`。交付时指出实际覆盖的路径和未验证部分。

## 按任务查阅

示例中的第三方依赖和测试工具按需选用。项目配置以 go.mod、现有测试和[本地启动指南](../../../backend/README.md)为准。

- **可读性**。检查[条件、零值与传参](references/style/details.md)。保留短路求值顺序、JSON 空值语义和锁的所有权。
- **错误**。根据调用方的分支[定义错误](references/errors/error-creation.md)，[包装时](references/errors/error-wrapping.md)保留必要的错误链，用 `errors.Is` 或 `errors.As` 判断类别。检查[资源清理和回退](references/errors/error-handling.md)，按[日志约定](references/logging.md)脱敏并避免重复记录。
- **并发**。检查[HTTP 超时和退出](references/http.md)、[通道关闭与取消](references/concurrency/channels-and-select.md)和[锁的范围](references/concurrency/sync-primitives.md)。结合[数据库连接池](../../../backend/internal/platform/database/postgres.go)设置[工作池](references/concurrency/pipelines.md)上限，覆盖调用取消、首次失败和超时。
- **测试**。先看[本项目表驱动与并发用例](references/testing.md)。按需查阅[测试示例](references/tests/examples.md)、[辅助函数](references/tests/helpers.md)、[替身](references/tests/mocking.md)和[HTTP 契约](references/tests/http-testing.md)。数据库测试沿用[项目集成流程](references/tests/integration-testing.md)。另见[基准](references/tests/benchmarks.md)和[覆盖率](references/tests/coverage.md)。

示例改编自 [spf13/go-skills](https://github.com/spf13/go-skills/tree/383c2f8916313b7f1260a6d15d92a468e4ecc89e/go)，保留 [MIT 许可](LICENSE)。布局遵循 [Go 服务端项目指南](https://go.dev/doc/modules/layout#server-project) 和当前仓库的模块边界。
