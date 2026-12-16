# 表驱动测试与并发验证

改编自 [spf13/go-skills 的测试示例](https://github.com/spf13/go-skills/blob/383c2f8916313b7f1260a6d15d92a468e4ecc89e/go/references/testing.md)。测试放在最能暴露问题的位置。

## 业务规则

在 `package projects` 下，可以用表驱动测试表达边界值和预期错误。已有用例见 [service_test.go](../../../../backend/internal/modules/projects/service_test.go)。

```go
func TestNameExamples(t *testing.T) {
    tests := []struct {
        input string
        want string
        err error
    }{
        {"  示例  ", "示例", nil},
        {"  ", "", ErrInvalidName},
        {"x\x00y", "", ErrInvalidName},
    }
    for _, tt := range tests {
        t.Run(tt.input, func(t *testing.T) {
            got, err := normalizeName(tt.input)
            if got != tt.want || !errors.Is(err, tt.err) {
                t.Fatalf("got %q, %v, want %q, %v", got, err, tt.want, tt.err)
            }
        })
    }
}
```

## 并发与数据库

使用通道或同步原语控制两个请求的先后关系。纯内存逻辑的超时测试可以用 `testing/synctest` 的虚拟时钟。

```go
func TestTimeout(t *testing.T) {
    synctest.Test(t, func(t *testing.T) {
        ctx, cancel := context.WithTimeout(t.Context(), time.Second)
        defer cancel()
        time.Sleep(2 * time.Second)
        if !errors.Is(ctx.Err(), context.DeadlineExceeded) {
            t.Fatal("expected timeout")
        }
    })
}
```

数据库集成测试使用真实时钟和独立数据库。参考 [同一版本并发写入](../../../../backend/tests/api/projects_test.go) 和 [隔离 schema](../../../../backend/tests/api/postgres_test.go)。手写替身能验证协议是否一致，真实数据库才能覆盖 SQL、约束和锁行为。通过 `t.Helper()` 把断言失败位置指向调用方。
