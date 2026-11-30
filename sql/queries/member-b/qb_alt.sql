USE garden_maintenance;

-- 需求1 重度监测但未防治的绿地：写法B LEFT JOIN ... IS NULL
SELECT m.monitor_id AS 记录号, g.green_name AS 绿地, p.pest_name AS 病虫害
  FROM pest_monitor m
  JOIN green_space g ON m.green_id=g.green_id
  JOIN pest_category p ON m.pest_id=p.pest_id
  LEFT JOIN pest_control c ON c.monitor_id=m.monitor_id
 WHERE m.harm_degree='重' AND c.control_id IS NULL
 ORDER BY m.monitor_at DESC LIMIT 8;
-- 需求2 各绿地用水与再生水替代率：写法B 两个标量子查询相除
SELECT g.green_name AS 绿地,
       (SELECT ROUND(SUM(r.water_volume),2) FROM irrigation_facility f
          JOIN irrigation_record r ON r.facility_id=f.facility_id WHERE f.green_id=g.green_id) AS 用水量,
       (SELECT ROUND(SUM(CASE WHEN r.water_source='再生水' THEN r.water_volume ELSE 0 END)
                     /NULLIF(SUM(r.water_volume),0)*100,1)
          FROM irrigation_facility f JOIN irrigation_record r ON r.facility_id=f.facility_id
         WHERE f.green_id=g.green_id) AS 再生水替代率
  FROM green_space g
 WHERE EXISTS (SELECT 1 FROM irrigation_facility f WHERE f.green_id=g.green_id)
 ORDER BY 再生水替代率 DESC LIMIT 6;
-- 需求3 监测覆盖率：写法B 相关子查询计数
SELECT g.green_name AS 绿地,
       (SELECT COUNT(*) FROM pest_monitor m WHERE m.green_id=g.green_id) AS 监测次数,
       (SELECT COUNT(*) FROM pest_control c JOIN pest_monitor m2 ON c.monitor_id=m2.monitor_id
         WHERE m2.green_id=g.green_id) AS 防治次数
  FROM green_space g
 WHERE EXISTS (SELECT 1 FROM pest_monitor m WHERE m.green_id=g.green_id)
 ORDER BY 监测次数 DESC LIMIT 6;
