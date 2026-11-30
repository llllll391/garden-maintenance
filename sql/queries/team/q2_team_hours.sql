USE garden_maintenance;
SELECT ym AS 月份, team_name AS 班组, total_hours AS 月度工时,
       RANK() OVER (PARTITION BY ym ORDER BY total_hours DESC) AS 名次,
       LAG(total_hours) OVER (PARTITION BY team_name ORDER BY ym) AS 上月工时
  FROM (SELECT DATE_FORMAT(r.start_at,'%Y-%m') ym, t.team_name, SUM(r.work_hours) total_hours
          FROM work_record r JOIN work_order o ON r.order_id=o.order_id JOIN team t ON o.team_id=t.team_id
         GROUP BY DATE_FORMAT(r.start_at,'%Y-%m'), t.team_name) x
 WHERE ym >= '2026-10' ORDER BY ym, 名次 LIMIT 10;
