USE garden_maintenance;
CALL sp_green_ledger(2026, @gc, @ga, @tc);
SELECT @gc AS 绿地数, @ga AS 绿地总面积, @tc AS 古树数;