# 部分索引

常见场景是用户表保留软删除记录，但登录时只查询活跃记录。先确认已有索引、删除比例以及邮箱是否需要全表唯一。下列 SQL 为候选设计，实际建索引前需评估锁和发布方式。

```sql
CREATE INDEX users_active_email_idx ON users (email)
WHERE deleted_at IS NULL;
```

```sql
SELECT id FROM users
WHERE email = $1 AND deleted_at IS NULL;
```

查询里明确写出 `deleted_at IS NULL`，优化器可以将其与索引谓词匹配。若索引只包含 `status = 'pending'`，而查询中使用 `status = $1`，通用计划通常无法证明谓词成立。应对照实际执行计划。

若 projects 将来增加归档功能，可以对只查询未归档项目的分页路径评估部分索引。先确认实际 SQL 已过滤归档记录，再评估未归档数据比例和主键扫描的开销。若绝大多数项目都未归档，额外的索引可能只有很小收益。

改编自 [Supabase 的部分索引示例](https://github.com/supabase/agent-skills/blob/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices/references/query-partial-indexes.md)。详见 [PostgreSQL 部分索引](https://www.postgresql.org/docs/18/indexes-partial.html)。
