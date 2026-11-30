USE garden_maintenance;
SELECT rn AS 名次, applicant_name AS 申请人, target_type AS 对象类型, agreement_amount AS 协议金额
  FROM (SELECT ap.applicant_name, ap.target_type, a.agreement_amount,
               ROW_NUMBER() OVER (ORDER BY a.agreement_amount DESC) AS rn
          FROM adopt_agreement a JOIN adopt_apply ap ON a.apply_id=ap.apply_id) t
 WHERE rn BETWEEN 3 AND 6 ORDER BY rn;
SELECT ap.applicant_name AS 申请人, a.agreement_amount AS 协议金额
  FROM adopt_agreement a JOIN adopt_apply ap ON a.apply_id=ap.apply_id
 WHERE EXISTS (SELECT 1 FROM perform_record p WHERE p.agreement_id=a.agreement_id)
 ORDER BY a.agreement_amount DESC LIMIT 4 OFFSET 2;
