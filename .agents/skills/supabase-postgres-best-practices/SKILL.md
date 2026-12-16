---
name: supabase-postgres-best-practices
description: 在 lim-tools 中审查 PostgreSQL、Postgres 或 PG 的 SQL、慢查询、EXPLAIN、索引、游标分页、锁竞争及连接池。适合结合 Go 仓储与 PostgreSQL 18 的实际约束分析性能和正确性。需要改表或部署迁移时另看 pg-migrations。
license: MIT
metadata:
  upstream: "supabase/agent-skills"
  upstream_version: "1.1.1"
  revision: "c9be0e931b7930f7d02126d04774d904c381e7d7"
---

# PostgreSQL 查询审查

这是 [Supabase 开源技能](https://github.com/supabase/agent-skills/tree/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices) 的本项目适配版，保留 [MIT 许可](LICENSE)。环境为自管 PostgreSQL 与 Go 的 pgx/stdlib，按实际安装的扩展、角色和版本判断可用特性。

## 从查询出发

1. 读 [迁移](../../../backend/migrations/)、[仓储](../../../backend/internal/modules/projects/postgres/repository.go) 和调用处，列出参数类型、返回列、排序、限制行数、唯一性与并发要求。先核对已有索引。表很小或需要大部分数据时，顺序扫描可能更合适。
2. 能拿到计划时先看 `EXPLAIN`，结合代表性参数检查估算行数、过滤、循环、排序、缓冲区、回表次数。区分索引条件和额外过滤，比较变更前后的计划和写入成本。没有代表性数据时将优化作为待验证建议。
3. `EXPLAIN ANALYZE` 会执行语句。只在获准且适合的环境执行，特别留意数据修改、函数副作用和长时间持锁。不要将真实数据、连接串或敏感查询参数写入报告。
4. 写操作核对参数绑定、事务范围、唯一约束及冲突路径。项目修改或删除要在同一语句比较 `id` 与 `version`。重名和版本冲突对应两种不同的 409 类型。遇到并发问题，复核锁顺序和事务边界后再评估有限重试。
5. 连接耗尽先核对 [连接池](../../../backend/internal/platform/database/postgres.go) 的 `DB.Stats()`、等待、长事务与未释放的结果集。结合实例数、其他服务和数据库可用连接计算总预算，避免直接套用固定池大小。

## 选择参考

| 问题 | 按需阅读 |
| --- | --- |
| 现有列表要不要新索引，怎样解释计划 | [项目分页与索引判断](references/projects.md) |
| 按状态过滤、软删除 | [部分索引](references/query-partial-indexes.md) |
| 列表附带关联数据 | [批量查询和 N+1](references/data-n-plus-one.md) |
| 业务允许插入或更新 | [ON CONFLICT](references/data-upsert.md) |
| 多个消费者争抢任务 | [SKIP LOCKED](references/lock-skip-locked.md) |

交付时说明证据、待验证条件、最小改动和可能代价。若要实际建索引，另评估迁移的锁与发布窗口。此技能本身不授予改库权限。

## 其他 PostgreSQL 场景

从 solution-designs 合并的 [Supabase 资料索引](references/upstream/guide.md) 保留了独立主题。优先使用上面的项目示例。涉及扩展、角色、连接模式时，先确认本地 PostgreSQL 配置。

- [复合索引](references/upstream/references/query-composite-indexes.md)、[覆盖索引](references/upstream/references/query-covering-indexes.md)、[执行计划](references/upstream/references/monitor-explain-analyze.md)
- [连接池](references/upstream/references/conn-pooling.md)、[死锁预防](references/upstream/references/lock-deadlock-prevention.md)、[事务时长](references/upstream/references/lock-short-transactions.md)
- [外键索引](references/upstream/references/schema-foreign-key-indexes.md)、[权限](references/upstream/references/security-privileges.md)、[行级安全](references/upstream/references/security-rls-basics.md)
- [批量插入](references/upstream/references/data-batch-inserts.md)、[JSONB 索引](references/upstream/references/advanced-jsonb-indexing.md)、[全文搜索](references/upstream/references/advanced-full-text-search.md)
