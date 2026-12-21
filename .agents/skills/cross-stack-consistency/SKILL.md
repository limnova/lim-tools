---
name: cross-stack-consistency
description: 审查或修改 lim-tools 的 Go 后端、Vite React 前端和 Next.js 示例，检查业务规则是否单一来源、错误码与校验是否一致、时间与权限边界、旧命名清理以及 JSX 条件和样式写法。
---

# 跨栈一致性

适用于 `backend`（Go/Gin/PostgreSQL）、`frontend`（Vite/React/Ant Design/TanStack Query）和 `solution-designs`（Next.js/Base UI）。通用命名、函数拆分和重构手法见 [clean-code](../clean-code/SKILL.md) 与 [refactoring-patterns](../refactoring-patterns/SKILL.md)，本技能只补充跨层规则。

开始前读根目录 [AGENTS.md](../../../AGENTS.md) 和相关子项目说明。按 [karpathy-guidelines](../karpathy-guidelines/SKILL.md) 控制改动范围，不顺手重构无关代码。

## 审查顺序

1. 用 `rg` 搜索重复字面量：角色和权限值、长度限制、错误 type/URN、环境变量名、路由和查询 key、旧功能名。
2. 沿一条真实请求链路检查：前端 API/状态 → HTTP handler 校验 → Service 规则 → SQL 约束 → 响应封装 → 文档和测试。
3. 记录 `file:line`、影响和最小改法。先补测试，再改行为；跨仓库改动先提交并推送子模块，再更新根仓库的子模块指针。
4. 只改与本次任务直接相关的问题。发现但暂不处理的旧问题，在交付说明中列出。

## 规则

### 1. 业务值和契约只定义一次

- 角色、访问级别、长度限制、分页范围、错误码、路由、查询 key 和配置名必须有唯一权威来源，不在 Go、SQL、前端和文档里各写一份。
- Go 侧用领域常量和具名类型表达角色和访问级别；Service、Repository 和校验共用同一组值。Gin binding tag、SQL CHECK 和 OpenAPI 不能直接引用 Go 常量时，用测试覆盖它们的同步关系。
- 前端从同一份常量或契约派生选项、标签和简单校验，避免出现多套 `isRole`、`ROLE_OPTIONS`、`ROLE_COPY` 各自维护。
- 检查点：`backend/internal/modules/projects/`、`backend/internal/app/openapi.yaml`、`frontend/src/projects/api.ts`、`frontend/src/projects/roles.ts`。

### 2. 错误用机器可读码判断，不用展示文案判断

- 每个失败原因对应稳定的 `type`/`code`，例如 `project-name-taken`、`project-version-conflict`、`share-label-invalid`、`share-role-invalid`。一个 `errors.Is` 分支不要合并多个需要前端区分的原因。
- 前端只根据 `type`/`code`、HTTP 状态和结构化字段分类；不要比较 `error.message` 或中文 `detail`（例如 `message === '项目不存在'` 这类判断应改为错误码）。
- 对外 `Problem` 保留公开 `detail` 和 `errors`，内部 `cause` 只交给日志和错误类型分类。不要向用户渲染未经确认可公开的底层错误字符串。
- 修改错误映射时同步更新 OpenAPI、README、HTTP 测试和前端 API 层。映射集中放在 HTTP 层，例如 `backend/internal/modules/projects/httpapi/handler.go` 的 `writeResult`，不要散落在各处理函数里。

### 3. 校验规则前后端对齐

- 每个领域对象提供一次 `normalize + validate`，Service 的每个入口都调用，例如项目名和邀请备注都检查首尾空白、长度、UTF-8 有效性和 NUL 字符，规则保持一致。
- 长度按 Unicode 码点计算，Go 用 rune，前端用 `Array.from` 或等价方式；不要混用字节长度。项目名、邀请备注、角色和 token 都应校验非法编码和边界值。
- 前端可以做即时反馈，但必须由同一套规则或契约派生；保留一张前后端共享的边界测试表，覆盖空串、首尾空白、超长、非法角色和重复名称。
- OpenAPI 的 `minLength`、`maxLength`、`enum`、`minimum` 和 `additionalProperties` 要反映真实校验。

### 4. 时间统一 UTC，过期状态以服务端为准

- API 和数据库映射统一输出 RFC3339 UTC；同类字段不能一部分 `.UTC()`、另一部分保留本地时区（当前应同时检查 `Project` 和 `Share` 的时间映射）。
- `expiresAt` 这类有效期字段由服务端判断，或返回服务器当前时间/明确的过期标记。前端不要用 `list.dataUpdatedAt`、`Date.now()` 等客户端时间作为权威判断。
- 配置外部边界校验日期字符串是否可解析，避免 `Date.parse` 得到 `NaN` 或无效时间继续参与比较。
- 只有日期的 `YYYY-MM-DD` 必须显式处理时区（按 UTC 解析并格式化，或按本地日期分量处理），不要依赖构建/运行环境的时区。展示时间时注明使用本地时区还是 UTC。
- 测试覆盖跨时区、客户端时钟偏移和无效日期。

### 5. 权限规则固定在唯一一层

- 明确约定由 Service 负责授权，或由 Repository 接收 actor 并在 SQL 中过滤；不要两处各一部分，也不要让某些 Repository 方法默认依赖调用方已经鉴权。
- 如果由 Service 做策略判断，Repository 的方法必须明确只能从已鉴权的 Service 调用，并避免暴露可按 ID 直接绕过检查的方法。
- 修改创建、删除、重命名、分享、修改权限或领取邀请时，补 owner / viewer / editor / 无权限四类身份的表驱动测试，并核对数据库语句自身的过滤条件。
- 跨模块操作先确定数据归属和事务边界，再决定规则放在哪一层。

### 6. 禁止复杂嵌套三元和硬编码条件值

- 不在 JSX 或业务表达式里写嵌套三元、难以阅读的长条件表达式，也不在 JSX 内堆叠魔法字符串、像素值和内联 `style={{...}}` 字面量。
- 状态到文案/图标/样式用查表、早返回、小组件或具名函数；可参考 `ROLE_COPY`、`DIALOG_COPY`、`REMOVAL_COPY` 和 `formItemFeedback` 的写法。
- 布局和视觉值优先来自 Ant Design token、主题变量或命名样式对象；Next 侧重复的任意 Tailwind 值（字号、行高、圆角、间距）提取为 CSS 变量、主题 token 或共享 class 常量。
- 保留简单、清晰的一层条件表达式；复杂分支使用 `if`、`switch` 或查表。

### 7. 路由、URL 和查询 key 集中定义

- 路由路径和页面标题从同一份路由配置或集中的路径助手派生，不要用正则另外解析一遍路由。
- 项目链接、邀请链接等复用路径助手，不在多个组件里重复拼 `window.location.origin`。
- React Query 的 key 使用集中定义的工厂，例如 `queryKeys.lists()`、`queryKeys.project(id)`、`queryKeys.shares(projectId)`；失效查询和缓存更新引用同一工厂。
- Next 侧沿用集中数据来源中的 `href`；e2e 测试从配置读取 `baseURL`，不把主机和端口写死在断言里。

### 8. React 状态、effect 和异步边界保持稳定

- 依赖旧值的 state 更新使用函数式写法：`setIds(current => ...)`，尤其是 localStorage 支撑的星标、最近访问等状态。
- 传给子组件的派生数组/对象在需要作为 effect 依赖时用 memo 或直接传稳定源值；effect 依赖尽量使用基础值。
- 读取最新 props/state 的事件型 effect 逻辑使用 `useEffectEvent`（现有项目已使用 React 19）；不要漏掉监听器、timer 和 RAF 的清理。
- 懒加载和异步边界同时提供加载态、错误态和重试入口；每个懒加载区域有 ErrorBoundary，避免 chunk 加载失败导致整页空白。
- 断点判断考虑首次渲染 `undefined` 的情况，避免移动端先渲染桌面布局再闪烁切换。

### 9. 功能重命名或下线时做全链路清理

- 先搜索旧名字，再清理：环境变量和 `.env.example`、错误 type/URN、数据库角色/库名/表名、数据目录、脚本、Vite 配置、测试、README 和 OpenAPI。
- 当前 `REACT_DEMO_*`、`urn:react-demo:*`、`react_demo*` 和 `react-demo` 数据目录属于历史命名；继续修改这些区域时顺手评估是否迁移。
- 数据库表名/约束名/数据目录不能直接改时，给出兼容迁移或明确的弃用说明，不要留下两套长期并存的名字。

## 修改前检查

- [ ] 是否已有相同业务值、错误码、限制或路径的其他定义？
- [ ] 是否在比较本地化文案而不是错误码？
- [ ] 前后端和 OpenAPI 的约束是否一致？
- [ ] 时间字段是否统一 UTC，有效期是否由服务端判断？
- [ ] 权限判断是否只在一层，并有分角色测试？
- [ ] 新 JSX 是否引入嵌套三元、魔法值或内联样式对象？
- [ ] 路由/URL/query key 是否从集中定义取得？
- [ ] 是否清理了重命名或下线留下的旧名字？

## 验证

按 `AGENTS.md` 执行与改动范围对应的检查：

```bash
# backend/
go vet ./... && go test -count=1 ./...

# 根目录
npm --prefix frontend run lint
npm --prefix frontend run build

# solution-designs/
pnpm lint && pnpm test && pnpm build
```

改动模块边界时从根目录运行 `go run .agents/skills/go-backend/scripts/check-boundaries.go`。改动前端交互时运行 `npm --prefix frontend run test:e2e`；改动 Next.js 交互时运行 `pnpm test:e2e`。只改技能或文档时检查引用链接和 [技能索引](../README.md)。

## 相关技能

- [clean-code](../clean-code/SKILL.md)：命名、函数职责、错误处理和测试可读性。
- [refactoring-patterns](../refactoring-patterns/SKILL.md)：行为保持的拆分和条件简化。
- [go-backend](../go-backend/SKILL.md)：Go 模块边界、Gin、错误映射、OpenAPI 和并发。
- [vercel-react-best-practices](../vercel-react-best-practices/SKILL.md)：React/Next 数据获取、渲染和客户端开销。
- [vercel-composition-patterns](../vercel-composition-patterns/SKILL.md)：组件接口、组合和共享状态。
- [ant-design](../ant-design/SKILL.md)：Ant Design 组件、主题 token 和表单。
- [next-dev-loop](../next-dev-loop/SKILL.md)：Next.js 路由和交互的浏览器验证。
- [karpathy-guidelines](../karpathy-guidelines/SKILL.md)：控制改动范围和验收条件。
