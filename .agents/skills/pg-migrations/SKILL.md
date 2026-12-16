---
name: pg-migrations
description: 为 lim-tools 设计、审查、演练 PostgreSQL 与 Goose 的表结构变更、约束、数据回填和索引迁移。适用于 DDL、迁移失败、发布兼容性和回退风险。只分析慢 SQL 时使用查询审查技能。
---

# PostgreSQL 迁移

从项目根目录查看 [迁移目录](../../../backend/migrations)、[迁移命令](../../../backend/cmd/migrate/main.go) 和 [集成测试](../../../backend/tests/api/postgres_test.go)。先区分纯审查、改文件、临时演练和实际部署，按用户请求选择范围。

## 编写和审查

1. 确认目标 PostgreSQL 版本、表规模、现有约束、长事务、读写路径和新旧版本共存时间。缺少生产信息时写明假设，不要把空库演练耗时当作上线耗时。
2. 沿用当前迁移编号。已应用的 SQL 通过新的迁移来修正。文件包含 `-- +goose Up` 和 `-- +goose Down`。函数体等含内部语句分隔符的块参照 [Goose 注解](https://pressly.github.io/goose/reference/annotations/) 处理。这里的 SQL 编译进二进制，变更后重新构建。
3. 审查锁和数据影响。大表加必填字段时考虑先允许空值、兼容新旧写入、分批回填，再验证约束并收紧字段。检查 [ALTER TABLE](https://www.postgresql.org/docs/18/sql-altertable.html) 对目标操作的锁和表重写说明。对已有数据分阶段添加外键或 CHECK 可考虑 `NOT VALID` 后单独 `VALIDATE CONSTRAINT`，该选项不适用于唯一约束。
4. 对持续写入的大表评估 [CREATE INDEX CONCURRENTLY](https://www.postgresql.org/docs/18/sql-createindex.html)。它不能在事务块内执行。需要时独立放一个迁移，首行加 `-- +goose NO TRANSACTION`，检查 Up 和 Down 的部分失败情形，以及失败留下的无效索引。复核索引定义和 `pg_index.indisvalid`，同名对象不能证明迁移成功。
5. 回退时列明可能丢失的列、数据或约束，区分应用回退和数据库回退。不可逆操作应明确恢复路径。项目测试通过独立 schema 隔离，注意硬编码 `public.`、数据库级对象及跨 schema 写入会超出该边界。

## 中断与恢复

当前 `cmd/migrate` 整次调用共用两分钟超时，包含连接、等待锁和所有待执行文件。大表建索引前要评估长事务和构建耗时。并发建索引中断后，先对照 `status`、索引定义与有效性，再制定清理和重试方案。迁移仍为 pending 时，直接执行 `down` 可能回退上一条成功迁移。

```sql
SELECT indexrelid::regclass AS index_name, indisready, indisvalid,
       pg_get_indexdef(indexrelid) AS definition
FROM pg_index
WHERE indrelid = 'projects'::regclass;
```

这里以当前 schema 的 projects 表为例。针对实际问题时，先核实库名、schema 和目标表。

## 演练与交付

需要实际验证且允许本地测试时，在根目录执行下面的脚本。先审阅待执行的 SQL 和本地 Go 代码。脚本会执行它们，临时数据库只隔离数据。

```bash
.agents/skills/pg-migrations/scripts/rehearse.sh
```

它会创建仅使用私有套接字的临时 PostgreSQL 实例，验证空库升级、重复升级、回退最近一条、重新升级及项目的 PostgreSQL 接口测试，退出时停止并清理实例。使用本机 Go 和 PostgreSQL 服务端工具，默认查找方式见 [开发库脚本](../../../backend/scripts/dev-db.sh)。若需演练真实数据升级，另用获准的脱敏副本，检查行数、约束、查询计划和锁等待。

汇报验证目标、测试结果、兼容性和残余风险。普通审查或演练不对现有库执行 `up`、`down` 或清理命令。实际部署必须有对应目标与操作的明确授权。
