// Run from the project root with go run .agents/skills/go-backend/scripts/check-boundaries.go.
package main

import (
	"fmt"
	"os"
	"os/exec"
	"strings"
)

func main() {
	cmd := exec.Command("go", "list", "-mod=readonly", "-f",
		`{{.Module.Path}} {{.ImportPath}} {{join .Imports " "}}`, "./internal/...")
	if _, err := os.Stat("backend/go.mod"); err == nil {
		cmd.Dir = "backend"
	}
	cmd.Stderr = os.Stderr
	out, err := cmd.Output()
	if err != nil {
		fmt.Fprintln(os.Stderr, "无法读取 backend 包依赖，请在 lim-tools 根目录运行。", err)
		os.Exit(1)
	}

	packages, problems := 0, 0
	for line := range strings.Lines(string(out)) {
		fields := strings.Fields(line)
		if len(fields) < 2 {
			continue
		}
		packages++
		root, from := fields[0]+"/", fields[1]
		for _, to := range fields[2:] {
			if why := violation(strings.TrimPrefix(from, root), strings.TrimPrefix(to, root)); why != "" {
				fmt.Fprintf(os.Stderr, "%s -> %s  %s\n", from, to, why)
				problems++
			}
		}
	}
	fmt.Printf("检查 %d 个 Go 包，发现 %d 个依赖边界问题。\n", packages, problems)
	if problems != 0 || packages == 0 {
		os.Exit(1)
	}
}

func within(path, prefix string) bool {
	return path == prefix || strings.HasPrefix(path, prefix+"/")
}

func violation(from, to string) string {
	const modules = "internal/modules/"
	if within(from, "internal/platform") && (strings.HasPrefix(to, modules) || within(to, "internal/app")) {
		return "公共基础设施依赖了具体业务或应用组装层"
	}
	src, ok := strings.CutPrefix(from, modules)
	if !ok {
		return ""
	}
	if within(to, "internal/app") {
		return "业务模块反向依赖应用组装层"
	}
	domain, local, _ := strings.Cut(src, "/")
	if target, ok := strings.CutPrefix(to, modules); ok {
		other, part, _ := strings.Cut(target, "/")
		for _, adapter := range []string{"httpapi", "postgres"} {
			if within(part, adapter) && (domain != other || !within(local, adapter)) {
				return "模块直接依赖了其他适配器，检查接口归属和依赖注入"
			}
		}
	}
	if !within(local, "httpapi") && !within(local, "postgres") {
		for _, infra := range []string{"net/http", "database/sql", "github.com/jackc/pgx", "github.com/gin-gonic/gin", "internal/platform/httpx", "internal/platform/database"} {
			if within(to, infra) {
				return "业务规则包引入了 HTTP 或数据库实现"
			}
		}
	}
	return ""
}
