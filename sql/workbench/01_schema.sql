-- =====================================================================
-- 城市园林绿化智慧养护系统  数据库课程设计
-- 01_schema.sql  建库 + 建表（26 张表）
-- 环境：MySQL 8.0.45 / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci
-- 命名规范：表名小写下划线；外键“表名_id”；布尔 is_；时间 _at / _date
-- 说明：脚本可重复执行（DROP DATABASE IF EXISTS），一次执行通过
-- =====================================================================

DROP DATABASE IF EXISTS garden_maintenance;
CREATE DATABASE garden_maintenance
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_0900_ai_ci;
USE garden_maintenance;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 0. 权限与用户（C 负责：公众服务 + 权限体系）
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS sys_role;
CREATE TABLE sys_role (
    role_code   VARCHAR(20)  NOT NULL                COMMENT '角色编码',
    role_name   VARCHAR(30)  NOT NULL                COMMENT '角色名称',
    description VARCHAR(200) DEFAULT NULL            COMMENT '角色职责说明',
    PRIMARY KEY (role_code),
    UNIQUE KEY uk_role_name (role_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色表';

DROP TABLE IF EXISTS sys_permission;
CREATE TABLE sys_permission (
    perm_id   INT          NOT NULL AUTO_INCREMENT   COMMENT '权限编号',
    perm_code VARCHAR(40)  NOT NULL                  COMMENT '权限编码，如 order:accept',
    perm_name VARCHAR(40)  NOT NULL                  COMMENT '权限名称',
    module    VARCHAR(20)  NOT NULL                  COMMENT '所属模块/业务线',
    PRIMARY KEY (perm_id),
    UNIQUE KEY uk_perm_code (perm_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='权限表';

DROP TABLE IF EXISTS role_permission;
CREATE TABLE role_permission (
    role_code VARCHAR(20) NOT NULL                   COMMENT '角色编码（外码）',
    perm_id   INT         NOT NULL                   COMMENT '权限编号（外码）',
    PRIMARY KEY (role_code, perm_id),
    CONSTRAINT fk_rp_role FOREIGN KEY (role_code) REFERENCES sys_role (role_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_rp_perm FOREIGN KEY (perm_id) REFERENCES sys_permission (perm_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色—权限关联表（M:N）';

DROP TABLE IF EXISTS sys_user;
CREATE TABLE sys_user (
    user_id       INT          NOT NULL AUTO_INCREMENT COMMENT '用户编号',
    username      VARCHAR(30)  NOT NULL                COMMENT '登录名',
    password_hash CHAR(64)     NOT NULL                COMMENT 'SHA-256(盐+密码) 十六进制',
    salt          CHAR(16)     NOT NULL                COMMENT '随机盐（16 位）',
    role_code     VARCHAR(20)  NOT NULL                COMMENT '角色编码（外码）',
    real_name     VARCHAR(20)  NOT NULL                COMMENT '真实姓名',
    phone         VARCHAR(11)  DEFAULT NULL            COMMENT '手机号码',
    fail_count    TINYINT      NOT NULL DEFAULT 0      COMMENT '连续登录失败次数',
    is_locked     TINYINT(1)   NOT NULL DEFAULT 0      COMMENT '是否锁定：0 否 1 是',
    last_login_at DATETIME     DEFAULT NULL            COMMENT '最近登录时间',
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (user_id),
    UNIQUE KEY uk_user_name (username),
    KEY idx_user_role (role_code),
    CONSTRAINT fk_user_role FOREIGN KEY (role_code) REFERENCES sys_role (role_code)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_user_fail CHECK (fail_count BETWEEN 0 AND 99)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- ---------------------------------------------------------------------
-- 1. 组织与班组（L1/L2 共用的基础数据）
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS maintain_org;
CREATE TABLE maintain_org (
    org_id   VARCHAR(10) NOT NULL                    COMMENT '养护单位编号',
    org_name VARCHAR(50) NOT NULL                    COMMENT '养护单位名称',
    contact  VARCHAR(20) DEFAULT NULL                COMMENT '联系人',
    phone    VARCHAR(11) DEFAULT NULL                COMMENT '联系电话',
    PRIMARY KEY (org_id),
    UNIQUE KEY uk_org_name (org_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='养护单位（组织机构）表';

DROP TABLE IF EXISTS team;
CREATE TABLE team (
    team_id      VARCHAR(10) NOT NULL                COMMENT '班组编号',
    team_name    VARCHAR(30) NOT NULL                COMMENT '班组名称',
    leader_name  VARCHAR(20) NOT NULL                COMMENT '班组长姓名',
    member_count INT         NOT NULL DEFAULT 1      COMMENT '班组人数',
    phone        VARCHAR(11) DEFAULT NULL            COMMENT '联系电话',
    org_id       VARCHAR(10) NOT NULL                COMMENT '所属养护单位（外码）',
    PRIMARY KEY (team_id),
    UNIQUE KEY uk_team_name (team_name),
    KEY idx_team_org (org_id),
    CONSTRAINT fk_team_org FOREIGN KEY (org_id) REFERENCES maintain_org (org_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_team_member CHECK (member_count BETWEEN 1 AND 99)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='养护班组表';

-- ---------------------------------------------------------------------
-- 2. L1 绿地资源与古树名木管理
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS green_space;
CREATE TABLE green_space (
    green_id       VARCHAR(12)   NOT NULL            COMMENT '绿地编号',
    green_name     VARCHAR(50)   NOT NULL            COMMENT '绿地名称',
    green_type     VARCHAR(10)   NOT NULL            COMMENT '绿地类型：公园绿地/防护绿地/附属绿地/生产绿地',
    area           DECIMAL(10,2) NOT NULL            COMMENT '面积（平方米）',
    district       VARCHAR(20)   NOT NULL            COMMENT '所属行政区',
    maintain_level VARCHAR(6)    NOT NULL            COMMENT '养护等级：特级/一级/二级',
    lng            DECIMAL(9,6)  NOT NULL            COMMENT '中心点经度',
    lat            DECIMAL(9,6)  NOT NULL            COMMENT '中心点纬度',
    built_year     SMALLINT      NOT NULL            COMMENT '建成年份',
    org_id         VARCHAR(10)   NOT NULL            COMMENT '养护单位编号（外码）',
    created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '建档时间',
    PRIMARY KEY (green_id),
    UNIQUE KEY uk_green_name (green_name),
    KEY idx_green_district_level (district, maintain_level),
    KEY idx_green_org (org_id),
    CONSTRAINT fk_green_org FOREIGN KEY (org_id) REFERENCES maintain_org (org_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_green_type CHECK (green_type IN ('公园绿地','防护绿地','附属绿地','生产绿地')),
    CONSTRAINT ck_green_level CHECK (maintain_level IN ('特级','一级','二级')),
    CONSTRAINT ck_green_area CHECK (area > 0),
    CONSTRAINT ck_green_year CHECK (built_year BETWEEN 1900 AND 2100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='绿地表';

DROP TABLE IF EXISTS plant_category;
CREATE TABLE plant_category (
    plant_type_id VARCHAR(10) NOT NULL               COMMENT '植物种类编号',
    plant_name    VARCHAR(30) NOT NULL               COMMENT '植物种类名称',
    family        VARCHAR(20) DEFAULT NULL           COMMENT '科属',
    habit         VARCHAR(20) DEFAULT NULL           COMMENT '生活型：乔木/灌木/草本/藤本',
    PRIMARY KEY (plant_type_id),
    UNIQUE KEY uk_plant_name (plant_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='植物种类字典表';

DROP TABLE IF EXISTS ancient_tree;
CREATE TABLE ancient_tree (
    tree_id          VARCHAR(12) NOT NULL            COMMENT '古树编号',
    species_name     VARCHAR(30) NOT NULL            COMMENT '树种名称',
    tree_age         SMALLINT    NOT NULL            COMMENT '树龄（年）',
    protect_level    VARCHAR(6)  NOT NULL            COMMENT '保护等级：一级/二级/三级/名木',
    health_status    VARCHAR(6)  NOT NULL            COMMENT '生长状况：良好/一般/衰弱/濒危',
    green_id         VARCHAR(12) DEFAULT NULL        COMMENT '所在绿地（可空：可独立于绿地存在）',
    location         VARCHAR(100) NOT NULL           COMMENT '具体位置描述',
    owner_org        VARCHAR(50) DEFAULT NULL        COMMENT '权属单位',
    certify_date     DATE        NOT NULL            COMMENT '认定时间',
    rejuvenate_count TINYINT     NOT NULL DEFAULT 0  COMMENT '复壮次数',
    PRIMARY KEY (tree_id),
    KEY idx_tree_green (green_id),
    KEY idx_tree_level_health (protect_level, health_status),
    CONSTRAINT fk_tree_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_tree_age CHECK (tree_age BETWEEN 50 AND 5000),
    CONSTRAINT ck_tree_level CHECK (protect_level IN ('一级','二级','三级','名木')),
    CONSTRAINT ck_tree_health CHECK (health_status IN ('良好','一般','衰弱','濒危')),
    CONSTRAINT ck_tree_rejuv CHECK (rejuvenate_count BETWEEN 0 AND 20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='古树名木档案表';

DROP TABLE IF EXISTS plant_config;
CREATE TABLE plant_config (
    config_id     INT           NOT NULL AUTO_INCREMENT COMMENT '配置编号',
    green_id      VARCHAR(12)   NOT NULL             COMMENT '绿地编号（外码）',
    plant_type_id VARCHAR(10)   NOT NULL             COMMENT '植物种类编号（外码）',
    plant_num     INT           NOT NULL             COMMENT '种植数量（株）',
    plant_area    DECIMAL(10,2) NOT NULL             COMMENT '种植面积（平方米）',
    plant_date    DATE          NOT NULL             COMMENT '种植时间',
    growth_status VARCHAR(6)    NOT NULL             COMMENT '生长状态：幼苗/壮龄/衰老',
    updated_at    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '更新时间',
    PRIMARY KEY (config_id),
    UNIQUE KEY uk_config_green_plant (green_id, plant_type_id),
    KEY idx_config_plant (plant_type_id),
    CONSTRAINT fk_config_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_config_plant FOREIGN KEY (plant_type_id) REFERENCES plant_category (plant_type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_config_num CHECK (plant_num > 0),
    CONSTRAINT ck_config_area CHECK (plant_area > 0),
    CONSTRAINT ck_config_growth CHECK (growth_status IN ('幼苗','壮龄','衰老'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='植物配置表（同一绿地—植物种类唯一）';

-- ---------------------------------------------------------------------
-- 3. L2 养护工单与作业管理
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS maintain_plan;
CREATE TABLE maintain_plan (
    plan_id       VARCHAR(16)  NOT NULL              COMMENT '计划编号',
    green_id      VARCHAR(12)  NOT NULL              COMMENT '绿地编号（外码）',
    maintain_item VARCHAR(10)  NOT NULL              COMMENT '养护项目：修剪/除草/施肥/补植/保洁/防寒',
    plan_cycle    VARCHAR(4)   NOT NULL              COMMENT '计划周期：周/月/季',
    plan_hours    DECIMAL(5,1) NOT NULL              COMMENT '计划工时（小时）',
    team_id       VARCHAR(10)  NOT NULL              COMMENT '责任班组（外码）',
    is_active     TINYINT(1)   NOT NULL DEFAULT 1    COMMENT '生效状态：0 停用 1 生效',
    PRIMARY KEY (plan_id),
    KEY idx_plan_green (green_id),
    KEY idx_plan_team (team_id),
    CONSTRAINT fk_plan_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_plan_team FOREIGN KEY (team_id) REFERENCES team (team_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_plan_item CHECK (maintain_item IN ('修剪','除草','施肥','补植','保洁','防寒')),
    CONSTRAINT ck_plan_cycle CHECK (plan_cycle IN ('周','月','季')),
    CONSTRAINT ck_plan_hours CHECK (plan_hours > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='养护计划表';

DROP TABLE IF EXISTS work_order;
CREATE TABLE work_order (
    order_id          VARCHAR(20)   NOT NULL         COMMENT '工单编号：年份+流水',
    plan_id           VARCHAR(16)   DEFAULT NULL     COMMENT '计划编号（临时工单可空）',
    green_id          VARCHAR(12)   NOT NULL         COMMENT '绿地编号（外码）',
    work_type         VARCHAR(10)   NOT NULL         COMMENT '作业类型',
    dispatch_at       DATETIME      NOT NULL         COMMENT '派单时间',
    due_at            DATETIME      NOT NULL         COMMENT '要求完成时间',
    finish_at         DATETIME      DEFAULT NULL     COMMENT '实际完工时间',
    team_id           VARCHAR(10)   NOT NULL         COMMENT '承接班组（外码）',
    order_status      VARCHAR(12)   NOT NULL DEFAULT '已派单' COMMENT '状态机：待派单/已派单/作业中/已完工/已验收/已作废',
    acceptor_id       INT           DEFAULT NULL     COMMENT '验收人（外码 sys_user）',
    accept_result     VARCHAR(16)   DEFAULT NULL     COMMENT '验收结论：通过/不通过',
    original_order_id VARCHAR(20)   DEFAULT NULL     COMMENT '返工单关联的原工单（自关联）',
    rework_seq        TINYINT       NOT NULL DEFAULT 0 COMMENT '返工序号，原单为 0',
    PRIMARY KEY (order_id),
    UNIQUE KEY uk_order_rework (original_order_id, rework_seq),
    KEY idx_order_team_status (team_id, order_status),
    KEY idx_order_green_dispatch (green_id, dispatch_at),
    KEY idx_order_due (due_at),
    CONSTRAINT fk_order_plan FOREIGN KEY (plan_id) REFERENCES maintain_plan (plan_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_order_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_order_team FOREIGN KEY (team_id) REFERENCES team (team_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_order_acceptor FOREIGN KEY (acceptor_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_order_original FOREIGN KEY (original_order_id) REFERENCES work_order (order_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_order_status CHECK (order_status IN ('待派单','已派单','作业中','已完工','已验收','已作废')),
    CONSTRAINT ck_order_result CHECK (accept_result IS NULL OR accept_result IN ('通过','不通过')),
    CONSTRAINT ck_order_time CHECK (finish_at IS NULL OR finish_at >= dispatch_at),
    CONSTRAINT ck_order_due CHECK (due_at >= dispatch_at),
    CONSTRAINT ck_order_rework CHECK (rework_seq BETWEEN 0 AND 9)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='养护工单表（状态单向流转）';

DROP TABLE IF EXISTS work_record;
CREATE TABLE work_record (
    record_id   VARCHAR(20)  NOT NULL                COMMENT '作业记录编号',
    order_id    VARCHAR(20)  NOT NULL                COMMENT '工单编号（外码）',
    worker_name VARCHAR(20)  NOT NULL                COMMENT '作业人员',
    start_at    DATETIME     NOT NULL                COMMENT '作业开始时间',
    end_at      DATETIME     NOT NULL                COMMENT '作业结束时间',
    work_hours  DECIMAL(4,1) NOT NULL                COMMENT '投入工时（小时）',
    content     VARCHAR(200) DEFAULT NULL            COMMENT '作业内容',
    photo_path  VARCHAR(200) DEFAULT NULL            COMMENT '现场照片路径',
    weather     VARCHAR(10)  DEFAULT NULL            COMMENT '天气条件',
    PRIMARY KEY (record_id),
    KEY idx_record_order (order_id),
    KEY idx_record_start (start_at),
    CONSTRAINT fk_record_order FOREIGN KEY (order_id) REFERENCES work_order (order_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_record_time CHECK (end_at > start_at),
    CONSTRAINT ck_record_hours CHECK (work_hours > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作业记录表';

DROP TABLE IF EXISTS material;
CREATE TABLE material (
    material_id   VARCHAR(10)  NOT NULL              COMMENT '物料编号',
    material_name VARCHAR(40)  NOT NULL              COMMENT '物料名称',
    category      VARCHAR(10)  NOT NULL              COMMENT '类别：肥料/药剂/苗木/工具/耗材',
    unit          VARCHAR(6)   NOT NULL              COMMENT '计量单位',
    unit_price    DECIMAL(8,2) NOT NULL              COMMENT '单价（元）',
    stock_qty     DECIMAL(10,2) NOT NULL DEFAULT 0   COMMENT '当前库存',
    safety_stock  DECIMAL(10,2) NOT NULL DEFAULT 0   COMMENT '安全库存',
    PRIMARY KEY (material_id),
    UNIQUE KEY uk_material_name (material_name),
    CONSTRAINT ck_material_price CHECK (unit_price >= 0),
    CONSTRAINT ck_material_stock CHECK (stock_qty >= 0),
    CONSTRAINT ck_material_safety CHECK (safety_stock >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='物料字典表';

DROP TABLE IF EXISTS material_consume;
CREATE TABLE material_consume (
    consume_id INT           NOT NULL AUTO_INCREMENT COMMENT '明细编号',
    record_id  VARCHAR(20)   NOT NULL                COMMENT '作业记录编号（外码）',
    material_id VARCHAR(10)  NOT NULL                COMMENT '物料编号（外码）',
    qty        DECIMAL(8,2)  NOT NULL                COMMENT '领用数量',
    unit       VARCHAR(6)    NOT NULL                COMMENT '计量单位',
    unit_price DECIMAL(8,2)  NOT NULL                COMMENT '领用单价',
    amount     DECIMAL(10,2) GENERATED ALWAYS AS (qty * unit_price) STORED COMMENT '金额（派生列）',
    PRIMARY KEY (consume_id),
    KEY idx_consume_record (record_id),
    KEY idx_consume_material (material_id),
    CONSTRAINT fk_consume_record FOREIGN KEY (record_id) REFERENCES work_record (record_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_consume_material FOREIGN KEY (material_id) REFERENCES material (material_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_consume_qty CHECK (qty > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='物料消耗明细表（不得以汇总数替代）';

SET FOREIGN_KEY_CHECKS = 1;
USE garden_maintenance;
SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- 4. L3 病虫害监测与防治
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS pest_category;
CREATE TABLE pest_category (
    pest_id    VARCHAR(10) NOT NULL                  COMMENT '病虫害种类编号',
    pest_name  VARCHAR(40) NOT NULL                  COMMENT '名称（中文）',
    pest_latin VARCHAR(60) DEFAULT NULL              COMMENT '拉丁名',
    host_plant VARCHAR(40) NOT NULL                  COMMENT '寄主植物',
    occur_rule VARCHAR(100) DEFAULT NULL             COMMENT '发生规律',
    harm_level VARCHAR(4)  NOT NULL                  COMMENT '危害等级：轻/中/重',
    season     VARCHAR(20) DEFAULT NULL              COMMENT '易发季节',
    PRIMARY KEY (pest_id),
    UNIQUE KEY uk_pest_name (pest_name),
    CONSTRAINT ck_pest_level CHECK (harm_level IN ('轻','中','重'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='病虫害种类表';

DROP TABLE IF EXISTS pest_monitor;
CREATE TABLE pest_monitor (
    monitor_id    VARCHAR(20)   NOT NULL             COMMENT '监测记录编号',
    green_id      VARCHAR(12)   NOT NULL             COMMENT '绿地编号（外码）',
    plant_type_id VARCHAR(10)   NOT NULL             COMMENT '植物种类编号（外码）',
    pest_id       VARCHAR(10)   NOT NULL             COMMENT '病虫害编号（外码）',
    occur_area    DECIMAL(8,2)  DEFAULT NULL         COMMENT '发生面积（平方米）',
    plant_count   INT           DEFAULT NULL         COMMENT '发生株数',
    harm_degree   VARCHAR(4)    NOT NULL             COMMENT '危害程度：轻/中/重',
    monitor_at    DATETIME      NOT NULL             COMMENT '监测时间',
    monitor_by    VARCHAR(20)   NOT NULL             COMMENT '监测人',
    photo_path    VARCHAR(200)  DEFAULT NULL         COMMENT '影像路径',
    PRIMARY KEY (monitor_id),
    KEY idx_monitor_green_time (green_id, monitor_at),
    KEY idx_monitor_pest (pest_id),
    KEY idx_monitor_plant (plant_type_id),
    CONSTRAINT fk_monitor_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_monitor_plant FOREIGN KEY (plant_type_id) REFERENCES plant_category (plant_type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_monitor_pest FOREIGN KEY (pest_id) REFERENCES pest_category (pest_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_monitor_degree CHECK (harm_degree IN ('轻','中','重')),
    CONSTRAINT ck_monitor_area CHECK (occur_area IS NULL OR occur_area > 0),
    CONSTRAINT ck_monitor_count CHECK (plant_count IS NULL OR plant_count > 0),
    CONSTRAINT ck_monitor_measure CHECK (occur_area IS NOT NULL OR plant_count IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='病虫害监测记录表';

DROP TABLE IF EXISTS pesticide;
CREATE TABLE pesticide (
    pesticide_id    VARCHAR(10)  NOT NULL            COMMENT '药剂编号',
    pesticide_name  VARCHAR(40)  NOT NULL            COMMENT '药剂名称',
    pesticide_type  VARCHAR(10)  NOT NULL            COMMENT '类型：生物/化学/物理',
    safety_interval SMALLINT     NOT NULL            COMMENT '安全间隔期（天）',
    unit            VARCHAR(6)   NOT NULL            COMMENT '计量单位',
    PRIMARY KEY (pesticide_id),
    UNIQUE KEY uk_pesticide_name (pesticide_name),
    CONSTRAINT ck_pesticide_type CHECK (pesticide_type IN ('生物','化学','物理')),
    CONSTRAINT ck_pesticide_interval CHECK (safety_interval BETWEEN 0 AND 60)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药剂字典表';

DROP TABLE IF EXISTS pest_control;
CREATE TABLE pest_control (
    control_id      VARCHAR(20)  NOT NULL            COMMENT '防治编号',
    monitor_id      VARCHAR(20)  NOT NULL            COMMENT '监测记录编号（外码，防治必须有监测依据）',
    method          VARCHAR(6)   NOT NULL            COMMENT '防治方式：生物/化学/物理',
    pesticide_id    VARCHAR(10)  DEFAULT NULL        COMMENT '药剂编号（外码，化学防治必填）',
    dosage          DECIMAL(8,2) DEFAULT NULL        COMMENT '用药量',
    dilution        VARCHAR(10)  DEFAULT NULL        COMMENT '稀释比例',
    work_at         DATETIME     NOT NULL            COMMENT '作业时间',
    work_org        VARCHAR(50)  NOT NULL            COMMENT '作业单位',
    safety_interval SMALLINT     DEFAULT NULL        COMMENT '安全间隔期（天）',
    effect          VARCHAR(10)  DEFAULT NULL        COMMENT '效果评价：有效/部分有效/无效',
    PRIMARY KEY (control_id),
    KEY idx_control_monitor (monitor_id),
    KEY idx_control_pesticide (pesticide_id),
    KEY idx_control_time (work_at),
    CONSTRAINT fk_control_monitor FOREIGN KEY (monitor_id) REFERENCES pest_monitor (monitor_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_control_pesticide FOREIGN KEY (pesticide_id) REFERENCES pesticide (pesticide_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_control_method CHECK (method IN ('生物','化学','物理')),
    CONSTRAINT ck_control_effect CHECK (effect IS NULL OR effect IN ('有效','部分有效','无效'))
    -- 说明：“化学防治必须有药剂”不能写成 CHECK：pesticide_id 参与外键级联动作，
    --      MySQL 8 禁止此类列出现在 CHECK 中，改由触发器 trg_pest_control_chem 保证
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='防治作业表';

-- ---------------------------------------------------------------------
-- 5. L4 灌溉与设施运行管理
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS irrigation_facility;
CREATE TABLE irrigation_facility (
    facility_id   VARCHAR(12)   NOT NULL             COMMENT '设施编号',
    green_id      VARCHAR(12)   NOT NULL             COMMENT '绿地编号（外码）',
    facility_type VARCHAR(10)   NOT NULL             COMMENT '设施类型：喷灌/滴灌/取水点/蓄水池/泵站',
    cover_area    DECIMAL(10,2) NOT NULL             COMMENT '覆盖面积（平方米）',
    start_date    DATE          NOT NULL             COMMENT '投运时间',
    status        VARCHAR(6)    NOT NULL DEFAULT '正常' COMMENT '运行状态：正常/故障/停用',
    PRIMARY KEY (facility_id),
    KEY idx_facility_green (green_id),
    KEY idx_facility_status (status),
    CONSTRAINT fk_facility_green FOREIGN KEY (green_id) REFERENCES green_space (green_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_facility_type CHECK (facility_type IN ('喷灌','滴灌','取水点','蓄水池','泵站')),
    CONSTRAINT ck_facility_status CHECK (status IN ('正常','故障','停用')),
    CONSTRAINT ck_facility_area CHECK (cover_area > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='灌溉设施表';

DROP TABLE IF EXISTS irrigation_record;
CREATE TABLE irrigation_record (
    irr_id           VARCHAR(20)  NOT NULL           COMMENT '灌溉记录编号',
    facility_id      VARCHAR(12)  NOT NULL           COMMENT '设施编号（外码）',
    start_at         DATETIME     NOT NULL           COMMENT '灌溉开始时间',
    end_at           DATETIME     NOT NULL           COMMENT '灌溉结束时间',
    irrigate_method  VARCHAR(10)  NOT NULL           COMMENT '灌溉方式：喷灌/滴灌/漫灌/人工',
    water_volume     DECIMAL(8,2) NOT NULL           COMMENT '用水量（立方米）',
    water_source     VARCHAR(6)   NOT NULL           COMMENT '水源类型：自来水/再生水/雨水',
    operator_id      INT          NOT NULL           COMMENT '执行人（外码 sys_user）',
    PRIMARY KEY (irr_id),
    KEY idx_irr_facility_time (facility_id, start_at),
    KEY idx_irr_source (water_source),
    CONSTRAINT fk_irr_facility FOREIGN KEY (facility_id) REFERENCES irrigation_facility (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_irr_operator FOREIGN KEY (operator_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_irr_time CHECK (end_at > start_at),
    CONSTRAINT ck_irr_volume CHECK (water_volume > 0),
    CONSTRAINT ck_irr_method CHECK (irrigate_method IN ('喷灌','滴灌','漫灌','人工')),
    CONSTRAINT ck_irr_source CHECK (water_source IN ('自来水','再生水','雨水'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='灌溉记录表（用水量按设施归集）';

DROP TABLE IF EXISTS facility_inspect;
CREATE TABLE facility_inspect (
    inspect_id   VARCHAR(20)  NOT NULL               COMMENT '巡检编号',
    facility_id  VARCHAR(12)  NOT NULL               COMMENT '设施编号（外码）',
    inspect_at   DATETIME     NOT NULL               COMMENT '巡检时间',
    inspector_id INT          NOT NULL               COMMENT '巡检人（外码 sys_user）',
    problem      VARCHAR(100) NOT NULL               COMMENT '发现问题',
    handle_type  VARCHAR(10)  NOT NULL               COMMENT '处理方式：现场处理/转维修/无需处理',
    repair_cost  DECIMAL(8,2) NOT NULL DEFAULT 0     COMMENT '维修费用（元）',
    finish_at    DATETIME     DEFAULT NULL           COMMENT '完成时间（转维修须闭环）',
    PRIMARY KEY (inspect_id),
    KEY idx_inspect_facility (facility_id, inspect_at),
    KEY idx_inspect_handle (handle_type),
    CONSTRAINT fk_inspect_facility FOREIGN KEY (facility_id) REFERENCES irrigation_facility (facility_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_inspect_inspector FOREIGN KEY (inspector_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_inspect_handle CHECK (handle_type IN ('现场处理','转维修','无需处理')),
    CONSTRAINT ck_inspect_cost CHECK (repair_cost >= 0),
    CONSTRAINT ck_inspect_finish CHECK (finish_at IS NULL OR finish_at >= inspect_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='巡检维修记录表';

-- ---------------------------------------------------------------------
-- 6. L5 公众服务与认建认养
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS adopt_apply;
CREATE TABLE adopt_apply (
    apply_id       VARCHAR(20)   NOT NULL            COMMENT '申请编号',
    applicant_type VARCHAR(4)    NOT NULL            COMMENT '申请人类型：单位/个人',
    applicant_name VARCHAR(50)   NOT NULL            COMMENT '申请人名称',
    contact        VARCHAR(20)   NOT NULL            COMMENT '联系方式',
    target_type    VARCHAR(6)    NOT NULL            COMMENT '认养对象类型：绿地/古树/设施',
    target_id      VARCHAR(12)   NOT NULL            COMMENT '认养对象编号（多态，触发器校验）',
    adopt_years    TINYINT       NOT NULL            COMMENT '认养期限（年）',
    apply_amount   DECIMAL(10,2) NOT NULL            COMMENT '认养金额（元）',
    apply_at       DATETIME      NOT NULL            COMMENT '申请时间',
    audit_status   VARCHAR(6)    NOT NULL DEFAULT '待审核' COMMENT '审核状态：待审核/通过/驳回',
    auditor_id     INT           DEFAULT NULL        COMMENT '审核人（外码 sys_user）',
    PRIMARY KEY (apply_id),
    KEY idx_apply_target (target_type, target_id),
    KEY idx_apply_status_time (audit_status, apply_at),
    CONSTRAINT fk_apply_auditor FOREIGN KEY (auditor_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_apply_type CHECK (applicant_type IN ('单位','个人')),
    CONSTRAINT ck_apply_target CHECK (target_type IN ('绿地','古树','设施')),
    CONSTRAINT ck_apply_years CHECK (adopt_years BETWEEN 1 AND 10),
    CONSTRAINT ck_apply_amount CHECK (apply_amount > 0),
    CONSTRAINT ck_apply_status CHECK (audit_status IN ('待审核','通过','驳回'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='认养申请表（认养对象“类型+编号”多态关联）';

DROP TABLE IF EXISTS adopt_agreement;
CREATE TABLE adopt_agreement (
    agreement_id     VARCHAR(20)   NOT NULL          COMMENT '协议编号',
    apply_id         VARCHAR(20)   NOT NULL          COMMENT '申请编号（外码，一份申请最多一份协议）',
    sign_at          DATE          NOT NULL          COMMENT '签订时间',
    agreement_amount DECIMAL(10,2) NOT NULL          COMMENT '协议金额（元）',
    perform_cycle    VARCHAR(4)    NOT NULL          COMMENT '履约周期：年/季',
    public_status    VARCHAR(6)    NOT NULL DEFAULT '未公示' COMMENT '公示状态：未公示/已公示',
    PRIMARY KEY (agreement_id),
    UNIQUE KEY uk_agreement_apply (apply_id),
    KEY idx_agreement_public (public_status),
    CONSTRAINT fk_agreement_apply FOREIGN KEY (apply_id) REFERENCES adopt_apply (apply_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_agreement_amount CHECK (agreement_amount > 0),
    CONSTRAINT ck_agreement_cycle CHECK (perform_cycle IN ('年','季')),
    CONSTRAINT ck_agreement_public CHECK (public_status IN ('未公示','已公示'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='认养协议表';

DROP TABLE IF EXISTS perform_record;
CREATE TABLE perform_record (
    perform_id   VARCHAR(20)  NOT NULL               COMMENT '履约编号',
    agreement_id VARCHAR(20)  NOT NULL               COMMENT '协议编号（外码）',
    period_no    TINYINT      NOT NULL               COMMENT '履约期次',
    perform_at   DATE         NOT NULL               COMMENT '履约时间',
    perform_type VARCHAR(6)   NOT NULL               COMMENT '履约方式：资金/物资/志愿服务',
    content      VARCHAR(100) DEFAULT NULL           COMMENT '履约内容',
    confirmer_id INT          NOT NULL               COMMENT '确认人（外码 sys_user）',
    PRIMARY KEY (perform_id),
    UNIQUE KEY uk_perform_period (agreement_id, period_no),
    KEY idx_perform_agreement (agreement_id),
    CONSTRAINT fk_perform_agreement FOREIGN KEY (agreement_id) REFERENCES adopt_agreement (agreement_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_perform_confirmer FOREIGN KEY (confirmer_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_perform_period CHECK (period_no BETWEEN 1 AND 40),
    CONSTRAINT ck_perform_type CHECK (perform_type IN ('资金','物资','志愿服务'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='履约记录表（同一协议同一期次唯一）';

DROP TABLE IF EXISTS public_feedback;
CREATE TABLE public_feedback (
    feedback_id   VARCHAR(20)  NOT NULL              COMMENT '反馈编号',
    reporter      VARCHAR(20)  NOT NULL              COMMENT '反馈人',
    contact       VARCHAR(20)  DEFAULT NULL          COMMENT '联系方式',
    fb_type       VARCHAR(10)  NOT NULL              COMMENT '反馈类型：设施损坏/病虫害/环境卫生/其他',
    location_desc VARCHAR(100) NOT NULL              COMMENT '位置描述',
    lng           DECIMAL(9,6) DEFAULT NULL          COMMENT '经度',
    lat           DECIMAL(9,6) DEFAULT NULL          COMMENT '纬度',
    fb_at         DATETIME     NOT NULL              COMMENT '反馈时间',
    handle_status VARCHAR(6)   NOT NULL DEFAULT '待受理' COMMENT '处理状态：待受理/处理中/已办结',
    reply         VARCHAR(200) DEFAULT NULL          COMMENT '回复内容（办结前必填）',
    handler_id    INT          DEFAULT NULL          COMMENT '处理人（外码 sys_user）',
    reply_at      DATETIME     DEFAULT NULL          COMMENT '回复时间',
    PRIMARY KEY (feedback_id),
    KEY idx_fb_status (handle_status, fb_at),
    KEY idx_fb_type (fb_type),
    CONSTRAINT fk_fb_handler FOREIGN KEY (handler_id) REFERENCES sys_user (user_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT ck_fb_type CHECK (fb_type IN ('设施损坏','病虫害','环境卫生','其他')),
    CONSTRAINT ck_fb_status CHECK (handle_status IN ('待受理','处理中','已办结')),
    CONSTRAINT ck_fb_reply CHECK (handle_status <> '已办结' OR reply IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='公众反馈表（办结须有回复）';

SET FOREIGN_KEY_CHECKS = 1;