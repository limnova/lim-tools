# 插入冲突时怎么处理

先确定业务遇到重复键时应拒绝、忽略还是覆盖。本项目的项目创建接口会在重名时返回 409，因此应保留唯一约束和现有错误映射。对于允许覆盖的用户偏好，先查询是否存在再决定插入或更新会留下并发窗口，可以在一个语句里处理。

```sql
INSERT INTO settings (user_id, key, value)
VALUES ($1, $2, $3)
ON CONFLICT (user_id, key)
DO UPDATE SET value = excluded.value, updated_at = now()
RETURNING user_id, key, value;
```

这里假定存在匹配 `(user_id, key)` 的唯一约束或唯一索引。业务要求保留第一次记录时可使用 `DO NOTHING`，并处理没有返回行的分支。

```sql
INSERT INTO page_views (page_id, user_id)
VALUES ($1, $2)
ON CONFLICT (page_id, user_id) DO NOTHING;
```

改编自 [Supabase 的 UPSERT 示例](https://github.com/supabase/agent-skills/blob/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices/references/data-upsert.md)。详见 [PostgreSQL INSERT](https://www.postgresql.org/docs/18/sql-insert.html#SQL-ON-CONFLICT)。
