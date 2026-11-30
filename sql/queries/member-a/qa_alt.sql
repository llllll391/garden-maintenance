USE garden_maintenance;

-- 需求1 某绿地工单完成情况：写法B 相关子查询
SELECT g.green_name,
       (SELECT COUNT(*) FROM work_order o WHERE o.green_id=g.green_id AND o.dispatch_at>='2026-10-01') AS 工单数,
       (SELECT COUNT(*) FROM work_order o WHERE o.green_id=g.green_id AND o.dispatch_at>='2026-10-01'
          AND o.order_status='已验收') AS 已验收数
  FROM green_space g WHERE g.green_id='G001';
-- 需求2 物料消耗 TOP6：写法B 窗口函数取前六
SELECT 物料, 领用总量, 消耗金额 FROM (
  SELECT m.material_name AS 物料, SUM(c.qty) AS 领用总量, SUM(c.qty*c.unit_price) AS 消耗金额,
         DENSE_RANK() OVER (ORDER BY SUM(c.qty*c.unit_price) DESC) AS rk
    FROM material_consume c JOIN material m ON c.material_id=m.material_id
   GROUP BY m.material_name) t
 WHERE rk<=6 ORDER BY rk;
-- 需求3 班组月度工时：写法B 自连接排名（不用窗口函数）
SELECT a.ym AS 月份, a.team_name AS 班组, a.total_hours AS 月度工时,
       (SELECT COUNT(*)+1 FROM (SELECT DATE_FORMAT(r.start_at,'%Y-%m') ym2, o2.team_id,
                                       SUM(r.work_hours) th2
                                  FROM work_record r JOIN work_order o2 ON r.order_id=o2.order_id
                                 GROUP BY ym2, o2.team_id) b
         WHERE b.ym2=a.ym AND b.th2>a.total_hours) AS 名次
  FROM (SELECT DATE_FORMAT(r.start_at,'%Y-%m') ym, t.team_name, SUM(r.work_hours) total_hours
          FROM work_record r JOIN work_order o ON r.order_id=o.order_id JOIN team t ON o.team_id=t.team_id
         WHERE DATE_FORMAT(r.start_at,'%Y-%m')='2026-10'
         GROUP BY ym, t.team_name) a
 ORDER BY 名次 LIMIT 5;
