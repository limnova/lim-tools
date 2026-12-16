# PostgreSQL 集成测试

复用[现有 API 测试](../../../../../backend/tests/api/postgres_test.go)和[本地测试库](../../../../../backend/README.md)。先确认测试库专供自动化测试使用。

1. 在 `backend/` 执行 `./scripts/dev-db.sh test`，或在已经设置 `REACT_DEMO_TEST_DATABASE_URL` 的环境中运行 `go test -v -count=1 -run '^TestPostgres$' ./tests/api`。未提供连接串时该用例会跳过。
2. 沿用用例创建随机 schema、执行迁移、绑定连接和清理资源的流程。表名遵循项目的搜索路径约定，避免写入隔离范围外的对象。
3. 用真实约束验证重复写入、版本冲突和回滚。覆盖并发时以明确的同步点控制顺序，检查响应与数据库最终状态。
4. 需要验证迁移升级、回退和重放时，按[迁移演练](../../../pg-migrations/SKILL.md)使用一次性实例。
