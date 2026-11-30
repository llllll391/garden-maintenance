USE garden_maintenance;
CREATE INDEX idx_record_start ON work_record (start_at);
-- 恢复索引后再次执行（验证耗时与执行计划回到索引范围扫描）
EXPLAIN ANALYZE
SELECT COUNT(*) AS 作业记录数, ROUND(AVG(work_hours),2) AS 平均工时
  FROM work_record
 WHERE start_at >= '2026-10-01' AND start_at < '2026-11-01';
