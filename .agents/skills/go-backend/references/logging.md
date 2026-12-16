# 结构化日志

改编自 [spf13/go-skills 的 slog 示例](https://github.com/spf13/go-skills/blob/383c2f8916313b7f1260a6d15d92a468e4ecc89e/go/references/logging.md)。本项目的 [HTTP 中间件](../../../../backend/internal/platform/httpx/middleware.go) 已生成请求 ID、设置响应头和记录耗时。

业务接口可从上下文取得现有日志，在能判断如何处理错误的边界记录一次。以下例子适用于可公开的项目 ID 和已确认可记录的错误。

```go
func recordUpdateFailure(ctx context.Context, id int64, err error) {
    logger := httpx.Logger(ctx).With("operation", "projects.rename", "project_id", id)
    switch {
    case errors.Is(err, context.Canceled):
        logger.Debug("request canceled")
    case errors.Is(err, context.DeadlineExceeded):
        logger.Warn("project update timed out")
    default:
        logger.Error("project update failed", "error", err)
    }
}
```

日志中用路由模板定位入口。数据库连接串、完整请求体和查询参数可能包含敏感数据。预期内的名称重复或版本冲突由接口返回 409，可通过 `request_id` 与访问日志关联。
