USE garden_maintenance;
SELECT DATE_FORMAT(m.monitor_at,'%Y-%m') AS 月份, p.pest_name AS 病虫害, COUNT(*) AS 监测次数,
       SUM(CASE WHEN c.effect='有效' THEN 1 ELSE 0 END) AS 有效次数
  FROM pest_monitor m JOIN pest_category p ON m.pest_id=p.pest_id
  LEFT JOIN pest_control c ON c.monitor_id=m.monitor_id
 GROUP BY 月份, p.pest_name ORDER BY 月份, 监测次数 DESC LIMIT 8;
SELECT g.green_name, ROUND(SUM(r.water_volume),2) AS 用水量,
       ROUND(SUM(CASE WHEN r.water_source='再生水' THEN r.water_volume ELSE 0 END)
             / NULLIF(SUM(r.water_volume),0)*100,1) AS 再生水替代率
  FROM green_space g JOIN irrigation_facility f ON f.green_id=g.green_id
  JOIN irrigation_record r ON r.facility_id=f.facility_id
 GROUP BY g.green_name ORDER BY 再生水替代率 DESC LIMIT 8;
