USE garden_maintenance;
CALL sp_order_overdue(24, 5, @oc);
SELECT @oc AS 超期工单总数;