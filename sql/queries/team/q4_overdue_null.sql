USE garden_maintenance;
SELECT o.order_id AS 工单号, IFNULL(o.plan_id,'（临时工单）') AS 来源计划, g.green_name AS 绿地,
       o.order_status AS 状态, o.due_at AS 要求完成时间,
       COALESCE(TIMESTAMPDIFF(HOUR,o.due_at,NOW()),0) AS 逾期小时,
       CASE WHEN o.finish_at IS NULL AND o.due_at<NOW() THEN '超期'
            WHEN o.finish_at IS NULL THEN '进行中' ELSE '已完工' END AS 判定
  FROM work_order o JOIN green_space g ON o.green_id=g.green_id
 WHERE o.order_status NOT IN ('已验收','已作废') AND o.dispatch_at>='2026-10-01'
 ORDER BY 逾期小时 DESC, o.due_at LIMIT 8;
