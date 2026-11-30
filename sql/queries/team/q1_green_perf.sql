USE garden_maintenance;
SELECT g.district AS 行政区, COUNT(DISTINCT g.green_id) AS 绿地数, COUNT(o.order_id) AS 工单数,
       SUM(CASE WHEN o.order_status='已验收' THEN 1 ELSE 0 END) AS 已验收数,
       ROUND(SUM(CASE WHEN o.order_status='已验收' THEN 1 ELSE 0 END)/COUNT(o.order_id)*100,2) AS 验收率,
       ROUND(AVG(TIMESTAMPDIFF(HOUR,o.dispatch_at,o.finish_at)),1) AS 平均完工时长
  FROM green_space g JOIN work_order o ON o.green_id=g.green_id JOIN team t ON t.team_id=o.team_id
 GROUP BY g.district ORDER BY 验收率 DESC;
