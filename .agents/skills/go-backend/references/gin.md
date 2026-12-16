# Gin 开发与审查

适用于 `backend/` 的 Gin HTTP 适配器。先读 [路由组装](../../../../backend/internal/app/router.go)、[项目接口](../../../../backend/internal/modules/projects/httpapi/handler.go) 和 [请求测试](../../../../backend/tests/api/projects_test.go)。纯业务或存储改动沿用模块指南。

## 路由和上下文

- `internal/app` 在 `gin.New()` 上组装版本路由组，模块通过 `Register(*gin.RouterGroup, ...)` 挂载相对路径。给已有查询接口增加路由时核对 GET、HEAD、尾斜杠和不支持的方法。应用已有 [HTTP Server](../../../../backend/internal/app/server.go) 管理监听、超时和退出。
- `*gin.Context` 留在 HTTP 层。服务与仓储接收 `c.Request.Context()`，这样请求取消、超时和日志能沿调用链传递。并发任务只捕获所需数据，确实需要读取 Gin 上下文时使用 [只读副本](https://gin-gonic.com/en/docs/middleware/goroutines-inside-a-middleware/)。副本不会延长请求生命周期。由处理请求的 goroutine 写响应。
- 外层 [httpx.Middleware](../../../../backend/internal/platform/httpx/middleware.go) 已负责请求 ID、日志、恢复、超时和跨站写入检查。避免再装一套 Logger 和 Recovery。用 `c.FullPath()` 设置请求日志的路由模板，避免写入原始路径、查询值和请求体。
- 拒绝请求的 Gin 中间件写一次错误响应，调用 `c.Abort()` 后立即 `return`。验证被拒绝的请求没有执行后续处理器。需要读取客户端 IP 时，根据实际入口配置 [可信代理](https://gin-gonic.com/en/docs/server-config/trusted-proxies/)。目前路由禁用转发头信任。

## 输入与错误

- 路径和查询分别使用 `ShouldBindUri`、`ShouldBindQuery`，让处理器控制错误码和响应格式。[Gin 的 Bind 系列](https://gin-gonic.com/en/docs/binding/binding-and-validation/) 在失败时会先写 400。项目接口通过 [httpx.OnlyQuery](../../../../backend/internal/platform/httpx/input.go) 限定允许的查询键，新增参数时同步调整。
- 需要严格 JSON 校验的接口复用 `httpx.BindJSON`，传入新建的请求结构体指针和业务允许的字节数。项目示例上限为 16 KiB，其他业务按实际载荷选择。覆盖空正文、连续 JSON、未知字段、超限和类型错误。
- 请求格式、字段范围在 HTTP 层校验，名称规范化和业务冲突归业务模块。沿用 [Problem](../../../../backend/internal/platform/httpx/problem.go) 的 `application/problem+json` 响应。项目接口区分 400、413、415、422，409 的两种冲突使用稳定的 `type`。返回错误后立即结束处理。

## 契约与验证

- 同步编辑 [openapi.yaml](../../../../backend/internal/app/openapi.yaml)，Gin 的 `:id` 对应 OpenAPI 的 `{id}`。保留现有客户端使用的操作名、字段和状态码。当前两个文档版本共用同一份定义，使用 3.1 专有语法时需处理 3.0 兼容输出。
- 从 `backend/` 运行 `go test -count=1 ./internal/app ./tests/api`。路由对照测试检查方法、路径和操作名存在性。用 [httptest](https://gin-gonic.com/en/docs/testing/) 经过 `app.NewHandler` 验证实际响应、权限、错误与副作用。涉及数据库约束或竞争写入时另用独立 PostgreSQL 实例。
