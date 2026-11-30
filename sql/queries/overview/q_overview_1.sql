USE garden_maintenance;
SELECT COUNT(*) AS 表数量 FROM information_schema.tables
 WHERE table_schema='garden_maintenance' AND table_type='BASE TABLE';
SELECT COUNT(*) AS 视图数量 FROM information_schema.views WHERE table_schema='garden_maintenance';
SELECT COUNT(*) AS 触发器数量 FROM information_schema.triggers WHERE trigger_schema='garden_maintenance';
SELECT COUNT(*) AS 存储过程数量 FROM information_schema.routines WHERE routine_schema='garden_maintenance';
SELECT COUNT(*) AS 外键数量 FROM information_schema.table_constraints
 WHERE constraint_schema='garden_maintenance' AND constraint_type='FOREIGN KEY';
SELECT COUNT(*) AS CHECK约束数 FROM information_schema.check_constraints WHERE constraint_schema='garden_maintenance';