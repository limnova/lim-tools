@AGENTS.md

## Claude Code 技能使用

项目共享技能位于 `.agents/skills/`，索引和适用场景见 [.agents/skills/README.md](.agents/skills/README.md)。`.agents/skills/` 不会被 Claude Code 自动注册为 Skill 工具技能，遇到对应任务时直接读取 `SKILL.md` 及其配套资料，例如：

- Go 后端：`.agents/skills/go-backend/SKILL.md`
- PostgreSQL 迁移：`.agents/skills/pg-migrations/SKILL.md`
- PostgreSQL 查询：`.agents/skills/supabase-postgres-best-practices/SKILL.md`
- 前端与 Next.js：`.agents/skills/ant-design/SKILL.md`、`.agents/skills/vercel-react-best-practices/SKILL.md` 等
- 工程质量与架构：`.agents/skills/clean-code/SKILL.md`、`.agents/skills/karpathy-guidelines/SKILL.md` 等

打分或审查类任务优先遵循项目技能中的约定；技能未覆盖的场景再使用 Claude Code 自带能力。

## 提交与推送

- 子模块（`backend`、`frontend`、`solution-designs`）有改动时，先在对应子模块提交并推送，再在根仓库提交并推送更新后的子模块指针。
- 用户要求提交或推送时，处理全部相关仓库的改动，并确认根仓库的子模块指针已同步。
