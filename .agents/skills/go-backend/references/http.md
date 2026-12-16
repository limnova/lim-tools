# HTTP 超时与退出

改编自 [spf13/go-skills 的 HTTP 示例](https://github.com/spf13/go-skills/blob/383c2f8916313b7f1260a6d15d92a468e4ecc89e/go/references/http.md)。本项目已实现 [HTTP 服务生命周期](../../../../backend/internal/app/server.go)，新增接口时直接加入现有路由组。

## 检查超时的作用范围

- `ReadHeaderTimeout` 限制读取请求头的时间。正文大小、读取时限和业务执行时限要分别检查。
- `WriteTimeout` 限制写响应的时限。昂贵的数据库操作仍需接收调用方的 `ctx`，通过 `QueryContext` 等方法传播取消。
- 对于流式响应，另行核对写超时、客户端断开及退出通知。不要为单个长请求关闭整个服务的超时。

## 单独给退出阶段留时间

启动时通过 `signal.NotifyContext` 监听信号。停止信号触发后，原上下文已经取消。可以用下面的模式等待进行中的请求结束。调用方应处理返回错误，并在响应排空后关闭数据库连接池。

```go
func drain(srv *http.Server) error {
    ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
    defer cancel()
    if err := srv.Shutdown(ctx); err != nil {
        _ = srv.Close()
        return err
    }
    return nil
}
```

可在 `backend/` 运行 `go test -count=1 -run TestShutdownDrainsActiveRequest ./internal/app`。测试通过通道确认停止期间请求仍能完成。
