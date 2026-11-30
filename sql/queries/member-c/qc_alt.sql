USE garden_maintenance;

-- 需求1 认养履约进度：写法B 标量子查询
SELECT ap.applicant_name AS 申请人, a.agreement_id AS 协议号, a.agreement_amount AS 协议金额,
       (SELECT COUNT(*) FROM perform_record p WHERE p.agreement_id=a.agreement_id) AS 已履约期数
  FROM adopt_agreement a JOIN adopt_apply ap ON a.apply_id=ap.apply_id
 ORDER BY 已履约期数, a.agreement_amount DESC LIMIT 6;
-- 需求2 协议金额第 3—6 名：写法B LIMIT/OFFSET
SELECT ap.applicant_name AS 申请人, a.agreement_amount AS 协议金额
  FROM adopt_agreement a JOIN adopt_apply ap ON a.apply_id=ap.apply_id
 ORDER BY a.agreement_amount DESC LIMIT 4 OFFSET 2;
-- 需求3 反馈办结率：写法B SUM(IF())
SELECT COUNT(*) AS 反馈总数,
       SUM(IF(handle_status='已办结',1,0)) AS 已办结数,
       ROUND(SUM(IF(handle_status='已办结',1,0))/COUNT(*)*100,1) AS 办结率,
       ROUND(SUM(IF(handle_status='已办结' AND reply_content IS NULL,1,0)),0) AS 无回复办结数
  FROM public_feedback;
