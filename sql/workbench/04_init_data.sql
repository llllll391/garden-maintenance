-- =====================================================================
-- 04_init_data.sql  基础字典与账号数据（每表 ≥10 条）
-- 密码统一为明文 Garden@2026，库中存 SHA-256(盐+密码)，盐各不相同
-- =====================================================================
USE garden_maintenance;
SET NAMES utf8mb4;

-- ------------------------- 角色 -------------------------
INSERT INTO sys_role (role_code, role_name, description) VALUES
('ADMIN',       '系统管理员',       '维护账号、角色与权限分配，管理基础字典，配置预警阈值与工单超期规则'),
('GREEN_MGR',   '绿地资源管理员',   '录入与维护绿地、古树名木、植物配置信息，审核绿地变更与古树复壮记录，生成年度台账'),
('TEAM_LEADER', '养护班组长',       '接收养护工单并组织现场作业，登记工时、物料消耗与现场影像，查看本班组考核数据'),
('PEST_TECH',   '植保技术员',       '审核病虫害监测记录，制定防治方案，登记药剂使用与安全间隔期，复核防治效果'),
('FACILITY_OPS','设施运维人员',     '按周期巡检灌溉与园林设施，登记故障并转维修跟踪闭环，核对用水量与水源类型'),
('PARK_MGR',    '园林管理机构人员', '审核养护计划、派发工单、查看考核汇总，审批认建认养与公示，督办公众反馈'),
('PUBLIC',      '公众用户',         '查询周边绿地信息与认养项目，提交认建认养申请，反馈设施损坏与病虫害问题'),
('DATA_MGR',    '数据管理员',       '维护基础数据质量，处理监测数据异常，生成并发布统计报表'),
('AUDITOR',     '安全审计员',       '查看全系统操作记录，监督工单与预警处理流程，审核资源变动真实性'),
('ADOPT_MGR',   '认养项目管理员',   '管理认建认养项目库，审核履约记录，维护公示信息');

-- ------------------------- 权限 -------------------------
INSERT INTO sys_permission (perm_code, perm_name, module) VALUES
('green:view',   '查看绿地资源',     '绿地资源'),
('green:edit',   '维护绿地资源',     '绿地资源'),
('tree:edit',    '维护古树名木',     '绿地资源'),
('order:view',   '查看养护工单',     '养护工单'),
('order:dispatch','派发养护工单',    '养护工单'),
('order:accept', '验收养护工单',     '养护工单'),
('pest:monitor', '上报病虫害监测',   '病虫害'),
('pest:control', '登记防治作业',     '病虫害'),
('facility:ops', '设施巡检与维修',   '灌溉设施'),
('adopt:audit',  '审核认养申请',     '公众服务'),
('feedback:handle','处理公众反馈',   '公众服务'),
('sys:user',     '账号与权限管理',   '系统管理');

-- ------------------------- 角色—权限 -------------------------
INSERT INTO role_permission (role_code, perm_id)
SELECT 'ADMIN', perm_id FROM sys_permission;
INSERT INTO role_permission (role_code, perm_id)
SELECT 'GREEN_MGR', perm_id FROM sys_permission WHERE perm_code IN ('green:view','green:edit','tree:edit');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'TEAM_LEADER', perm_id FROM sys_permission WHERE perm_code IN ('order:view','green:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'PEST_TECH', perm_id FROM sys_permission WHERE perm_code IN ('pest:monitor','pest:control','green:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'FACILITY_OPS', perm_id FROM sys_permission WHERE perm_code IN ('facility:ops','green:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'PARK_MGR', perm_id FROM sys_permission WHERE perm_code IN ('order:view','order:dispatch','order:accept','adopt:audit','feedback:handle','green:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'PUBLIC', perm_id FROM sys_permission WHERE perm_code IN ('green:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'DATA_MGR', perm_id FROM sys_permission WHERE perm_code IN ('green:view','green:edit','pest:monitor');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'AUDITOR', perm_id FROM sys_permission WHERE perm_code IN ('green:view','order:view');
INSERT INTO role_permission (role_code, perm_id)
SELECT 'ADOPT_MGR', perm_id FROM sys_permission WHERE perm_code IN ('adopt:audit','green:view');

-- ------------------------- 用户（10） -------------------------
INSERT INTO sys_user (username, password_hash, salt, role_code, real_name, phone, fail_count, is_locked, last_login_at) VALUES
('admin',        'a83b8e1509b1dcaa5ea386fc677fe8dbfbc3c62a7d422d3ba57473e0f9a06891', 'bBRsk29cztUX1kmO', 'ADMIN',        '陈志远', '13801010001', 0, 0, '2026-11-28 09:12:00'),
('green_mgr',    'a4820e648175f8a0a50a474114c1b2ae4fd4b81199c4da28bfa741d1bde92124', 'bfEjdpyHGfY5PBNa', 'GREEN_MGR',    '刘敏',   '13801010002', 0, 0, '2026-11-28 08:40:00'),
('leader_zhang', '8d7f67fdfd9b659f4b0857bcfa3793486c2788e3f262f15e60a0c59af7aacff5', 'NKNYd7pMCapFTzdb', 'TEAM_LEADER',  '张建国', '13801010003', 1, 0, '2026-11-27 17:05:00'),
('leader_li',    '1bb46ad60d671b94c529ff6a74f77343565cd1fd27e5a738dddf6be97f5e8088', 'KB1Ga8FPJsKbMnY0', 'TEAM_LEADER',  '李红梅', '13801010004', 0, 0, '2026-11-28 07:55:00'),
('pest_tech',    '157cab5e734c7518ce2da9eeadcd0eb5566462bfbdbbc84ce1d00623b9f8a03d', 'LcUwE4BoMMc8b6ZG', 'PEST_TECH',    '王立新', '13801010005', 0, 0, '2026-11-28 10:20:00'),
('facility_ops', 'ac911af63a3b500d77e77cc10ba262454e745e162b10a5ead96f6a627ba67a16', 'ZkWBvKQXfVzUrrrU', 'FACILITY_OPS', '赵海洋', '13801010006', 0, 0, '2026-11-28 06:30:00'),
('park_mgr',     '883d306b36db5004f201810547d39d7d4c5d3def8fcc343a9c2ebeb6182dba1e', 'aR46drUvLinbJC6R', 'PARK_MGR',     '孙文博', '13801010007', 0, 0, '2026-11-28 13:15:00'),
('citizen_01',   'e3e25bd8993d9036dd971dda4b1d8ed9d3ecd1ff1144e1a79e69dc826334900c', 'QuFlBnDomtQhA14V', 'PUBLIC',       '周晓',   '13901020001', 0, 0, '2026-11-29 10:05:00'),
('data_mgr',     '927e8d789b7465f75def67d81499629a745ea094761ff461664c01161fae6a1a', 'qnPa5lwOo0OpGcSD', 'DATA_MGR',     '吴倩',   '13801010009', 0, 0, '2026-11-28 09:50:00'),
('auditor',      '86f83431b522bc41525c50014d8666e7392dba751a2a25d48b0284319bc771a7', 'uJZKMvlsbxFHz9Gu', 'AUDITOR',      '郑建国', '13801010010', 0, 0, '2026-11-28 11:00:00');

-- ------------------------- 养护单位（10） -------------------------
INSERT INTO maintain_org (org_id, org_name, contact, phone) VALUES
('ORG01', '东城区园林绿化养护中心',   '马春生', '13901020011'),
('ORG02', '西城区市政绿化养护有限公司','冯玉兰', '13901020012'),
('ORG03', '朝阳区园林绿化工程处',     '许海峰', '13901020013'),
('ORG04', '海淀区绿地养护服务站',     '何建国', '13901020014'),
('ORG05', '丰台区绿化养护二队',       '杨丽华', '13901020015'),
('ORG06', '石景山区园林绿化管理所',   '张卫东', '13901020016'),
('ORG07', '通州区城市绿地养护公司',   '刘振华', '13901020017'),
('ORG08', '顺义区园林绿化服务中心',   '高晓梅', '13901020018'),
('ORG09', '昌平区生态绿地养护队',     '李长河', '13901020019'),
('ORG10', '大兴区道路绿化养护处',     '王建平', '13901020020');

-- ------------------------- 班组（10） -------------------------
INSERT INTO team (team_id, team_name, leader_name, member_count, phone, org_id) VALUES
('TM01', '东城一组', '张建国', 8,  '13701010001', 'ORG01'),
('TM02', '东城二组', '李红梅', 7,  '13701010002', 'ORG01'),
('TM03', '西城一组', '王大庆', 9,  '13701010003', 'ORG02'),
('TM04', '朝阳修剪组','张建华', 6, '13701010004', 'ORG03'),
('TM05', '朝阳植保组','赵小凤', 5, '13701010005', 'ORG03'),
('TM06', '海淀一组', '孙志强', 10, '13701010006', 'ORG04'),
('TM07', '海淀二组', '周建国', 8,  '13701010007', 'ORG04'),
('TM08', '丰台一组', '吴海燕', 7,  '13701010008', 'ORG05'),
('TM09', '石景山组', '郑卫民', 6,  '13701010009', 'ORG06'),
('TM10', '通州一组', '陈立军', 9,  '13701010010', 'ORG07');

-- ------------------------- 植物种类（12） -------------------------
INSERT INTO plant_category (plant_type_id, plant_name, family, habit) VALUES
('PL01', '国槐',     '豆科槐属',     '乔木'),
('PL02', '银杏',     '银杏科银杏属', '乔木'),
('PL03', '悬铃木',   '悬铃木科',     '乔木'),
('PL04', '白蜡',     '木犀科梣属',   '乔木'),
('PL05', '油松',     '松科松属',     '乔木'),
('PL06', '垂柳',     '杨柳科柳属',   '乔木'),
('PL07', '樱花',     '蔷薇科樱属',   '小乔木'),
('PL08', '紫薇',     '千屈菜科紫薇属','小乔木'),
('PL09', '月季',     '蔷薇科蔷薇属', '灌木'),
('PL10', '大叶黄杨', '黄杨科黄杨属', '灌木'),
('PL11', '早熟禾',   '禾本科早熟禾属','草本'),
('PL12', '鸢尾',     '鸢尾科鸢尾属', '草本');

-- ------------------------- 物料（12） -------------------------
INSERT INTO material (material_id, material_name, category, unit, unit_price, stock_qty, safety_stock) VALUES
('MT01', '复合肥（15-15-15）', '肥料', 'kg',   3.80,  1200.00, 300.00),
('MT02', '有机肥',             '肥料', 'kg',   1.60,   800.00, 200.00),
('MT03', '尿素',               '肥料', 'kg',   2.40,   150.00, 200.00),
('MT04', '国槐苗木（胸径8cm）', '苗木', '株', 320.00,    40.00,  15.00),
('MT05', '月季苗木',           '苗木', '株',  18.00,   260.00,  80.00),
('MT06', '草坪种子',           '苗木', 'kg',  45.00,    35.00,  50.00),
('MT07', '修枝剪',             '工具', '把',  85.00,    22.00,  10.00),
('MT08', '高枝油锯',           '工具', '台', 980.00,     6.00,   3.00),
('MT09', '喷雾器',             '工具', '台', 260.00,     9.00,   5.00),
('MT10', '防虫胶带',           '耗材', '卷',  12.00,   180.00,  60.00),
('MT11', '涂白剂',             '耗材', 'kg',   2.10,   420.00, 150.00),
('MT12', '支撑木杆',           '耗材', '根',   8.50,   300.00, 100.00);

-- ------------------------- 病虫害种类（12） -------------------------
INSERT INTO pest_category (pest_id, pest_name, pest_latin, host_plant, occur_rule, harm_level, season) VALUES
('PS01', '美国白蛾',     'Hyphantria cunea',      '悬铃木、白蜡、桑', '一年 2—3 代，5—9 月危害最重，幼虫结网取食叶片', '重', '5—9 月'),
('PS02', '国槐尺蠖',     'Semiothisa cinerearia', '国槐',             '一年 3 代，4 月下旬始发，暴食叶片', '中', '4—8 月'),
('PS03', '蚜虫',         'Aphidoidea',            '月季、紫薇、大叶黄杨', '春末夏初与秋季两个高峰，群集嫩梢吸汁', '中', '4—6 月、9—10 月'),
('PS04', '红蜘蛛',       'Tetranychus urticae',   '樱花、月季',       '高温干旱期猖獗，7—8 月为高峰', '中', '7—8 月'),
('PS05', '白粉病',       'Erysiphe',              '月季、紫薇',       '通风不良、昼夜温差大时流行，5—6 月与 9 月', '中', '5—6 月、9 月'),
('PS06', '锈病',         'Puccinia',              '鸢尾、早熟禾',     '多雨季节孢子传播，4—6 月', '轻', '4—6 月'),
('PS07', '光肩星天牛',   'Anoplophora glabripennis','白蜡、垂柳、悬铃木', '两年 1 代，6—8 月成虫羽化产卵，蛀干危害', '重', '6—8 月'),
('PS08', '介壳虫',       'Coccoidea',             '大叶黄杨、紫薇',   '5 月中下旬若虫孵化盛期', '中', '5—6 月'),
('PS09', '叶斑病',       'Alternaria',            '国槐、鸢尾',       '高温高湿期流行，7—9 月', '轻', '7—9 月'),
('PS10', '草地贪夜蛾',   'Spodoptera frugiperda','早熟禾等禾本科',   '6—9 月迁飞危害，暴食草坪', '重', '6—9 月'),
('PS11', '腐烂病',       'Cytospora',             '垂柳、杨树',       '树势衰弱时侵染，春季与秋季发病', '中', '3—5 月、9—10 月'),
('PS12', '炭疽病',       'Colletotrichum',        '银杏、月季',       '梅雨与秋季多雨期，7—9 月', '轻', '7—9 月');

-- ------------------------- 药剂（12） -------------------------
INSERT INTO pesticide (pesticide_id, pesticide_name, pesticide_type, safety_interval, unit) VALUES
('PE01', '苏云金杆菌（Bt）',   '生物', 3,  'g'),
('PE02', '阿维菌素',           '生物', 7,  'ml'),
('PE03', '吡虫啉',             '化学', 10, 'g'),
('PE04', '高效氯氰菊酯',       '化学', 14, 'ml'),
('PE05', '三唑酮',             '化学', 14, 'g'),
('PE06', '代森锰锌',           '化学', 15, 'g'),
('PE07', '石硫合剂',           '化学', 20, 'ml'),
('PE08', '苦参碱',             '生物', 5,  'ml'),
('PE09', '噻虫嗪',             '化学', 10, 'g'),
('PE10', '多菌灵',             '化学', 15, 'g'),
('PE11', '白僵菌',             '生物', 3,  'g'),
('PE12', '粘虫胶',             '物理', 0,  'kg');

SELECT '基础字典数据导入完成' AS msg,
       (SELECT COUNT(*) FROM sys_role) AS role_cnt,
       (SELECT COUNT(*) FROM sys_user) AS user_cnt,
       (SELECT COUNT(*) FROM material) AS material_cnt,
       (SELECT COUNT(*) FROM pest_category) AS pest_cnt;