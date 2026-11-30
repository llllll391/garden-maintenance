USE garden_maintenance;
DROP INDEX idx_record_start ON work_record;
-- 优化对比：删除索引后同一查询退化为全表扫描（10 万行）
EXPLAIN ANALYZE
SELECT COUNT(*) AS 作业记录数, ROUND(AVG(work_hours),2) AS 平均工时
  FROM work_record
 WHERE start_at >= '2026-10-01' AND start_at < '2026-11-01';
