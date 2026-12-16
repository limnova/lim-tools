# 关联数据与 N+1 查询

假设用户列表还要显示每位用户的订单。先查出一页用户，再循环查询每个人的订单，访问数据库的次数就会随页大小增加。可以按这一页的 ID 一次读取明细。

```sql
SELECT id, name FROM users
WHERE active AND id > $1
ORDER BY id LIMIT $2;
```

```sql
SELECT id, user_id, total FROM orders
WHERE user_id = ANY($1::bigint[])
ORDER BY user_id, id;
```

第二条 SQL 的参数是当前页实际返回给客户端的用户 ID 列表。上层按 user_id 归组，保留没有订单的用户。单页明细量很大时，应评估只返回汇总值或对明细独立分页。

也可以先在子查询中圈定一页用户再执行 LEFT JOIN。若在一对多联接后直接使用 LIMIT，可能截断某人的订单。两条独立查询对一致性有要求时，核对 [事务快照语义](https://www.postgresql.org/docs/18/transaction-iso.html)。

改编自 [Supabase 的 N+1 示例](https://github.com/supabase/agent-skills/blob/c9be0e931b7930f7d02126d04774d904c381e7d7/skills/supabase-postgres-best-practices/references/data-n-plus-one.md)。
