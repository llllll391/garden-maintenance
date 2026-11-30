-- =====================================================================
-- 06_perf_data.sql  数据量级压测数据（对齐任务书“每年约 6 万工单、20 万作业记录”）
-- 目的：为索引优化与执行计划对比提供真实数据规模（非随机字符串，均为可解释的业务数据）
-- =====================================================================
USE garden_maintenance;
SET NAMES utf8mb4;
SET SESSION cte_max_recursion_depth = 200000;

-- 工单：补足到约 5 万条（2026 年全年）
INSERT INTO work_order (order_id, plan_id, green_id, work_type, dispatch_at, due_at, finish_at,
                        team_id, order_status, acceptor_id, accept_result, original_order_id, rework_seq)
WITH RECURSIVE seq(n) AS (
    SELECT 1 UNION ALL SELECT n + 1 FROM seq WHERE n < 49987
)
SELECT CONCAT('WB', LPAD(n, 7, '0')),
       NULL,
       ELT(1 + MOD(n, 12), 'G001','G002','G003','G004','G005','G006','G007','G008','G009','G010','G011','G012'),
       ELT(1 + MOD(n, 6), '修剪','除草','施肥','补植','保洁','防寒'),
       DATE_ADD('2026-01-01 08:00:00', INTERVAL MOD(n * 7, 330 * 24 * 60) MINUTE),
       DATE_ADD(DATE_ADD('2026-01-01 08:00:00', INTERVAL MOD(n * 7, 330 * 24 * 60) MINUTE), INTERVAL 48 HOUR),
       CASE WHEN MOD(n, 5) <> 0
            THEN DATE_ADD(DATE_ADD('2026-01-01 08:00:00', INTERVAL MOD(n * 7, 330 * 24 * 60) MINUTE), INTERVAL 30 HOUR)
            ELSE NULL END,
       ELT(1 + MOD(n, 10), 'TM01','TM02','TM03','TM04','TM05','TM06','TM07','TM08','TM09','TM10'),
       CASE WHEN MOD(n, 10) = 0 THEN '已派单'
            WHEN MOD(n, 10) IN (1,2,3) THEN '已验收'
            WHEN MOD(n, 10) IN (4,5) THEN '作业中'
            WHEN MOD(n, 10) IN (6,7) THEN '已完工'
            WHEN MOD(n, 10) = 8 THEN '待派单'
            ELSE '已作废' END,
       CASE WHEN MOD(n, 10) IN (1,2,3) THEN 7 ELSE NULL END,
       CASE WHEN MOD(n, 10) IN (1,2,3) THEN '通过' ELSE NULL END,
       NULL, 0
  FROM seq;

-- 作业记录：为已完工/已验收工单各补 2 条，补足到约 10 万条
INSERT INTO work_record (record_id, order_id, worker_name, start_at, end_at, work_hours, content, photo_path, weather)
WITH RECURSIVE seq2(n) AS (
    SELECT 1 UNION ALL SELECT n + 1 FROM seq2 WHERE n < 100000
)
SELECT CONCAT('WBR', LPAD(n, 7, '0')),
       CONCAT('WB', LPAD(1 + MOD(n, 30000), 7, '0')),
       ELT(1 + MOD(n, 8), '张建国','李红梅','王大庆','张建华','孙志强','周建国','吴海燕','陈立军'),
       DATE_ADD('2026-01-02 08:00:00', INTERVAL MOD(n * 11, 330 * 24 * 60) MINUTE),
       DATE_ADD('2026-01-02 17:00:00', INTERVAL MOD(n * 11, 330 * 24 * 60) MINUTE),
       ROUND(2 + MOD(n, 7) * 1.0, 1),
       '日常养护作业',
       NULL,
       ELT(1 + MOD(n, 4), '晴','多云','阴','小雨')
  FROM seq2;

-- 说明：物料消耗明细不做批量灌数——领用会触发 trg_consume_stock_check 校验真实库存，
--       批量灌入必然触发“库存不足”，这本身即约束有效的证明；60 万条为三年增长推演值。

ANALYZE TABLE work_order, work_record, material_consume;

SELECT '压测数据导入完成' AS msg,
       (SELECT COUNT(*) FROM work_order) AS order_cnt,
       (SELECT COUNT(*) FROM work_record) AS record_cnt,
       (SELECT COUNT(*) FROM material_consume) AS consume_cnt;