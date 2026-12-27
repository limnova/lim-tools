# lim-tools

[frontend](frontend/) 是 Vite + Ant Design 前端，通过 `/api` 访问 [backend](backend/) 的 Go 服务。[solution-designs](solution-designs/) 是独立的 Next.js 示例站，可单独运行。

## 架构与开发技能

[架构指南](ARCHITECTURE.md) 说明模块边界、如何扩展业务、参考过的开源项目及选型依据。[AGENTS.md](AGENTS.md) 是仓库内的协作入口。三个子项目通过相对链接复用根目录的 [.agents/skills/](.agents/skills/README.md)。从 lim-tools 或任一子项目根目录启动 Codex，可用以下提示调用项目技能。

| 技能 | 调用示例 |
| --- | --- |
| [Ant Design](.agents/skills/ant-design/SKILL.md) | `$ant-design 检查 frontend 表格分页和主题用法` |
| [Next.js 页面验证](.agents/skills/next-dev-loop/SKILL.md) | `$next-dev-loop 验证 solution-designs 在手机上的搜索和导航` |
| [Go 后端开发](.agents/skills/go-backend/SKILL.md) | `$go-backend 检查 Gin 接口的参数校验、OpenAPI 和跨模块依赖` |
| [PG 迁移](.agents/skills/pg-migrations/SKILL.md) | `$pg-migrations 审查待发布的迁移，在一次性实例演练升级和回退` |
| [PG 查询与索引](.agents/skills/supabase-postgres-best-practices/SKILL.md) | `$supabase-postgres-best-practices 分析项目分页查询是否还需要新索引` |

## CI 和发布

前端、后端、示例站各自检查发往 `main` 的提交和拉取请求。单独推送子仓库不会部署。主仓库的 [Lim Tools CI/CD](https://github.com/limnova/lim-tools/actions/workflows/release.yml) 检出三个子模块记录的提交，运行数据库、迁移、浏览器测试和构建。拉取请求只检查，主仓库 `main` 检查通过后自动发布。

1. 先在变更的子仓库提交并推送，确认其 CI 通过。
2. 在主仓库用 `git diff --submodule=log` 核对版本，只暂存本次需要更新的子模块指针。例如更新前端时执行 `git add frontend`，再提交并推送主仓库。
3. 在 Actions 页的 `deploy` 任务查看发布结果。需要重发当前版本时选择 **Run workflow** 并使用 `main`。要发布旧版本，请回退主仓库中的子模块指针并重新走检查。

示例站在临时副本中导出，开发配置保持不变。服务器在迁移前备份数据库，并在切换后检查私有工作区、API 和公开页面。若健康检查失败，自动恢复上一版应用。数据库不会自动执行 `down`，请保持迁移向后兼容。

## 后端

[backend/](backend/) 使用 Go、Gin 和 PostgreSQL。业务按模块划分，可从 [projects 示例](backend/internal/modules/projects/) 开始了解接口、业务规则和数据访问。

要保留数据，请先确定自己的 Clerk 用户 ID，并按[后端启动指南](backend/README.md)配置登录。本机已安装 PostgreSQL 服务端工具时，可从项目根目录运行以下命令。

```bash
cd backend
./scripts/dev-db.sh start
# 检查 backend/.env 中的目标库，补齐 Clerk 公钥、签发地址、所有者 ID 和前端来源
go run ./cmd/migrate up
go run ./cmd/api
```

打开 [接口文档](http://127.0.0.1:8080/docs) 调试接口。使用其他 PostgreSQL 实例时，先阅读 [后端启动与测试指南](backend/README.md)。新增业务模块可参考 [模块开发指南](backend/docs/modules.md)。

## 前端

前端位于 [frontend/](frontend/)，使用 Vite、React、TypeScript 和 Ant Design。

首次使用自己的账号时，将 Clerk Publishable Key 填入 `frontend/.env.local` 的 `VITE_CLERK_PUBLISHABLE_KEY`，再在项目根目录运行以下命令。

```bash
cd frontend
npm ci
npm run dev
```

打开终端显示的地址，编辑 [frontend/src/App.tsx](frontend/src/App.tsx) 即可查看页面更新。
依赖安装后，也可以在项目根目录运行 `npm --prefix frontend run dev` 启动前端。

在 `frontend/` 目录下还可以使用以下命令。

- `npm run lint` 使用 Oxlint 检查代码。
- `npm run build` 运行 TypeScript 类型检查并构建到 `dist/`。
- `npm run preview` 在本地预览构建结果。

应用入口为 [frontend/src/main.tsx](frontend/src/main.tsx)，其中已通过 `ConfigProvider` 将 Ant Design 组件语言设为简体中文。

登录后的组件通过 [useSession](frontend/src/auth/session.ts) 获取 [API 客户端](frontend/src/projects/api.ts)，每次请求附带当前会话的 Bearer 令牌。Go 服务验证签名和来源，按项目校验权限。

代理默认指向 `http://127.0.0.1:8080`。如需更换地址，启动 Vite 前设置环境变量 `REACT_DEMO_API_TARGET`。生产部署时需要由网关或反向代理转发 `/api`。

## Next.js 示例站

在 [solution-designs](solution-designs/README.md) 目录中使用 pnpm。首次运行先执行 `pnpm install --frozen-lockfile`，再执行 `pnpm dev`。页面使用本地静态内容，无需启动 Go 或数据库。

父目录下的共享技能独立于该子仓库。仅克隆子仓库时可按应用自身的 AGENTS.md 开发。若要恢复工作区共享入口，确认父目录有 `.agents/skills` 且子目录没有同名文件，再从 lim-tools 运行 `ln -s ../.agents solution-designs/.agents`。
