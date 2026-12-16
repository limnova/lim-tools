# 多消费者领取任务

当多个消费者需要从同一张表领取待处理任务时，`FOR UPDATE SKIP LOCKED` 允许各消费者跳过被其他事务锁定的行。可以把选取和更新合成一条语句。

```sql
UPDATE jobs
SET status = 'processing', worker_id = $1, started_at = now()
WHERE id = (
    SELECT id FROM jobs
    WHERE status = 'pending'
    ORDER BY created_at, id LIMIT 1
    FOR UPDATE SKIP LOCKED
)
RETURNING id, worker_id, started_at;
```

- 未返回行可能意味着当前候选行都被锁定。普通列表和需要完整快照的报表不适合使用此模式。
- 领取后尽快提交，再执行耗时工作。若消费者中断，需要处理租约过期、重新领取、重复副作用和旧消费者误提交的问题。
- 这段示例解释数据库行为。当前项目还没有 jobs 表或 worker。

改编自 [Supabase 的队列领取示例](https://github.com/supabase/agent-skills/blob/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices/references/lock-skip-locked.md)。详见 [PostgreSQL SELECT](https://www.postgresql.org/docs/18/sql-select.html#SQL-FOR-UPDATE-SHARE)。
