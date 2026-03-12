/*
 Navicat PostgreSQL Dump SQL

 Source Server         : wls2-vector
 Source Server Type    : PostgreSQL
 Source Server Version : 150004 (150004)
 Source Host           : localhost:5433
 Source Catalog        : disney_agent
 Source Schema         : public

 Target Server Type    : PostgreSQL
 Target Server Version : 150004 (150004)
 File Encoding         : 65001

 Date: 12/03/2026 10:02:09
*/


-- ----------------------------
-- Type structure for vector
-- ----------------------------
DROP TYPE IF EXISTS "public"."vector";
CREATE TYPE "public"."vector" (
  INPUT = "public"."vector_in",
  OUTPUT = "public"."vector_out",
  RECEIVE = "public"."vector_recv",
  SEND = "public"."vector_send",
  TYPMOD_IN = "public"."vector_typmod_in",
  INTERNALLENGTH = VARIABLE,
  STORAGE = extended,
  CATEGORY = U,
  DELIMITER = ','
);

-- ----------------------------
-- Sequence structure for attractions_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."attractions_id_seq";
CREATE SEQUENCE "public"."attractions_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for crowd_calendar_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."crowd_calendar_id_seq";
CREATE SEQUENCE "public"."crowd_calendar_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for crowd_calendar_id_seq1
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."crowd_calendar_id_seq1";
CREATE SEQUENCE "public"."crowd_calendar_id_seq1" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for guide_targets_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."guide_targets_id_seq";
CREATE SEQUENCE "public"."guide_targets_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for guides_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."guides_id_seq";
CREATE SEQUENCE "public"."guides_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for shows_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."shows_id_seq";
CREATE SEQUENCE "public"."shows_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1;

-- ----------------------------
-- Sequence structure for wait_time_records_id_seq
-- ----------------------------
DROP SEQUENCE IF EXISTS "public"."wait_time_records_id_seq";
CREATE SEQUENCE "public"."wait_time_records_id_seq" 
INCREMENT 1
MINVALUE  1
MAXVALUE 9223372036854775807
START 1
CACHE 1;

-- ----------------------------
-- Table structure for attraction_profiles
-- ----------------------------
DROP TABLE IF EXISTS "public"."attraction_profiles";
CREATE TABLE "public"."attraction_profiles" (
  "attraction_id" int4 NOT NULL,
  "thrill_level" int2 DEFAULT 1,
  "indoor" bool DEFAULT true,
  "rain_sensitive" bool DEFAULT false,
  "water_project" bool DEFAULT false,
  "kid_friendly" bool DEFAULT false,
  "family_friendly" bool DEFAULT true,
  "couple_friendly" bool DEFAULT false,
  "min_height_cm" int2 DEFAULT 0,
  "worth_waiting_score" int2 DEFAULT 3,
  "tags" text[] COLLATE "pg_catalog"."default",
  "metadata" jsonb DEFAULT '{}'::jsonb,
  "updated_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP
)
;

-- ----------------------------
-- Table structure for attractions
-- ----------------------------
DROP TABLE IF EXISTS "public"."attractions";
CREATE TABLE "public"."attractions" (
  "id" int4 NOT NULL DEFAULT nextval('attractions_id_seq'::regclass),
  "name" varchar(255) COLLATE "pg_catalog"."default" NOT NULL,
  "area" varchar(100) COLLATE "pg_catalog"."default" NOT NULL,
  "is_single_rider" bool DEFAULT false,
  "created_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP,
  "display_name" varchar(255) COLLATE "pg_catalog"."default"
)
;

-- ----------------------------
-- Table structure for crowd_calendar
-- ----------------------------
DROP TABLE IF EXISTS "public"."crowd_calendar";
CREATE TABLE "public"."crowd_calendar" (
  "id" int4 NOT NULL GENERATED ALWAYS AS IDENTITY (
INCREMENT 1
MINVALUE  1
MAXVALUE 2147483647
START 1
CACHE 1
),
  "date" date NOT NULL,
  "weekday" varchar(10) COLLATE "pg_catalog"."default" NOT NULL,
  "closed" bool NOT NULL DEFAULT false,
  "crowd_percentage" int4 NOT NULL,
  "opening_hours" varchar(20) COLLATE "pg_catalog"."default",
  "icons" jsonb,
  "created_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP
)
;

-- ----------------------------
-- Table structure for guide_targets
-- ----------------------------
DROP TABLE IF EXISTS "public"."guide_targets";
CREATE TABLE "public"."guide_targets" (
  "id" int4 NOT NULL DEFAULT nextval('guide_targets_id_seq'::regclass),
  "guide_id" int8 NOT NULL,
  "target_id" int4 NOT NULL,
  "target_type" varchar(20) COLLATE "pg_catalog"."default" NOT NULL,
  "created_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP
)
;
COMMENT ON COLUMN "public"."guide_targets"."id" IS '关联 ID';
COMMENT ON COLUMN "public"."guide_targets"."guide_id" IS '攻略 ID';
COMMENT ON COLUMN "public"."guide_targets"."target_id" IS '目标 ID（景点 ID 或演出 ID）';
COMMENT ON COLUMN "public"."guide_targets"."target_type" IS '目标类型：attraction=景点，show=演出';
COMMENT ON COLUMN "public"."guide_targets"."created_at" IS '创建时间';
COMMENT ON TABLE "public"."guide_targets" IS '攻略与目标（景点/演出）的关联关系表';

-- ----------------------------
-- Table structure for guides
-- ----------------------------
DROP TABLE IF EXISTS "public"."guides";
CREATE TABLE "public"."guides" (
  "id" int4 NOT NULL DEFAULT nextval('guides_id_seq'::regclass),
  "title" varchar(255) COLLATE "pg_catalog"."default" NOT NULL,
  "content" text COLLATE "pg_catalog"."default" NOT NULL,
  "rich_context" text COLLATE "pg_catalog"."default",
  "source" varchar(100) COLLATE "pg_catalog"."default",
  "tags" text[] COLLATE "pg_catalog"."default",
  "embedding" vector(1024),
  "metadata" jsonb DEFAULT '{}'::jsonb,
  "created_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP
)
;
COMMENT ON COLUMN "public"."guides"."id" IS '攻略 ID';
COMMENT ON COLUMN "public"."guides"."title" IS '攻略标题';
COMMENT ON COLUMN "public"."guides"."content" IS '攻略正文内容';
COMMENT ON COLUMN "public"."guides"."rich_context" IS '丰富的上下文信息';
COMMENT ON COLUMN "public"."guides"."source" IS '攻略来源';
COMMENT ON COLUMN "public"."guides"."tags" IS '攻略标签数组';
COMMENT ON COLUMN "public"."guides"."embedding" IS '攻略内容的向量嵌入，用于语义检索';
COMMENT ON COLUMN "public"."guides"."metadata" IS '元数据，如作者、点赞数等';
COMMENT ON COLUMN "public"."guides"."created_at" IS '创建时间';
COMMENT ON COLUMN "public"."guides"."updated_at" IS '更新时间';
COMMENT ON TABLE "public"."guides" IS '统一攻略表，可关联多个景点或演出';

-- ----------------------------
-- Table structure for shows
-- ----------------------------
DROP TABLE IF EXISTS "public"."shows";
CREATE TABLE "public"."shows" (
  "id" int4 NOT NULL DEFAULT nextval('shows_id_seq'::regclass),
  "name" varchar(100) COLLATE "pg_catalog"."default" NOT NULL,
  "location" varchar(200) COLLATE "pg_catalog"."default" NOT NULL,
  "times" text[] COLLATE "pg_catalog"."default" NOT NULL,
  "duration" int4 NOT NULL,
  "notes" text COLLATE "pg_catalog"."default",
  "created_at" timestamp(6) DEFAULT CURRENT_TIMESTAMP,
  "updated_at" timestamp(6) DEFAULT CURRENT_TIMESTAMP
)
;
COMMENT ON COLUMN "public"."shows"."name" IS '演出名称';
COMMENT ON COLUMN "public"."shows"."location" IS '演出地点';
COMMENT ON COLUMN "public"."shows"."times" IS '演出时间数组';
COMMENT ON COLUMN "public"."shows"."duration" IS '演出时长 (分钟)';
COMMENT ON COLUMN "public"."shows"."notes" IS '备注信息';
COMMENT ON TABLE "public"."shows" IS '上海迪士尼演出表';

-- ----------------------------
-- Table structure for wait_time_records
-- ----------------------------
DROP TABLE IF EXISTS "public"."wait_time_records";
CREATE TABLE "public"."wait_time_records" (
  "id" int8 NOT NULL DEFAULT nextval('wait_time_records_id_seq'::regclass),
  "attraction_id" int4,
  "wait_time" int4 NOT NULL,
  "status" varchar(20) COLLATE "pg_catalog"."default" DEFAULT 'open'::character varying,
  "recorded_at" timestamptz(6) DEFAULT CURRENT_TIMESTAMP,
  "time_slot" time(6) GENERATED ALWAYS AS (
((date_trunc('hour'::text, (recorded_at AT TIME ZONE 'Asia/Shanghai'::text)) + ((((EXTRACT(minute FROM (recorded_at AT TIME ZONE 'Asia/Shanghai'::text)))::integer / 30))::double precision * '00:30:00'::interval)))::time without time zone
) STORED
)
;

-- ----------------------------
-- Function structure for array_to_vector
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."array_to_vector"(_float4, int4, bool);
CREATE FUNCTION "public"."array_to_vector"(_float4, int4, bool)
  RETURNS "public"."vector" AS '$libdir/vector', 'array_to_vector'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for array_to_vector
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."array_to_vector"(_numeric, int4, bool);
CREATE FUNCTION "public"."array_to_vector"(_numeric, int4, bool)
  RETURNS "public"."vector" AS '$libdir/vector', 'array_to_vector'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for array_to_vector
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."array_to_vector"(_int4, int4, bool);
CREATE FUNCTION "public"."array_to_vector"(_int4, int4, bool)
  RETURNS "public"."vector" AS '$libdir/vector', 'array_to_vector'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for array_to_vector
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."array_to_vector"(_float8, int4, bool);
CREATE FUNCTION "public"."array_to_vector"(_float8, int4, bool)
  RETURNS "public"."vector" AS '$libdir/vector', 'array_to_vector'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for cosine_distance
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."cosine_distance"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."cosine_distance"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'cosine_distance'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for hnswhandler
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."hnswhandler"(internal);
CREATE FUNCTION "public"."hnswhandler"(internal)
  RETURNS "pg_catalog"."index_am_handler" AS '$libdir/vector', 'hnswhandler'
  LANGUAGE c VOLATILE
  COST 1;

-- ----------------------------
-- Function structure for inner_product
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."inner_product"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."inner_product"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'inner_product'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for ivfflathandler
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."ivfflathandler"(internal);
CREATE FUNCTION "public"."ivfflathandler"(internal)
  RETURNS "pg_catalog"."index_am_handler" AS '$libdir/vector', 'ivfflathandler'
  LANGUAGE c VOLATILE
  COST 1;

-- ----------------------------
-- Function structure for l1_distance
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."l1_distance"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."l1_distance"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'l1_distance'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for l2_distance
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."l2_distance"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."l2_distance"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'l2_distance'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for update_updated_at_column
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."update_updated_at_column"();
CREATE FUNCTION "public"."update_updated_at_column"()
  RETURNS "pg_catalog"."trigger" AS $BODY$
BEGIN
  NEW.updated_at = CURRENT_TIMESTAMP;
  RETURN NEW;
END;
$BODY$
  LANGUAGE plpgsql VOLATILE
  COST 100;

-- ----------------------------
-- Function structure for vector
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector"("public"."vector", int4, bool);
CREATE FUNCTION "public"."vector"("public"."vector", int4, bool)
  RETURNS "public"."vector" AS '$libdir/vector', 'vector'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_accum
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_accum"(_float8, "public"."vector");
CREATE FUNCTION "public"."vector_accum"(_float8, "public"."vector")
  RETURNS "pg_catalog"."_float8" AS '$libdir/vector', 'vector_accum'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_add
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_add"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_add"("public"."vector", "public"."vector")
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_add'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_avg
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_avg"(_float8);
CREATE FUNCTION "public"."vector_avg"(_float8)
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_avg'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_cmp
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_cmp"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_cmp"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."int4" AS '$libdir/vector', 'vector_cmp'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_combine
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_combine"(_float8, _float8);
CREATE FUNCTION "public"."vector_combine"(_float8, _float8)
  RETURNS "pg_catalog"."_float8" AS '$libdir/vector', 'vector_combine'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_dims
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_dims"("public"."vector");
CREATE FUNCTION "public"."vector_dims"("public"."vector")
  RETURNS "pg_catalog"."int4" AS '$libdir/vector', 'vector_dims'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_eq
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_eq"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_eq"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_eq'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_ge
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_ge"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_ge"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_ge'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_gt
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_gt"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_gt"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_gt'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_in
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_in"(cstring, oid, int4);
CREATE FUNCTION "public"."vector_in"(cstring, oid, int4)
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_in'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_l2_squared_distance
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_l2_squared_distance"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_l2_squared_distance"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'vector_l2_squared_distance'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_le
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_le"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_le"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_le'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_lt
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_lt"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_lt"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_lt'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_mul
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_mul"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_mul"("public"."vector", "public"."vector")
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_mul'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_ne
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_ne"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_ne"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."bool" AS '$libdir/vector', 'vector_ne'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_negative_inner_product
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_negative_inner_product"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_negative_inner_product"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'vector_negative_inner_product'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_norm
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_norm"("public"."vector");
CREATE FUNCTION "public"."vector_norm"("public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'vector_norm'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_out
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_out"("public"."vector");
CREATE FUNCTION "public"."vector_out"("public"."vector")
  RETURNS "pg_catalog"."cstring" AS '$libdir/vector', 'vector_out'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_recv
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_recv"(internal, oid, int4);
CREATE FUNCTION "public"."vector_recv"(internal, oid, int4)
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_recv'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_send
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_send"("public"."vector");
CREATE FUNCTION "public"."vector_send"("public"."vector")
  RETURNS "pg_catalog"."bytea" AS '$libdir/vector', 'vector_send'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_spherical_distance
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_spherical_distance"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_spherical_distance"("public"."vector", "public"."vector")
  RETURNS "pg_catalog"."float8" AS '$libdir/vector', 'vector_spherical_distance'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_sub
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_sub"("public"."vector", "public"."vector");
CREATE FUNCTION "public"."vector_sub"("public"."vector", "public"."vector")
  RETURNS "public"."vector" AS '$libdir/vector', 'vector_sub'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_to_float4
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_to_float4"("public"."vector", int4, bool);
CREATE FUNCTION "public"."vector_to_float4"("public"."vector", int4, bool)
  RETURNS "pg_catalog"."_float4" AS '$libdir/vector', 'vector_to_float4'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- Function structure for vector_typmod_in
-- ----------------------------
DROP FUNCTION IF EXISTS "public"."vector_typmod_in"(_cstring);
CREATE FUNCTION "public"."vector_typmod_in"(_cstring)
  RETURNS "pg_catalog"."int4" AS '$libdir/vector', 'vector_typmod_in'
  LANGUAGE c IMMUTABLE STRICT
  COST 1;

-- ----------------------------
-- View structure for v_attraction_dashboard
-- ----------------------------
DROP VIEW IF EXISTS "public"."v_attraction_dashboard";
CREATE VIEW "public"."v_attraction_dashboard" AS  WITH latest_wait AS (
         SELECT DISTINCT ON (wait_time_records.attraction_id) wait_time_records.attraction_id,
            wait_time_records.wait_time,
            wait_time_records.status,
            wait_time_records.recorded_at
           FROM wait_time_records
          ORDER BY wait_time_records.attraction_id, wait_time_records.recorded_at DESC
        )
 SELECT a.id,
    a.display_name,
    a.area,
    lw.wait_time AS current_wait,
    lw.status,
    p.thrill_level,
    p.worth_waiting_score,
    p.indoor,
    p.rain_sensitive,
    p.tags
   FROM attractions a
     LEFT JOIN latest_wait lw ON a.id = lw.attraction_id
     LEFT JOIN attraction_profiles p ON a.id = p.attraction_id;

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."attractions_id_seq"
OWNED BY "public"."attractions"."id";
SELECT setval('"public"."attractions_id_seq"', 105, true);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."crowd_calendar_id_seq"
OWNED BY "public"."crowd_calendar"."id";
SELECT setval('"public"."crowd_calendar_id_seq"', 222, true);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."crowd_calendar_id_seq1"
OWNED BY "public"."crowd_calendar"."id";
SELECT setval('"public"."crowd_calendar_id_seq1"', 1, false);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."guide_targets_id_seq"
OWNED BY "public"."guide_targets"."id";
SELECT setval('"public"."guide_targets_id_seq"', 124, true);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."guides_id_seq"
OWNED BY "public"."guides"."id";
SELECT setval('"public"."guides_id_seq"', 81, true);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."shows_id_seq"
OWNED BY "public"."shows"."id";
SELECT setval('"public"."shows_id_seq"', 7, true);

-- ----------------------------
-- Alter sequences owned by
-- ----------------------------
ALTER SEQUENCE "public"."wait_time_records_id_seq"
OWNED BY "public"."wait_time_records"."id";
SELECT setval('"public"."wait_time_records_id_seq"', 230580, true);

-- ----------------------------
-- Indexes structure for table attraction_profiles
-- ----------------------------
CREATE INDEX "idx_profiles_tags" ON "public"."attraction_profiles" USING gin (
  "tags" COLLATE "pg_catalog"."default" "pg_catalog"."array_ops"
);

-- ----------------------------
-- Primary Key structure for table attraction_profiles
-- ----------------------------
ALTER TABLE "public"."attraction_profiles" ADD CONSTRAINT "attraction_profiles_pkey" PRIMARY KEY ("attraction_id");

-- ----------------------------
-- Indexes structure for table attractions
-- ----------------------------
CREATE INDEX "idx_attractions_area" ON "public"."attractions" USING btree (
  "area" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST
);

-- ----------------------------
-- Uniques structure for table attractions
-- ----------------------------
ALTER TABLE "public"."attractions" ADD CONSTRAINT "attractions_name_key" UNIQUE ("name");

-- ----------------------------
-- Primary Key structure for table attractions
-- ----------------------------
ALTER TABLE "public"."attractions" ADD CONSTRAINT "attractions_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Uniques structure for table crowd_calendar
-- ----------------------------
ALTER TABLE "public"."crowd_calendar" ADD CONSTRAINT "unique_date" UNIQUE ("date");

-- ----------------------------
-- Primary Key structure for table crowd_calendar
-- ----------------------------
ALTER TABLE "public"."crowd_calendar" ADD CONSTRAINT "crowd_calendar_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Indexes structure for table guide_targets
-- ----------------------------
CREATE INDEX "idx_guide_targets_composite" ON "public"."guide_targets" USING btree (
  "target_type" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST,
  "target_id" "pg_catalog"."int4_ops" ASC NULLS LAST
);
CREATE INDEX "idx_guide_targets_full" ON "public"."guide_targets" USING btree (
  "guide_id" "pg_catalog"."int8_ops" ASC NULLS LAST,
  "target_type" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST,
  "target_id" "pg_catalog"."int4_ops" ASC NULLS LAST
);
CREATE INDEX "idx_guide_targets_guide_id" ON "public"."guide_targets" USING btree (
  "guide_id" "pg_catalog"."int8_ops" ASC NULLS LAST
);
CREATE INDEX "idx_guide_targets_target_id" ON "public"."guide_targets" USING btree (
  "target_id" "pg_catalog"."int4_ops" ASC NULLS LAST
);
CREATE INDEX "idx_guide_targets_target_type" ON "public"."guide_targets" USING btree (
  "target_type" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST
);

-- ----------------------------
-- Uniques structure for table guide_targets
-- ----------------------------
ALTER TABLE "public"."guide_targets" ADD CONSTRAINT "guide_targets_guide_id_target_id_target_type_key" UNIQUE ("guide_id", "target_id", "target_type");

-- ----------------------------
-- Checks structure for table guide_targets
-- ----------------------------
ALTER TABLE "public"."guide_targets" ADD CONSTRAINT "guide_targets_target_type_check" CHECK (target_type::text = ANY (ARRAY['attraction'::character varying, 'show'::character varying]::text[]));

-- ----------------------------
-- Primary Key structure for table guide_targets
-- ----------------------------
ALTER TABLE "public"."guide_targets" ADD CONSTRAINT "guide_targets_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Indexes structure for table guides
-- ----------------------------
CREATE INDEX "idx_guides_created_at" ON "public"."guides" USING btree (
  "created_at" "pg_catalog"."timestamptz_ops" DESC NULLS FIRST
);
CREATE INDEX "idx_guides_tags" ON "public"."guides" USING gin (
  "tags" COLLATE "pg_catalog"."default" "pg_catalog"."array_ops"
);

-- ----------------------------
-- Triggers structure for table guides
-- ----------------------------
CREATE TRIGGER "update_guides_updated_at" BEFORE UPDATE ON "public"."guides"
FOR EACH ROW
EXECUTE PROCEDURE "public"."update_updated_at_column"();

-- ----------------------------
-- Primary Key structure for table guides
-- ----------------------------
ALTER TABLE "public"."guides" ADD CONSTRAINT "guides_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Indexes structure for table shows
-- ----------------------------
CREATE INDEX "idx_shows_location" ON "public"."shows" USING btree (
  "location" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST
);
CREATE INDEX "idx_shows_name" ON "public"."shows" USING btree (
  "name" COLLATE "pg_catalog"."default" "pg_catalog"."text_ops" ASC NULLS LAST
);

-- ----------------------------
-- Primary Key structure for table shows
-- ----------------------------
ALTER TABLE "public"."shows" ADD CONSTRAINT "shows_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Primary Key structure for table wait_time_records
-- ----------------------------
ALTER TABLE "public"."wait_time_records" ADD CONSTRAINT "wait_time_records_pkey" PRIMARY KEY ("id");

-- ----------------------------
-- Foreign Keys structure for table attraction_profiles
-- ----------------------------
ALTER TABLE "public"."attraction_profiles" ADD CONSTRAINT "fk_profile_attraction" FOREIGN KEY ("attraction_id") REFERENCES "public"."attractions" ("id") ON DELETE CASCADE ON UPDATE NO ACTION;

-- ----------------------------
-- Foreign Keys structure for table guide_targets
-- ----------------------------
ALTER TABLE "public"."guide_targets" ADD CONSTRAINT "fk_guide_targets_guide" FOREIGN KEY ("guide_id") REFERENCES "public"."guides" ("id") ON DELETE CASCADE ON UPDATE NO ACTION;

-- ----------------------------
-- Foreign Keys structure for table wait_time_records
-- ----------------------------
ALTER TABLE "public"."wait_time_records" ADD CONSTRAINT "wait_time_records_attraction_id_fkey" FOREIGN KEY ("attraction_id") REFERENCES "public"."attractions" ("id") ON DELETE CASCADE ON UPDATE NO ACTION;
