USE garden_maintenance;
SELECT 'green_space' AS 表名, COUNT(*) AS 行数 FROM green_space
UNION ALL SELECT 'work_order', COUNT(*) FROM work_order
UNION ALL SELECT 'work_record', COUNT(*) FROM work_record
UNION ALL SELECT 'pest_monitor', COUNT(*) FROM pest_monitor
UNION ALL SELECT 'irrigation_record', COUNT(*) FROM irrigation_record
UNION ALL SELECT 'adopt_apply', COUNT(*) FROM adopt_apply
UNION ALL SELECT 'public_feedback', COUNT(*) FROM public_feedback;
