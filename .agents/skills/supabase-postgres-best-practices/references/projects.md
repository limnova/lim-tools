# 用 projects 理解分页和索引

仓储以 `id > $1 ORDER BY id LIMIT $2` 翻页。主键已有 B-tree 索引，通常可以从游标处定位，再按顺序读取。先检查真实计划，避免额外建立一份相同的 id 索引。唯一名称约束同样已有对应索引。按主键找到一行后再比较版本通常足够，额外的 `(id, version)` 索引会增加版本更新成本。

使用 `limit + 1` 判断下一页，游标取最后一条已返回记录。改为按创建时间倒序时，为相同时间戳提供稳定的次序。

```sql
SELECT id, name, created_at FROM projects
WHERE (created_at, id) < ($1, $2)
ORDER BY created_at DESC, id DESC
LIMIT $3;
```

游标包含两个字段，首页省略范围条件。这个次序可评估 `(created_at, id)` B-tree 反向扫描。排序列允许 NULL 或方向混合时需重新设计比较方式。不同请求可看到不同的已提交数据，跨页一致性要求高的导出任务还需要单独的快照策略。

## 可复现的小实验

[分页执行计划实验](pagination.sql) 在专用测试库中创建临时表，用 5 万条合成记录比较两个等价查询。仅在本项目的开发库脚本已启动、允许进行测试时运行。以下命令从仓库根目录执行。

```bash
psql -X -h "${XDG_DATA_HOME:-$HOME/.local/share}/react-demo" -p 54329 \
  -U react_demo -d react_demo_test \
  -f .agents/skills/supabase-postgres-best-practices/references/pagination.sql
```

比较最外层 Limit 返回的行数和下层节点实际读取的行数，查看扫描条件与缓冲区。结果仅代表该数据集。连续 ID 使本例两个查询等价，线上有删除和序列间隙，不能由页码推算 ID。

## PostgreSQL 18 复核要点

- [多列索引](https://www.postgresql.org/docs/18/indexes-multicolumn.html) 可能使用 skip scan。缺少前导列条件时，要结合不同值的数量和实际计划判断。
- [覆盖索引](https://www.postgresql.org/docs/18/indexes-index-only-scans.html) 能否避免回表还受可见性映射影响。查看 Heap Fetches，再衡量 INCLUDE 带来的索引体积。
- [部分索引](https://www.postgresql.org/docs/18/indexes-partial.html) 要检查查询条件能否推出谓词，尤其留意预编译语句的通用计划。
- [UUID 函数](https://www.postgresql.org/docs/18/functions-uuid.html) 已提供 `uuidv7()`。本项目仍采用 identity 主键。
- [EXPLAIN](https://www.postgresql.org/docs/18/sql-explain.html) 的 ANALYZE 会真正执行查询。不要为观察计划而直接执行线上写操作。
