USE garden_maintenance;
SELECT ap.applicant_name, a.agreement_id, a.agreement_amount, COUNT(p.perform_id) AS 已履约期数
  FROM adopt_agreement a JOIN adopt_apply ap ON a.apply_id=ap.apply_id
  LEFT JOIN perform_record p ON p.agreement_id=a.agreement_id
 GROUP BY ap.applicant_name, a.agreement_id, a.agreement_amount
 ORDER BY 已履约期数, a.agreement_amount DESC LIMIT 8;
SELECT r.role_name AS 角色, COUNT(pr.perm_id) AS 权限数
  FROM sys_role r LEFT JOIN role_permission pr ON pr.role_code=r.role_code
 GROUP BY r.role_name ORDER BY 权限数 DESC;
