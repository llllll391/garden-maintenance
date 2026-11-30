USE garden_maintenance;
SELECT g.green_name, COUNT(o.order_id) AS 工单数,
       SUM(CASE WHEN o.order_status='已验收' THEN 1 ELSE 0 END) AS 已验收数
  FROM green_space g JOIN work_order o ON o.green_id=g.green_id
 WHERE g.green_id='G001' AND o.dispatch_at>='2026-10-01' GROUP BY g.green_name;
SELECT m.material_name, SUM(c.qty) AS 领用总量, ROUND(SUM(c.amount),2) AS 消耗金额, m.stock_qty AS 当前库存
  FROM material_consume c JOIN material m ON c.material_id=m.material_id
 GROUP BY m.material_name, m.stock_qty ORDER BY 消耗金额 DESC LIMIT 6;
