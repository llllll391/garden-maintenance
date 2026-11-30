USE garden_maintenance;
SELECT g.green_name AS 绿地, COUNT(DISTINCT m.monitor_id) AS 监测次数,
       COUNT(DISTINCT c.control_id) AS 防治次数,
       ROUND(COUNT(DISTINCT c.control_id)/COUNT(DISTINCT m.monitor_id)*100,1) AS 防治覆盖率
  FROM pest_monitor m JOIN green_space g ON m.green_id=g.green_id
  LEFT JOIN pest_control c ON c.monitor_id=m.monitor_id
 GROUP BY g.green_name ORDER BY 防治覆盖率;
SELECT m.monitor_id, g.green_name AS 绿地, p.pest_name AS 病虫害
  FROM pest_monitor m JOIN green_space g ON m.green_id=g.green_id
  JOIN pest_category p ON m.pest_id=p.pest_id
 WHERE m.harm_degree='重'
   AND NOT EXISTS (SELECT 1 FROM pest_control c WHERE c.monitor_id=m.monitor_id)
 ORDER BY m.monitor_at DESC;
