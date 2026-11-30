USE garden_maintenance;
-- 优化前：存在 start_at 单列索引，按月份范围聚合走索引范围扫描
EXPLAIN ANALYZE
SELECT COUNT(*) AS 作业记录数, ROUND(AVG(work_hours),2) AS 平均工时
  FROM work_record
 WHERE start_at >= '2026-10-01' AND start_at < '2026-11-01';
