--
-- PostgreSQL database dump
--

\restrict s9zwsS6UGgPfzIrclswxNt1pvMVH5rygJrLYJjsCWLOfWVgSoUnwSsY8qEnDbpw

-- Dumped from database version 18.6 (Ubuntu 18.6-1.pgdg24.04+2)
-- Dumped by pg_dump version 18.4

-- Started on 2026-12-30 12:16:06

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 8 (class 2615 OID 2200)
-- Name: public; Type: SCHEMA; Schema: -; Owner: crm_saas_app
--

-- *not* creating schema, since initdb creates it


ALTER SCHEMA public OWNER TO crm_saas_app;

--
-- TOC entry 2 (class 3079 OID 99243)
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- TOC entry 5272 (class 0 OID 0)
-- Dependencies: 2
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- TOC entry 814 (class 1255 OID 99281)
-- Name: bulk_delete_attributes(integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.bulk_delete_attributes(p_ids integer[]) RETURNS integer
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_count integer;
      BEGIN
          DELETE FROM attributes WHERE id = ANY(p_ids);
          GET DIAGNOSTICS v_count = ROW_COUNT;
          RETURN v_count;
      END;
      $$;


ALTER FUNCTION public.bulk_delete_attributes(p_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 685 (class 1255 OID 99282)
-- Name: create_google_export_batch(integer, integer, integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.create_google_export_batch(p_user_id integer, p_account_id integer, p_total integer, p_details jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO contact_export_batches (
        user_id, account_id, total_contacts, exported_count, status, details, created_at, updated_at
    )
    VALUES (
        p_user_id, p_account_id, COALESCE(p_total, 0), COALESCE(p_total, 0), 'completed', p_details, NOW(), NOW()
    )
    RETURNING id INTO v_id;

    RETURN jsonb_build_object('id', v_id);
END;
$$;


ALTER FUNCTION public.create_google_export_batch(p_user_id integer, p_account_id integer, p_total integer, p_details jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 745 (class 1255 OID 129343)
-- Name: create_platform_notification(text, text, text, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.create_platform_notification(p_title text, p_message text, p_type text DEFAULT 'info'::text, p_metadata jsonb DEFAULT '{}'::jsonb) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
    DECLARE
      v_id BIGINT;
    BEGIN
      INSERT INTO public.platform_notifications (title, message, type, is_read, metadata, created_at)
      VALUES (p_title, p_message, COALESCE(p_type, 'info'), FALSE, COALESCE(p_metadata, '{}'::jsonb), NOW())
      RETURNING id INTO v_id;
      RETURN v_id;
    END;
    $$;


ALTER FUNCTION public.create_platform_notification(p_title text, p_message text, p_type text, p_metadata jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 538 (class 1255 OID 99283)
-- Name: delete_all_attributes(text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_all_attributes(p_entity_type text DEFAULT NULL::text, p_search text DEFAULT NULL::text) RETURNS integer
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_count integer;
      BEGIN
          DELETE FROM attributes w
          WHERE (p_entity_type IS NULL OR p_entity_type = 'all' OR LOWER(w.entity_type) = LOWER(p_entity_type))
            AND (p_search IS NULL OR p_search = '' OR w.name ILIKE '%' || p_search || '%' OR w.code ILIKE '%' || p_search || '%');
          GET DIAGNOSTICS v_count = ROW_COUNT;
          RETURN v_count;
      END;
      $$;


ALTER FUNCTION public.delete_all_attributes(p_entity_type text, p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 829 (class 1255 OID 99284)
-- Name: delete_all_persons(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_all_persons() RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    -- Delete quote child records and quotes
    DELETE FROM quote_items WHERE quote_id IN (SELECT id FROM quotes WHERE person_id IS NOT NULL);
    DELETE FROM lead_quotes WHERE quote_id IN (SELECT id FROM quotes WHERE person_id IS NOT NULL);
    DELETE FROM quotes WHERE person_id IS NOT NULL;

    -- Unbind or remove other related records
    UPDATE leads SET person_id = NULL WHERE person_id IS NOT NULL;
    UPDATE emails SET person_id = NULL WHERE person_id IS NOT NULL;
    DELETE FROM activity_participants WHERE person_id IS NOT NULL;
    DELETE FROM contact_export_batch_items WHERE person_id IS NOT NULL;
    DELETE FROM person_activities;
    DELETE FROM person_tags;

    DELETE FROM persons;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted;
END;
$$;


ALTER FUNCTION public.delete_all_persons() OWNER TO crm_saas_app;

--
-- TOC entry 784 (class 1255 OID 99285)
-- Name: delete_attribute(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_attribute(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM attributes WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_attribute(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 638 (class 1255 OID 99286)
-- Name: delete_campaign(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_campaign(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM marketing_campaigns WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_campaign(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 614 (class 1255 OID 99287)
-- Name: delete_email_template(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_email_template(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM email_templates WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_email_template(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 719 (class 1255 OID 99288)
-- Name: delete_event(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_event(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM marketing_events WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_event(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 563 (class 1255 OID 99289)
-- Name: delete_group(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_group(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM groups WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_group(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 806 (class 1255 OID 99290)
-- Name: delete_import_record(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_import_record(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      DECLARE
        v_deleted integer;
      BEGIN
        DELETE FROM imports WHERE id = p_id;
        GET DIAGNOSTICS v_deleted = ROW_COUNT;
        RETURN v_deleted > 0;
      END;
      $$;


ALTER FUNCTION public.delete_import_record(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 678 (class 1255 OID 99291)
-- Name: delete_organization(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_organization(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted boolean := false;
BEGIN
    DELETE FROM organizations WHERE id = p_id;
    IF FOUND THEN
        v_deleted := true;
    END IF;
    RETURN v_deleted;
END;
$$;


ALTER FUNCTION public.delete_organization(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 581 (class 1255 OID 99292)
-- Name: delete_person(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_person(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    -- Delete quote child records and quotes for this person
    DELETE FROM quote_items WHERE quote_id IN (SELECT id FROM quotes WHERE person_id = p_id);
    DELETE FROM lead_quotes WHERE quote_id IN (SELECT id FROM quotes WHERE person_id = p_id);
    DELETE FROM quotes WHERE person_id = p_id;

    -- Unbind or remove other related records
    UPDATE leads SET person_id = NULL WHERE person_id = p_id;
    UPDATE emails SET person_id = NULL WHERE person_id = p_id;
    DELETE FROM activity_participants WHERE person_id = p_id;
    DELETE FROM contact_export_batch_items WHERE person_id = p_id;
    DELETE FROM person_activities WHERE person_id = p_id;
    DELETE FROM person_tags WHERE person_id = p_id;

    DELETE FROM persons WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_person(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 708 (class 1255 OID 99293)
-- Name: delete_pipeline(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_pipeline(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_is_default BOOLEAN;
    v_default_id INTEGER;
    v_default_stage_id INTEGER;
    v_deleted INTEGER;
BEGIN
    SELECT is_default INTO v_is_default FROM lead_pipelines WHERE id = p_id;
    IF v_is_default IS TRUE THEN
        RAISE EXCEPTION 'Default pipeline cannot be deleted.';
    END IF;

    -- Migrate leads to default pipeline
    SELECT id INTO v_default_id FROM lead_pipelines WHERE is_default = TRUE LIMIT 1;
    IF v_default_id IS NOT NULL THEN
        SELECT id INTO v_default_stage_id FROM lead_pipeline_stages WHERE lead_pipeline_id = v_default_id ORDER BY sort_order ASC LIMIT 1;
        UPDATE leads SET lead_pipeline_id = v_default_id, lead_pipeline_stage_id = v_default_stage_id WHERE lead_pipeline_id = p_id;
    END IF;

    DELETE FROM lead_pipelines WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_pipeline(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 728 (class 1255 OID 99294)
-- Name: delete_role(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_role(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_user_count INTEGER;
    v_deleted INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_user_count FROM users WHERE role_id = p_id;
    IF v_user_count > 0 THEN
        RAISE EXCEPTION 'Cannot delete role because it is assigned to % user(s).', v_user_count;
    END IF;

    DELETE FROM roles WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_role(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 606 (class 1255 OID 129337)
-- Name: delete_saas_tenant(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_saas_tenant(p_tenant_id bigint) RETURNS TABLE(id bigint, name text, slug text)
    LANGUAGE plpgsql
    AS $$
    DECLARE
      v_tenant RECORD;
    BEGIN
      DELETE FROM public.platform_payments WHERE tenant_id = p_tenant_id;
      DELETE FROM public.platform_subscriptions WHERE tenant_id = p_tenant_id;
      DELETE FROM public.leads WHERE tenant_id = p_tenant_id;
      DELETE FROM public.persons WHERE tenant_id = p_tenant_id;
      DELETE FROM public.users WHERE tenant_id = p_tenant_id;
      DELETE FROM public.roles WHERE tenant_id = p_tenant_id;
      DELETE FROM public.saas_tenants WHERE saas_tenants.id = p_tenant_id
        RETURNING saas_tenants.id::BIGINT, saas_tenants.name::TEXT, saas_tenants.slug::TEXT INTO v_tenant;

      IF v_tenant.id IS NOT NULL THEN
        RETURN QUERY SELECT v_tenant.id, v_tenant.name, v_tenant.slug;
      END IF;
    END;
    $$;


ALTER FUNCTION public.delete_saas_tenant(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 586 (class 1255 OID 99295)
-- Name: delete_source(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_source(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM lead_sources WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_source(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 783 (class 1255 OID 99296)
-- Name: delete_tag(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_tag(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM tags WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_tag(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 821 (class 1255 OID 99297)
-- Name: delete_type(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_type(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM lead_types WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_type(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 701 (class 1255 OID 99298)
-- Name: delete_user(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_user(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM users WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_user(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 711 (class 1255 OID 99299)
-- Name: delete_warehouse(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_warehouse(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM warehouses WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_warehouse(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 766 (class 1255 OID 99300)
-- Name: delete_web_form(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_web_form(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM web_forms WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_web_form(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 677 (class 1255 OID 99301)
-- Name: delete_webhook(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_webhook(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM webhooks WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_webhook(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 651 (class 1255 OID 99302)
-- Name: delete_workflow(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.delete_workflow(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    DELETE FROM workflows WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.delete_workflow(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 837 (class 1255 OID 99303)
-- Name: disconnect_google_account(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.disconnect_google_account(p_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_deleted INTEGER;
BEGIN
    UPDATE google_contact_accounts SET is_active = FALSE, updated_at = NOW() WHERE id = p_id;
    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RETURN v_deleted > 0;
END;
$$;


ALTER FUNCTION public.disconnect_google_account(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 650 (class 1255 OID 120481)
-- Name: find_super_admin_for_login(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.find_super_admin_for_login(p_email text) RETURNS TABLE(id bigint, name text, email text, password_hash text, status text)
    LANGUAGE sql STABLE
    AS $$
      SELECT admin.id::BIGINT, admin.name::TEXT, admin.email::TEXT,
             admin.password_hash::TEXT, admin.status::TEXT
        FROM public.saas_super_admins admin
       WHERE admin.email = p_email
       LIMIT 1;
    $$;


ALTER FUNCTION public.find_super_admin_for_login(p_email text) OWNER TO crm_saas_app;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 400 (class 1259 OID 99304)
-- Name: email_attachments; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.email_attachments (
    id integer NOT NULL,
    name character varying(255) DEFAULT NULL::character varying,
    path character varying(255) NOT NULL,
    size integer,
    content_type character varying(255) DEFAULT NULL::character varying,
    content_id character varying(255) DEFAULT NULL::character varying,
    email_id integer NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.email_attachments FORCE ROW LEVEL SECURITY;


ALTER TABLE public.email_attachments OWNER TO crm_saas_app;

--
-- TOC entry 613 (class 1255 OID 99316)
-- Name: fn_add_email_attachment(character varying, character varying, integer, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_add_email_attachment(p_name character varying, p_path character varying, p_size integer, p_content_type character varying, p_email_id integer) RETURNS SETOF public.email_attachments
    LANGUAGE plpgsql
    AS $$
      DECLARE
        v_id integer;
      BEGIN
        INSERT INTO public.email_attachments (name, path, size, content_type, email_id, created_at)
        VALUES (p_name, p_path, p_size, p_content_type, p_email_id, CURRENT_TIMESTAMP)
        RETURNING id INTO v_id;

        RETURN QUERY SELECT * FROM public.email_attachments WHERE id = v_id;
      END;
      $$;


ALTER FUNCTION public.fn_add_email_attachment(p_name character varying, p_path character varying, p_size integer, p_content_type character varying, p_email_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 544 (class 1255 OID 115062)
-- Name: fn_add_lead_product(integer, integer, integer, numeric, integer, integer, boolean, character varying, integer, date, date); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_add_lead_product(p_lead_id integer, p_product_id integer, p_quantity integer DEFAULT 1, p_price numeric DEFAULT NULL::numeric, p_warehouse_id integer DEFAULT NULL::integer, p_warehouse_location_id integer DEFAULT NULL::integer, p_is_recurring boolean DEFAULT false, p_billing_cycle character varying DEFAULT NULL::character varying, p_contract_duration integer DEFAULT 1, p_contract_start_date date DEFAULT NULL::date, p_contract_end_date date DEFAULT NULL::date) RETURNS TABLE(id integer, lead_id integer, product_id integer, product_name character varying, sku character varying, quantity integer, price numeric, amount numeric, created_at timestamp without time zone, updated_at timestamp without time zone, warehouse_id integer, warehouse_location_id integer, is_recurring boolean, billing_cycle character varying, contract_duration integer, contract_start_date date, contract_end_date date)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_price  numeric;
          v_qty    integer := GREATEST(1, COALESCE(p_quantity, 1));
          v_duration integer := GREATEST(1, COALESCE(p_contract_duration, 1));
          v_amount numeric;
          v_id     integer;
          v_start  date := p_contract_start_date;
          v_end    date := p_contract_end_date;
          v_tenant_id integer;
      BEGIN
          -- Determine tenant_id from parent lead
          SELECT leads.tenant_id INTO v_tenant_id FROM public.leads WHERE leads.id = p_lead_id;
          IF v_tenant_id IS NULL THEN
              v_tenant_id := NULLIF(current_setting('app.current_tenant_id', true), '')::integer;
          END IF;

          IF p_price IS NULL THEN
              SELECT products.price INTO v_price FROM public.products WHERE products.id = p_product_id;
          ELSE
              v_price := p_price;
          END IF;
          v_price := COALESCE(v_price, 0);

          -- If recurring, calculate total amount based on duration (in months) and cycle:
          IF p_is_recurring THEN
              IF LOWER(COALESCE(p_billing_cycle, 'monthly')) IN ('yearly', 'annually') THEN
                  v_amount := v_qty * v_price * GREATEST(1, ROUND(v_duration::numeric / 12.0));
              ELSIF LOWER(p_billing_cycle) = 'half-yearly' THEN
                  v_amount := v_qty * v_price * GREATEST(1, ROUND(v_duration::numeric / 6.0));
              ELSIF LOWER(p_billing_cycle) = 'quarterly' THEN
                  v_amount := v_qty * v_price * GREATEST(1, ROUND(v_duration::numeric / 3.0));
              ELSE -- default monthly
                  v_amount := v_qty * v_price * v_duration;
              END IF;

              IF v_start IS NULL THEN
                  v_start := CURRENT_DATE;
              END IF;
              IF v_end IS NULL THEN
                  v_end := (v_start + (v_duration || ' months')::interval - interval '1 day')::date;
              END IF;
          ELSE
              v_amount := v_qty * v_price;
              v_start := NULL;
              v_end := NULL;
          END IF;

          INSERT INTO public.lead_products (
              lead_id, product_id, quantity, price, amount, 
              warehouse_id, warehouse_location_id, 
              is_recurring, billing_cycle, contract_duration,
              contract_start_date, contract_end_date,
              tenant_id,
              created_at, updated_at
          )
          VALUES (
              p_lead_id, p_product_id, v_qty, v_price, v_amount, 
              p_warehouse_id, p_warehouse_location_id, 
              COALESCE(p_is_recurring, false), p_billing_cycle, v_duration,
              v_start, v_end,
              v_tenant_id,
              NOW(), NOW()
          )
          RETURNING lead_products.id INTO v_id;

          -- Update lead value
          UPDATE public.leads
          SET lead_value = (SELECT COALESCE(SUM(lp.amount), 0) FROM public.lead_products lp WHERE lp.lead_id = p_lead_id)
          WHERE leads.id = p_lead_id;

          RETURN QUERY
          SELECT
              res.id, res.lead_id, res.product_id, res.product_name, res.sku, 
              res.quantity, res.price, res.amount, res.created_at, res.updated_at, 
              res.warehouse_id, res.warehouse_location_id,
              res.is_recurring, res.billing_cycle, res.contract_duration,
              res.contract_start_date, res.contract_end_date
          FROM public.fn_get_lead_products(p_lead_id) res WHERE res.id = v_id;
      END;
      $$;


ALTER FUNCTION public.fn_add_lead_product(p_lead_id integer, p_product_id integer, p_quantity integer, p_price numeric, p_warehouse_id integer, p_warehouse_location_id integer, p_is_recurring boolean, p_billing_cycle character varying, p_contract_duration integer, p_contract_start_date date, p_contract_end_date date) OWNER TO crm_saas_app;

--
-- TOC entry 401 (class 1259 OID 99318)
-- Name: quote_items; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.quote_items (
    id integer NOT NULL,
    sku character varying(255) DEFAULT NULL::character varying,
    name character varying(255) DEFAULT NULL::character varying,
    quantity integer DEFAULT 0,
    price numeric(12,4) DEFAULT 0.0000 NOT NULL,
    coupon_code character varying(255) DEFAULT NULL::character varying,
    discount_percent numeric(12,4) DEFAULT 0.0000,
    discount_amount numeric(12,4) DEFAULT 0.0000,
    tax_percent numeric(12,4) DEFAULT 0.0000,
    tax_amount numeric(12,4) DEFAULT 0.0000,
    total numeric(12,4) DEFAULT 0.0000 NOT NULL,
    product_id integer NOT NULL,
    quote_id integer NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.quote_items FORCE ROW LEVEL SECURITY;


ALTER TABLE public.quote_items OWNER TO crm_saas_app;

--
-- TOC entry 587 (class 1255 OID 99339)
-- Name: fn_add_quote_item(integer, integer, character varying, character varying, integer, numeric, numeric, numeric); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_add_quote_item(p_quote_id integer, p_product_id integer, p_sku character varying DEFAULT NULL::character varying, p_name character varying DEFAULT NULL::character varying, p_quantity integer DEFAULT 1, p_price numeric DEFAULT 0, p_discount_percent numeric DEFAULT 0, p_tax_percent numeric DEFAULT 0) RETURNS SETOF public.quote_items
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_disc_amount numeric := 0;
    v_tax_amount  numeric := 0;
    v_subtotal    numeric := 0;
    v_total       numeric := 0;
    v_item_id     integer;
BEGIN
    v_subtotal := COALESCE(p_quantity, 1) * COALESCE(p_price, 0);
    v_disc_amount := v_subtotal * (COALESCE(p_discount_percent, 0) / 100.0);
    v_tax_amount  := (v_subtotal - v_disc_amount) * (COALESCE(p_tax_percent, 0) / 100.0);
    v_total       := (v_subtotal - v_disc_amount) + v_tax_amount;

    INSERT INTO quote_items (
        quote_id, product_id, sku, name, quantity, price, discount_percent, discount_amount, tax_percent, tax_amount, total, created_at, updated_at
    ) VALUES (
        p_quote_id, p_product_id, p_sku, p_name, COALESCE(p_quantity, 1), COALESCE(p_price, 0),
        COALESCE(p_discount_percent, 0), v_disc_amount, COALESCE(p_tax_percent, 0), v_tax_amount, v_total, NOW(), NOW()
    )
    RETURNING quote_items.id INTO v_item_id;

    RETURN QUERY SELECT * FROM quote_items WHERE quote_items.id = v_item_id;
END;
$$;


ALTER FUNCTION public.fn_add_quote_item(p_quote_id integer, p_product_id integer, p_sku character varying, p_name character varying, p_quantity integer, p_price numeric, p_discount_percent numeric, p_tax_percent numeric) OWNER TO crm_saas_app;

--
-- TOC entry 730 (class 1255 OID 99340)
-- Name: fn_clear_all_notifications(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_clear_all_notifications(p_user_id integer DEFAULT NULL::integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_count INTEGER;
BEGIN
    WITH deleted AS (
        DELETE FROM notifications
        WHERE (p_user_id IS NULL OR user_id IS NULL OR user_id = p_user_id)
        RETURNING id
    )
    SELECT COUNT(*)::INTEGER INTO v_count FROM deleted;
    RETURN COALESCE(v_count, 0);
END;
$$;


ALTER FUNCTION public.fn_clear_all_notifications(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 576 (class 1255 OID 99341)
-- Name: fn_clear_lead_products(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_clear_lead_products(p_lead_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          DELETE FROM public.lead_products WHERE lead_id = p_lead_id;
          UPDATE public.leads SET lead_value = 0 WHERE id = p_lead_id;
          RETURN TRUE;
      END;
      $$;


ALTER FUNCTION public.fn_clear_lead_products(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 624 (class 1255 OID 99342)
-- Name: fn_create_activity(character varying, character varying, text, timestamp without time zone, timestamp without time zone, boolean, integer, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_activity(p_title character varying, p_type character varying, p_comment text DEFAULT NULL::text, p_schedule_from timestamp without time zone DEFAULT NULL::timestamp without time zone, p_schedule_to timestamp without time zone DEFAULT NULL::timestamp without time zone, p_is_done boolean DEFAULT false, p_user_id integer DEFAULT NULL::integer, p_location character varying DEFAULT NULL::character varying, p_lead_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer) RETURNS TABLE(id integer, title character varying, type character varying, comment text, schedule_from timestamp without time zone, schedule_to timestamp without time zone, is_done boolean, location character varying, user_id integer, user_name character varying, lead_id integer, person_id integer, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id integer;
BEGIN
    INSERT INTO activities (
        title, type, comment, schedule_from, schedule_to,
        is_done, user_id, location, created_at, updated_at
    ) VALUES (
        p_title, p_type, p_comment, p_schedule_from, p_schedule_to,
        COALESCE(p_is_done, false), p_user_id, p_location, NOW(), NOW()
    )
    RETURNING activities.id INTO v_id;

    IF p_lead_id IS NOT NULL AND p_lead_id > 0 THEN
        INSERT INTO lead_activities (activity_id, lead_id) VALUES (v_id, p_lead_id) ON CONFLICT DO NOTHING;
    END IF;

    IF p_person_id IS NOT NULL AND p_person_id > 0 THEN
        INSERT INTO person_activities (activity_id, person_id) VALUES (v_id, p_person_id) ON CONFLICT DO NOTHING;
    END IF;

    RETURN QUERY SELECT * FROM public.fn_get_activity_by_id(v_id);
END;
$$;


ALTER FUNCTION public.fn_create_activity(p_title character varying, p_type character varying, p_comment text, p_schedule_from timestamp without time zone, p_schedule_to timestamp without time zone, p_is_done boolean, p_user_id integer, p_location character varying, p_lead_id integer, p_person_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 402 (class 1259 OID 99343)
-- Name: leads; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.leads (
    id integer NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    lead_value numeric(12,4) DEFAULT NULL::numeric,
    status boolean,
    lost_reason text,
    closed_at timestamp with time zone,
    user_id integer,
    person_id integer,
    lead_source_id integer,
    lead_type_id integer,
    lead_pipeline_id integer,
    lead_pipeline_stage_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    expected_close_date date,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    organization_id integer,
    is_stock_deducted boolean DEFAULT false,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.leads FORCE ROW LEVEL SECURITY;


ALTER TABLE public.leads OWNER TO crm_saas_app;

--
-- TOC entry 596 (class 1255 OID 99354)
-- Name: fn_create_lead(character varying, text, numeric, integer, integer, integer, integer, integer, date, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_lead(p_title character varying, p_description text DEFAULT NULL::text, p_lead_value numeric DEFAULT NULL::numeric, p_user_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer, p_lead_source_id integer DEFAULT NULL::integer, p_lead_type_id integer DEFAULT NULL::integer, p_lead_pipeline_id integer DEFAULT NULL::integer, p_expected_close_date date DEFAULT NULL::date, p_organization_id integer DEFAULT NULL::integer) RETURNS SETOF public.leads
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    DECLARE
        v_id integer;
        v_pipeline_id integer;
        v_stage_id integer;
    BEGIN
        IF p_lead_pipeline_id IS NOT NULL AND p_lead_pipeline_id > 0 THEN
            v_pipeline_id := p_lead_pipeline_id;
        ELSE
            SELECT id INTO v_pipeline_id FROM lead_pipelines WHERE is_default = true LIMIT 1;
            IF v_pipeline_id IS NULL THEN
                SELECT id INTO v_pipeline_id FROM lead_pipelines ORDER BY id ASC LIMIT 1;
            END IF;
        END IF;

        SELECT id INTO v_stage_id 
        FROM lead_pipeline_stages 
        WHERE lead_pipeline_id = v_pipeline_id 
        ORDER BY sort_order ASC, id ASC 
        LIMIT 1;

        IF v_stage_id IS NULL THEN
            SELECT id INTO v_stage_id FROM lead_pipeline_stages ORDER BY sort_order ASC, id ASC LIMIT 1;
        END IF;

        INSERT INTO leads (
            title, description, lead_value,
            user_id, person_id, lead_source_id, lead_type_id,
            lead_pipeline_id, lead_pipeline_stage_id, expected_close_date, organization_id,
            status, created_at, updated_at
        ) VALUES (
            p_title, p_description, p_lead_value,
            p_user_id, p_person_id, p_lead_source_id, p_lead_type_id,
            v_pipeline_id, v_stage_id, p_expected_close_date, p_organization_id,
            true, NOW(), NOW()
        )
        RETURNING id INTO v_id;

        RETURN QUERY SELECT * FROM leads WHERE id = v_id;
    END;
$$;


ALTER FUNCTION public.fn_create_lead(p_title character varying, p_description text, p_lead_value numeric, p_user_id integer, p_person_id integer, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_expected_close_date date, p_organization_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 721 (class 1255 OID 99355)
-- Name: fn_create_notification(integer, character varying, text, character varying, integer, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_notification(p_user_id integer, p_title character varying, p_message text, p_module character varying, p_entity_id integer, p_action_type character varying, p_created_by integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
    v_result JSONB;
BEGIN
    INSERT INTO notifications (
        user_id,
        title,
        message,
        module,
        entity_id,
        action_type,
        is_read,
        created_by,
        created_at,
        updated_at
    ) VALUES (
        p_user_id,
        p_title,
        p_message,
        p_module,
        p_entity_id,
        COALESCE(p_action_type, 'created'),
        false,
        p_created_by,
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP
    )
    RETURNING id INTO v_id;

    SELECT jsonb_build_object(
        'id', n.id,
        'user_id', n.user_id,
        'title', n.title,
        'message', n.message,
        'module', n.module,
        'entity_id', n.entity_id,
        'action_type', n.action_type,
        'is_read', n.is_read,
        'created_by', n.created_by,
        'created_at', n.created_at
    ) INTO v_result
    FROM notifications n
    WHERE n.id = v_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_create_notification(p_user_id integer, p_title character varying, p_message text, p_module character varying, p_entity_id integer, p_action_type character varying, p_created_by integer) OWNER TO crm_saas_app;

--
-- TOC entry 403 (class 1259 OID 99356)
-- Name: products; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.products (
    id integer NOT NULL,
    sku character varying(255) NOT NULL,
    name character varying(255) DEFAULT NULL::character varying,
    description character varying(255) DEFAULT NULL::character varying,
    quantity integer DEFAULT 0 NOT NULL,
    price numeric(12,4) DEFAULT NULL::numeric,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    type character varying(50) DEFAULT 'Product'::character varying,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.products FORCE ROW LEVEL SECURITY;


ALTER TABLE public.products OWNER TO crm_saas_app;

--
-- TOC entry 715 (class 1255 OID 99371)
-- Name: fn_create_product(character varying, character varying, text, integer, numeric, character varying, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_product(p_sku character varying, p_name character varying DEFAULT NULL::character varying, p_description text DEFAULT NULL::text, p_quantity integer DEFAULT 0, p_price numeric DEFAULT NULL::numeric, p_type character varying DEFAULT 'Product'::character varying, p_custom_attributes jsonb DEFAULT '{}'::jsonb) RETURNS SETOF public.products
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id integer;
      BEGIN
          INSERT INTO products (sku, name, description, quantity, price, type, custom_attributes, created_at, updated_at)
          VALUES (p_sku, p_name, p_description, COALESCE(p_quantity, 0), p_price, COALESCE(p_type, 'Product'), COALESCE(p_custom_attributes, '{}'::jsonb), NOW(), NOW())
          RETURNING id INTO v_id;

          RETURN QUERY SELECT * FROM products WHERE id = v_id;
      END;
      $$;


ALTER FUNCTION public.fn_create_product(p_sku character varying, p_name character varying, p_description text, p_quantity integer, p_price numeric, p_type character varying, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 823 (class 1255 OID 99372)
-- Name: fn_create_quote(character varying, text, integer, integer, numeric, numeric, numeric, numeric, numeric, numeric, timestamp without time zone); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_quote(p_subject character varying, p_description text DEFAULT NULL::text, p_person_id integer DEFAULT NULL::integer, p_user_id integer DEFAULT NULL::integer, p_discount_percent numeric DEFAULT 0, p_discount_amount numeric DEFAULT 0, p_tax_amount numeric DEFAULT 0, p_adjustment_amount numeric DEFAULT 0, p_sub_total numeric DEFAULT 0, p_grand_total numeric DEFAULT 0, p_expired_at timestamp without time zone DEFAULT NULL::timestamp without time zone) RETURNS TABLE(id integer, subject character varying, description text, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp without time zone, person_id integer, user_id integer, person_name character varying, user_name character varying, lead_id integer, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_id integer;
BEGIN
    INSERT INTO quotes (
        subject, description, person_id, user_id, discount_percent, discount_amount,
        tax_amount, adjustment_amount, sub_total, grand_total, expired_at, created_at, updated_at
    ) VALUES (
        p_subject, p_description, p_person_id, p_user_id, COALESCE(p_discount_percent, 0), COALESCE(p_discount_amount, 0),
        COALESCE(p_tax_amount, 0), COALESCE(p_adjustment_amount, 0), COALESCE(p_sub_total, 0), COALESCE(p_grand_total, 0),
        p_expired_at, NOW(), NOW()
    )
    RETURNING quotes.id INTO v_id;

    RETURN QUERY
    SELECT * FROM public.fn_get_quote_by_id(v_id);
END;
$$;


ALTER FUNCTION public.fn_create_quote(p_subject character varying, p_description text, p_person_id integer, p_user_id integer, p_discount_percent numeric, p_discount_amount numeric, p_tax_amount numeric, p_adjustment_amount numeric, p_sub_total numeric, p_grand_total numeric, p_expired_at timestamp without time zone) OWNER TO crm_saas_app;

--
-- TOC entry 795 (class 1255 OID 99373)
-- Name: fn_create_quote(character varying, text, integer, integer, numeric, numeric, numeric, numeric, numeric, numeric, timestamp with time zone, integer, jsonb, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_create_quote(p_subject character varying, p_description text DEFAULT NULL::text, p_person_id integer DEFAULT NULL::integer, p_user_id integer DEFAULT NULL::integer, p_discount_percent numeric DEFAULT 0, p_discount_amount numeric DEFAULT 0, p_tax_amount numeric DEFAULT 0, p_adjustment_amount numeric DEFAULT 0, p_sub_total numeric DEFAULT 0, p_grand_total numeric DEFAULT 0, p_expired_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_lead_id integer DEFAULT NULL::integer, p_billing_address jsonb DEFAULT '{}'::jsonb, p_shipping_address jsonb DEFAULT '{}'::jsonb, p_custom_attributes jsonb DEFAULT '{}'::jsonb) RETURNS TABLE(id integer, subject character varying, description text, billing_address jsonb, shipping_address jsonb, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp with time zone, person_id integer, user_id integer, lead_id integer, custom_attributes jsonb, person_name character varying, user_name character varying, created_at timestamp with time zone, updated_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_id integer;
      BEGIN
          INSERT INTO quotes (
              subject, description, person_id, user_id, lead_id,
              billing_address, shipping_address, custom_attributes,
              discount_percent, discount_amount, tax_amount, adjustment_amount,
              sub_total, grand_total, expired_at, created_at, updated_at
          ) VALUES (
              p_subject, p_description, p_person_id, p_user_id, p_lead_id,
              COALESCE(p_billing_address, '{}'::jsonb), COALESCE(p_shipping_address, '{}'::jsonb), COALESCE(p_custom_attributes, '{}'::jsonb),
              COALESCE(p_discount_percent, 0), COALESCE(p_discount_amount, 0),
              COALESCE(p_tax_amount, 0), COALESCE(p_adjustment_amount, 0),
              COALESCE(p_sub_total, 0), COALESCE(p_grand_total, 0),
              p_expired_at, NOW(), NOW()
          )
          RETURNING quotes.id INTO v_id;

          IF p_lead_id IS NOT NULL THEN
              INSERT INTO lead_quotes (quote_id, lead_id) VALUES (v_id, p_lead_id) ON CONFLICT DO NOTHING;
          END IF;

          RETURN QUERY SELECT * FROM public.fn_get_quote_by_id(v_id);
      END;
      $$;


ALTER FUNCTION public.fn_create_quote(p_subject character varying, p_description text, p_person_id integer, p_user_id integer, p_discount_percent numeric, p_discount_amount numeric, p_tax_amount numeric, p_adjustment_amount numeric, p_sub_total numeric, p_grand_total numeric, p_expired_at timestamp with time zone, p_lead_id integer, p_billing_address jsonb, p_shipping_address jsonb, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 584 (class 1255 OID 99374)
-- Name: fn_deduct_lead_stock(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_deduct_lead_stock(p_lead_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_already_deducted BOOLEAN := FALSE;
          v_lp RECORD;
          v_prod_name VARCHAR;
          v_remaining INT;
          v_loc_inv RECORD;
          v_w_inv RECORD;
          v_gen_inv RECORD;
          v_current_stock INT;
          v_deduct_amount INT;
          v_act_id INT;
      BEGIN
          SELECT COALESCE(is_stock_deducted, FALSE) INTO v_already_deducted
          FROM leads WHERE id = p_lead_id;

          IF v_already_deducted THEN
              RETURN FALSE;
          END IF;

          FOR v_lp IN 
              SELECT product_id, COALESCE(quantity, 1) AS quantity, warehouse_id, warehouse_location_id 
              FROM lead_products 
              WHERE lead_id = p_lead_id
          LOOP
              IF v_lp.product_id IS NOT NULL AND v_lp.quantity > 0 THEN
                  SELECT name INTO v_prod_name FROM products WHERE id = v_lp.product_id;
                  v_prod_name := COALESCE(v_prod_name, 'Product #' || v_lp.product_id);
                  v_remaining := v_lp.quantity;

                  -- 1. Deduct specifically from targeted warehouse_location_id if assigned
                  IF v_lp.warehouse_location_id IS NOT NULL THEN
                      SELECT pi.id, pi.in_stock, w.name as warehouse_name, wl.name as location_name 
                      INTO v_loc_inv
                      FROM product_inventories pi
                      LEFT JOIN warehouses w ON w.id = pi.warehouse_id
                      LEFT JOIN warehouse_locations wl ON wl.id = pi.warehouse_location_id
                      WHERE pi.product_id = v_lp.product_id AND pi.warehouse_location_id = v_lp.warehouse_location_id AND COALESCE(pi.in_stock, 0) > 0 
                      LIMIT 1;

                      IF FOUND THEN
                          v_current_stock := COALESCE(v_loc_inv.in_stock, 0);
                          v_deduct_amount := LEAST(v_current_stock, v_remaining);
                          v_remaining := v_remaining - v_deduct_amount;

                          UPDATE product_inventories 
                          SET in_stock = v_current_stock - v_deduct_amount, updated_at = NOW() 
                          WHERE id = v_loc_inv.id;

                          INSERT INTO public.activities (title, type, comment, is_done, created_at, updated_at)
                          VALUES ('Inventory Stock Deducted', 'Deducted ' || v_deduct_amount || ' unit(s) of "' || v_prod_name || '" from Warehouse "' || COALESCE(v_loc_inv.warehouse_name, 'Main') || '" (Location: "' || COALESCE(v_loc_inv.location_name, 'Assigned Location') || '") for Lead #' || p_lead_id || '.', TRUE, NOW(), NOW())
                          RETURNING id INTO v_act_id;

                          IF v_act_id IS NOT NULL THEN
                              INSERT INTO public.lead_activities (lead_id, activity_id) VALUES (p_lead_id, v_act_id) ON CONFLICT DO NOTHING;
                          END IF;
                      END IF;
                  ELSIF v_lp.warehouse_id IS NOT NULL THEN
                      FOR v_w_inv IN
                          SELECT pi.id, pi.in_stock, w.name as warehouse_name, wl.name as location_name 
                          FROM product_inventories pi
                          LEFT JOIN warehouses w ON w.id = pi.warehouse_id
                          LEFT JOIN warehouse_locations wl ON wl.id = pi.warehouse_location_id
                          WHERE pi.product_id = v_lp.product_id AND pi.warehouse_id = v_lp.warehouse_id AND COALESCE(pi.in_stock, 0) > 0 
                          ORDER BY pi.in_stock DESC
                      LOOP
                          IF v_remaining <= 0 THEN EXIT; END IF;
                          v_current_stock := COALESCE(v_w_inv.in_stock, 0);
                          v_deduct_amount := LEAST(v_current_stock, v_remaining);
                          v_remaining := v_remaining - v_deduct_amount;

                          UPDATE product_inventories 
                          SET in_stock = v_current_stock - v_deduct_amount, updated_at = NOW() 
                          WHERE id = v_w_inv.id;

                          INSERT INTO public.activities (title, type, comment, is_done, created_at, updated_at)
                          VALUES ('Inventory Stock Deducted', 'Deducted ' || v_deduct_amount || ' unit(s) of "' || v_prod_name || '" from Warehouse "' || COALESCE(v_w_inv.warehouse_name, 'Main') || '" (Location: "' || COALESCE(v_w_inv.location_name, 'General') || '") for Lead #' || p_lead_id || '.', TRUE, NOW(), NOW())
                          RETURNING id INTO v_act_id;

                          IF v_act_id IS NOT NULL THEN
                              INSERT INTO public.lead_activities (lead_id, activity_id) VALUES (p_lead_id, v_act_id) ON CONFLICT DO NOTHING;
                          END IF;
                      END LOOP;
                  END IF;

                  -- Fallback: Deduct remaining quantity from any location with available stock
                  IF v_remaining > 0 THEN
                      FOR v_gen_inv IN
                          SELECT pi.id, pi.in_stock, w.name as warehouse_name, wl.name as location_name 
                          FROM product_inventories pi
                          LEFT JOIN warehouses w ON w.id = pi.warehouse_id
                          LEFT JOIN warehouse_locations wl ON wl.id = pi.warehouse_location_id
                          WHERE pi.product_id = v_lp.product_id AND COALESCE(pi.in_stock, 0) > 0 
                          ORDER BY pi.in_stock DESC
                      LOOP
                          IF v_remaining <= 0 THEN EXIT; END IF;
                          v_current_stock := COALESCE(v_gen_inv.in_stock, 0);
                          v_deduct_amount := LEAST(v_current_stock, v_remaining);
                          v_remaining := v_remaining - v_deduct_amount;

                          UPDATE product_inventories 
                          SET in_stock = v_current_stock - v_deduct_amount, updated_at = NOW() 
                          WHERE id = v_gen_inv.id;

                          INSERT INTO public.activities (title, type, comment, is_done, created_at, updated_at)
                          VALUES ('Inventory Stock Deducted', 'Deducted ' || v_deduct_amount || ' unit(s) of "' || v_prod_name || '" from Warehouse "' || COALESCE(v_gen_inv.warehouse_name, 'Main') || '" (Location: "' || COALESCE(v_gen_inv.location_name, 'General') || '") for Lead #' || p_lead_id || '.', TRUE, NOW(), NOW())
                          RETURNING id INTO v_act_id;

                          IF v_act_id IS NOT NULL THEN
                              INSERT INTO public.lead_activities (lead_id, activity_id) VALUES (p_lead_id, v_act_id) ON CONFLICT DO NOTHING;
                          END IF;
                      END LOOP;
                  END IF;

                  -- Update total product stock
                  UPDATE products 
                  SET quantity = GREATEST(0, COALESCE(quantity, 0) - v_lp.quantity), updated_at = NOW() 
                  WHERE id = v_lp.product_id;
              END IF;
          END LOOP;

          UPDATE leads SET is_stock_deducted = TRUE WHERE id = p_lead_id;
          RETURN TRUE;
      END;
      $$;


ALTER FUNCTION public.fn_deduct_lead_stock(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 737 (class 1255 OID 99375)
-- Name: fn_delete_activity(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_activity(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count integer;
BEGIN
    DELETE FROM activities WHERE id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_activity(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 594 (class 1255 OID 99376)
-- Name: fn_delete_email(integer, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_email(p_id integer, p_type text DEFAULT 'trash'::text) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      BEGIN
        IF p_type = 'trash' THEN
          UPDATE public.emails SET folders = '["trash"]'::jsonb, updated_at = CURRENT_TIMESTAMP WHERE id = p_id;
        ELSE
          DELETE FROM public.emails WHERE id = p_id;
        END IF;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_delete_email(p_id integer, p_type text) OWNER TO crm_saas_app;

--
-- TOC entry 844 (class 1255 OID 99377)
-- Name: fn_delete_lead(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_lead(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count integer;
BEGIN
    DELETE FROM leads WHERE id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_lead(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 706 (class 1255 OID 99378)
-- Name: fn_delete_lead_product(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_lead_product(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_lead_id integer;
    v_count   integer;
BEGIN
    SELECT lp.lead_id INTO v_lead_id FROM lead_products lp WHERE lp.id = p_id;
    DELETE FROM lead_products WHERE lead_products.id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;

    IF v_lead_id IS NOT NULL THEN
        UPDATE leads
        SET lead_value = (SELECT COALESCE(SUM(lp.amount), 0) FROM lead_products lp WHERE lp.lead_id = v_lead_id)
        WHERE leads.id = v_lead_id;
    END IF;

    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_lead_product(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 798 (class 1255 OID 99379)
-- Name: fn_delete_leads_bulk(integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_leads_bulk(p_ids integer[]) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_count integer;
      BEGIN
          IF p_ids IS NULL OR array_length(p_ids, 1) IS NULL THEN
              RETURN 0;
          END IF;
          DELETE FROM leads WHERE id = ANY(p_ids);
          GET DIAGNOSTICS v_count = ROW_COUNT;
          RETURN v_count;
      END;
      $$;


ALTER FUNCTION public.fn_delete_leads_bulk(p_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 833 (class 1255 OID 99380)
-- Name: fn_delete_notification(integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_notification(p_id integer, p_user_id integer DEFAULT NULL::integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
    DELETE FROM notifications
    WHERE id = p_id
      AND (p_user_id IS NULL OR user_id IS NULL OR user_id = p_user_id);
    RETURN TRUE;
END;
$$;


ALTER FUNCTION public.fn_delete_notification(p_id integer, p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 623 (class 1255 OID 99381)
-- Name: fn_delete_product(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_product(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count integer;
BEGIN
    DELETE FROM products WHERE id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_product(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 616 (class 1255 OID 99382)
-- Name: fn_delete_quote(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_quote(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count integer;
BEGIN
    DELETE FROM quotes WHERE id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_quote(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 593 (class 1255 OID 99383)
-- Name: fn_delete_quote_item(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_delete_quote_item(p_id integer) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_count integer;
BEGIN
    DELETE FROM quote_items WHERE id = p_id;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count > 0;
END;
$$;


ALTER FUNCTION public.fn_delete_quote_item(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 543 (class 1255 OID 99384)
-- Name: fn_find_entity_for_import(text, integer, text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_entity_for_import(p_entity_type text, p_id integer DEFAULT NULL::integer, p_identifier text DEFAULT NULL::text, p_alt_identifier text DEFAULT NULL::text) RETURNS TABLE(id integer, custom_attributes jsonb, emails jsonb, contact_numbers jsonb, address jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
        IF p_entity_type = 'leads' THEN
            IF p_id IS NOT NULL THEN
                RETURN QUERY SELECT l.id, l.custom_attributes, NULL::jsonb, NULL::jsonb, NULL::jsonb FROM public.leads l WHERE l.id = p_id LIMIT 1;
            ELSIF p_identifier IS NOT NULL AND TRIM(p_identifier) <> '' THEN
                RETURN QUERY SELECT l.id, l.custom_attributes, NULL::jsonb, NULL::jsonb, NULL::jsonb FROM public.leads l WHERE LOWER(TRIM(l.title)) = LOWER(TRIM(p_identifier)) LIMIT 1;
            END IF;
        ELSIF p_entity_type = 'persons' THEN
            IF p_id IS NOT NULL THEN
                RETURN QUERY SELECT p.id, p.custom_attributes, p.emails, p.contact_numbers, NULL::jsonb FROM public.persons p WHERE p.id = p_id LIMIT 1;
            ELSIF p_identifier IS NOT NULL AND TRIM(p_identifier) <> '' THEN
                RETURN QUERY SELECT p.id, p.custom_attributes, p.emails, p.contact_numbers, NULL::jsonb FROM public.persons p WHERE LOWER(TRIM(p.name)) = LOWER(TRIM(p_identifier)) LIMIT 1;
            END IF;
        ELSIF p_entity_type = 'organizations' THEN
            IF p_id IS NOT NULL THEN
                RETURN QUERY SELECT o.id, o.custom_attributes, NULL::jsonb, NULL::jsonb, o.address FROM public.organizations o WHERE o.id = p_id LIMIT 1;
            ELSIF p_identifier IS NOT NULL AND TRIM(p_identifier) <> '' THEN
                RETURN QUERY SELECT o.id, o.custom_attributes, NULL::jsonb, NULL::jsonb, o.address FROM public.organizations o WHERE LOWER(TRIM(o.name)) = LOWER(TRIM(p_identifier)) LIMIT 1;
            END IF;
        ELSIF p_entity_type = 'products' THEN
            IF p_id IS NOT NULL THEN
                RETURN QUERY SELECT pr.id, pr.custom_attributes, NULL::jsonb, NULL::jsonb, NULL::jsonb FROM public.products pr WHERE pr.id = p_id LIMIT 1;
            ELSIF p_identifier IS NOT NULL AND TRIM(p_identifier) <> '' THEN
                RETURN QUERY SELECT pr.id, pr.custom_attributes, NULL::jsonb, NULL::jsonb, NULL::jsonb FROM public.products pr 
                WHERE LOWER(TRIM(pr.sku)) = LOWER(TRIM(p_identifier)) 
                   OR (p_alt_identifier IS NOT NULL AND LOWER(TRIM(pr.name)) = LOWER(TRIM(p_alt_identifier))) 
                   OR LOWER(TRIM(pr.name)) = LOWER(TRIM(p_identifier))
                LIMIT 1;
            END IF;
        END IF;
    END;
    $$;


ALTER FUNCTION public.fn_find_entity_for_import(p_entity_type text, p_id integer, p_identifier text, p_alt_identifier text) OWNER TO crm_saas_app;

--
-- TOC entry 628 (class 1255 OID 99385)
-- Name: fn_find_lead_source_by_name(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_lead_source_by_name(p_name text) RETURNS TABLE(id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT s.id::integer
          FROM public.lead_sources s
          WHERE LOWER(TRIM(s.name)) = LOWER(TRIM(p_name)) OR s.name ILIKE '%' || TRIM(p_name) || '%'
          LIMIT 1;
      END;
      $$;


ALTER FUNCTION public.fn_find_lead_source_by_name(p_name text) OWNER TO crm_saas_app;

--
-- TOC entry 726 (class 1255 OID 99386)
-- Name: fn_find_lead_type_by_name(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_lead_type_by_name(p_name text) RETURNS TABLE(id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT t.id::integer
          FROM public.lead_types t
          WHERE LOWER(TRIM(t.name)) = LOWER(TRIM(p_name)) OR t.name ILIKE '%' || TRIM(p_name) || '%'
          LIMIT 1;
      END;
      $$;


ALTER FUNCTION public.fn_find_lead_type_by_name(p_name text) OWNER TO crm_saas_app;

--
-- TOC entry 702 (class 1255 OID 99387)
-- Name: fn_find_organization_by_name(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_organization_by_name(p_name text) RETURNS TABLE(id integer, name character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT o.id::integer, o.name::character varying
          FROM public.organizations o
          WHERE LOWER(TRIM(o.name)) = LOWER(TRIM(p_name))
          LIMIT 1;
      END;
      $$;


ALTER FUNCTION public.fn_find_organization_by_name(p_name text) OWNER TO crm_saas_app;

--
-- TOC entry 802 (class 1255 OID 99388)
-- Name: fn_find_person_by_contact(text, text, text, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_person_by_contact(p_email text DEFAULT NULL::text, p_phone text DEFAULT NULL::text, p_name text DEFAULT NULL::text, p_organization_id integer DEFAULT NULL::integer) RETURNS TABLE(id integer, name character varying, organization_id integer)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
        IF p_email IS NOT NULL AND TRIM(p_email) <> '' THEN
            RETURN QUERY
            SELECT p.id::integer, p.name::character varying, p.organization_id::integer
            FROM public.persons p
            WHERE p.emails::text ILIKE '%' || TRIM(p_email) || '%'
            LIMIT 1;
            IF FOUND THEN RETURN; END IF;
        END IF;

        IF p_phone IS NOT NULL AND TRIM(p_phone) <> '' THEN
            RETURN QUERY
            SELECT p.id::integer, p.name::character varying, p.organization_id::integer
            FROM public.persons p
            WHERE p.contact_numbers::text ILIKE '%' || TRIM(p_phone) || '%'
            LIMIT 1;
            IF FOUND THEN RETURN; END IF;
        END IF;

        IF p_organization_id IS NOT NULL AND p_name IS NOT NULL AND TRIM(p_name) <> '' THEN
            RETURN QUERY
            SELECT p.id::integer, p.name::character varying, p.organization_id::integer
            FROM public.persons p
            WHERE p.organization_id = p_organization_id AND LOWER(TRIM(p.name)) = LOWER(TRIM(p_name))
            LIMIT 1;
            IF FOUND THEN RETURN; END IF;
        END IF;

        IF p_name IS NOT NULL AND TRIM(p_name) <> '' THEN
            RETURN QUERY
            SELECT p.id::integer, p.name::character varying, p.organization_id::integer
            FROM public.persons p
            WHERE LOWER(TRIM(p.name)) = LOWER(TRIM(p_name))
            LIMIT 1;
            IF FOUND THEN RETURN; END IF;
        END IF;
    END;
    $$;


ALTER FUNCTION public.fn_find_person_by_contact(p_email text, p_phone text, p_name text, p_organization_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 743 (class 1255 OID 99389)
-- Name: fn_find_product_by_name_or_sku(text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_find_product_by_name_or_sku(p_name text, p_sku text) RETURNS TABLE(id integer, name character varying, price numeric)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT pr.id::integer, pr.name::character varying, pr.price::numeric
          FROM public.products pr
          WHERE (p_name IS NOT NULL AND LOWER(TRIM(pr.name)) = LOWER(TRIM(p_name)))
             OR (p_sku IS NOT NULL AND pr.sku IS NOT NULL AND LOWER(pr.sku) = LOWER(p_sku))
          LIMIT 1;
      END;
      $$;


ALTER FUNCTION public.fn_find_product_by_name_or_sku(p_name text, p_sku text) OWNER TO crm_saas_app;

--
-- TOC entry 768 (class 1255 OID 99390)
-- Name: fn_generate_activity_reminders(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_generate_activity_reminders(p_user_id integer DEFAULT NULL::integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_count INTEGER := 0;
    r RECORD;
    v_title TEXT;
    v_message TEXT;
    v_action_type TEXT;
BEGIN
    FOR r IN
        SELECT
            a.id,
            a.title,
            a.type,
            a.schedule_from,
            a.user_id,
            DATE(a.schedule_from) AS sched_date,
            TO_CHAR(a.schedule_from, 'HH12:MI AM') AS sched_time
        FROM activities a
        WHERE a.is_done = false
          AND a.schedule_from IS NOT NULL
          AND (p_user_id IS NULL OR a.user_id IS NULL OR a.user_id = p_user_id)
          AND DATE(a.schedule_from) <= (CURRENT_DATE + INTERVAL '2 days')
    LOOP
        -- Case 1: Scheduled Today
        IF r.sched_date = CURRENT_DATE THEN
            v_title := 'Today''s Activity: ' || COALESCE(r.title, INITCAP(r.type));
            v_message := 'You have a ' || LOWER(COALESCE(r.type, 'activity')) || ' scheduled for today at ' || COALESCE(r.sched_time, 'scheduled time');
            v_action_type := 'reminder_today';

            IF NOT EXISTS (
                SELECT 1 FROM notifications
                WHERE entity_id = r.id
                  AND module = 'activity'
                  AND DATE(created_at) = CURRENT_DATE
                  AND title = v_title
            ) THEN
                INSERT INTO notifications (title, message, action_type, module, entity_id, user_id, is_read, created_at, updated_at)
                VALUES (v_title, v_message, v_action_type, 'activity', r.id, r.user_id, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
                v_count := v_count + 1;
            END IF;

        -- Case 2: Scheduled Tomorrow (1 day ahead)
        ELSIF r.sched_date = (CURRENT_DATE + INTERVAL '1 day') THEN
            v_title := 'Reminder: ' || COALESCE(r.title, INITCAP(r.type)) || ' tomorrow';
            v_message := 'Upcoming ' || LOWER(COALESCE(r.type, 'activity')) || ' tomorrow at ' || COALESCE(r.sched_time, 'scheduled time');
            v_action_type := 'reminder_1day';

            IF NOT EXISTS (
                SELECT 1 FROM notifications
                WHERE entity_id = r.id
                  AND module = 'activity'
                  AND DATE(created_at) = CURRENT_DATE
                  AND title = v_title
            ) THEN
                INSERT INTO notifications (title, message, action_type, module, entity_id, user_id, is_read, created_at, updated_at)
                VALUES (v_title, v_message, v_action_type, 'activity', r.id, r.user_id, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
                v_count := v_count + 1;
            END IF;

        -- Case 3: Scheduled in 2 days
        ELSIF r.sched_date = (CURRENT_DATE + INTERVAL '2 days') THEN
            v_title := 'Upcoming in 2 days: ' || COALESCE(r.title, INITCAP(r.type));
            v_message := 'You have a ' || LOWER(COALESCE(r.type, 'activity')) || ' scheduled in 2 days (' || TO_CHAR(r.schedule_from, 'Mon DD, YYYY') || ')';
            v_action_type := 'reminder_2days';

            IF NOT EXISTS (
                SELECT 1 FROM notifications
                WHERE entity_id = r.id
                  AND module = 'activity'
                  AND DATE(created_at) = CURRENT_DATE
                  AND title = v_title
            ) THEN
                INSERT INTO notifications (title, message, action_type, module, entity_id, user_id, is_read, created_at, updated_at)
                VALUES (v_title, v_message, v_action_type, 'activity', r.id, r.user_id, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
                v_count := v_count + 1;
            END IF;

        -- Case 4: Overdue (past due, not done)
        ELSIF r.sched_date < CURRENT_DATE THEN
            v_title := 'Overdue Follow-up: ' || COALESCE(r.title, INITCAP(r.type));
            v_message := 'Pending ' || LOWER(COALESCE(r.type, 'follow-up')) || ' was scheduled for ' || TO_CHAR(r.schedule_from, 'Mon DD') || ' and is not completed yet.';
            v_action_type := 'overdue';

            IF NOT EXISTS (
                SELECT 1 FROM notifications
                WHERE entity_id = r.id
                  AND module = 'activity'
                  AND DATE(created_at) = CURRENT_DATE
                  AND title = v_title
            ) THEN
                INSERT INTO notifications (title, message, action_type, module, entity_id, user_id, is_read, created_at, updated_at)
                VALUES (v_title, v_message, v_action_type, 'activity', r.id, r.user_id, false, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP);
                v_count := v_count + 1;
            END IF;
        END IF;
    END LOOP;

    RETURN v_count;
END;
$$;


ALTER FUNCTION public.fn_generate_activity_reminders(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 791 (class 1255 OID 99391)
-- Name: fn_get_activity_by_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_activity_by_id(p_id integer) RETURNS TABLE(id integer, title character varying, type character varying, comment text, schedule_from timestamp without time zone, schedule_to timestamp without time zone, is_done boolean, location character varying, user_id integer, user_name character varying, lead_id integer, person_id integer, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        a.id::integer,
        a.title::character varying,
        a.type::character varying,
        a.comment::text,
        a.schedule_from::timestamp without time zone,
        a.schedule_to::timestamp without time zone,
        a.is_done::boolean,
        a.location::character varying,
        a.user_id::integer,
        u.name::character varying AS user_name,
        la.lead_id::integer,
        pa.person_id::integer,
        a.created_at::timestamp without time zone,
        a.updated_at::timestamp without time zone
    FROM activities a
    LEFT JOIN users u ON u.id = a.user_id
    LEFT JOIN LATERAL (SELECT lead_activities.lead_id FROM lead_activities WHERE lead_activities.activity_id = a.id LIMIT 1) la ON true
    LEFT JOIN LATERAL (SELECT person_activities.person_id FROM person_activities WHERE person_activities.activity_id = a.id LIMIT 1) pa ON true
    WHERE a.id = p_id;
END;
$$;


ALTER FUNCTION public.fn_get_activity_by_id(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 562 (class 1255 OID 99392)
-- Name: fn_get_activity_participant_emails(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_activity_participant_emails(p_activity_id integer) RETURNS TABLE(email text)
    LANGUAGE plpgsql
    AS $$
      BEGIN
          RETURN QUERY
          SELECT COALESCE(u.email, (
             CASE 
               WHEN jsonb_typeof(p.emails::jsonb) = 'array' THEN p.emails->0->>'value'
               ELSE p.emails::text 
             END
          ))::text as email
          FROM public.activity_participants ap
          LEFT JOIN public.users u ON u.id = ap.user_id
          LEFT JOIN public.persons p ON p.id = ap.person_id
          WHERE ap.activity_id = p_activity_id;
      END;
      $$;


ALTER FUNCTION public.fn_get_activity_participant_emails(p_activity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 841 (class 1255 OID 99393)
-- Name: fn_get_activity_participants_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_activity_participants_context(p_activity_id integer) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_names TEXT;
BEGIN
    SELECT string_agg(COALESCE(u.name, p.name, u.email), ', ') INTO v_names
    FROM activity_participants ap
    LEFT JOIN users u ON u.id = ap.user_id
    LEFT JOIN persons p ON p.id = ap.person_id
    WHERE ap.activity_id = p_activity_id;

    RETURN COALESCE(v_names, '');
END;
$$;


ALTER FUNCTION public.fn_get_activity_participants_context(p_activity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 582 (class 1255 OID 99394)
-- Name: fn_get_all_activities(character varying, integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_activities(p_search character varying DEFAULT NULL::character varying, p_page integer DEFAULT 1, p_limit integer DEFAULT 10, p_lead_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer) RETURNS TABLE(id integer, title character varying, type character varying, comment text, schedule_from timestamp without time zone, schedule_to timestamp without time zone, is_done boolean, location character varying, user_id integer, user_name character varying, lead_id integer, lead_title character varying, person_id integer, created_at timestamp without time zone, updated_at timestamp without time zone, total_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_page   integer := COALESCE(p_page, 1);
    v_limit  integer := COALESCE(p_limit, 10);
    v_offset integer;
BEGIN
    IF v_page < 1 THEN v_page := 1; END IF;
    IF v_limit < 1 THEN v_limit := 10; END IF;
    v_offset := (v_page - 1) * v_limit;

    RETURN QUERY
    SELECT
        a.id::integer,
        a.title::character varying,
        a.type::character varying,
        a.comment::text,
        a.schedule_from::timestamp without time zone,
        a.schedule_to::timestamp without time zone,
        a.is_done::boolean,
        a.location::character varying,
        a.user_id::integer,
        u.name::character varying AS user_name,
        la.lead_id::integer,
        l.title::character varying AS lead_title,
        pa.person_id::integer,
        a.created_at::timestamp without time zone,
        a.updated_at::timestamp without time zone,
        COUNT(*) OVER()::bigint AS total_count
    FROM activities a
    LEFT JOIN users u ON u.id = a.user_id
    LEFT JOIN LATERAL (SELECT lead_activities.lead_id FROM lead_activities WHERE lead_activities.activity_id = a.id LIMIT 1) la ON true
    LEFT JOIN leads l ON l.id = la.lead_id
    LEFT JOIN LATERAL (SELECT person_activities.person_id FROM person_activities WHERE person_activities.activity_id = a.id LIMIT 1) pa ON true
    WHERE
        (p_search IS NULL OR p_search = '' OR a.title ILIKE '%' || p_search || '%' OR a.type ILIKE '%' || p_search || '%')
        AND (p_lead_id IS NULL OR la.lead_id = p_lead_id)
        AND (p_person_id IS NULL OR pa.person_id = p_person_id)
    ORDER BY a.id DESC
    LIMIT v_limit
    OFFSET v_offset;
END;
$$;


ALTER FUNCTION public.fn_get_all_activities(p_search character varying, p_page integer, p_limit integer, p_lead_id integer, p_person_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 753 (class 1255 OID 99395)
-- Name: fn_get_all_leads(character varying, integer, integer, integer, numeric, integer, integer, integer, integer, date, date, integer, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_leads(p_search character varying DEFAULT ''::character varying, p_page integer DEFAULT 1, p_limit integer DEFAULT 10, p_id integer DEFAULT NULL::integer, p_lead_value numeric DEFAULT NULL::numeric, p_user_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer, p_lead_type_id integer DEFAULT NULL::integer, p_lead_source_id integer DEFAULT NULL::integer, p_expected_close_date date DEFAULT NULL::date, p_created_at date DEFAULT NULL::date, p_lead_pipeline_id integer DEFAULT NULL::integer, p_lead_pipeline_stage_id integer DEFAULT NULL::integer, p_tag character varying DEFAULT NULL::character varying) RETURNS TABLE(id integer, title character varying, description text, lead_value numeric, status boolean, lost_reason character varying, closed_at timestamp without time zone, user_id integer, person_id integer, lead_source_id integer, lead_type_id integer, lead_pipeline_id integer, lead_pipeline_stage_id integer, expected_close_date date, created_at timestamp without time zone, updated_at timestamp without time zone, person_name character varying, source_name character varying, stage_name character varying, pipeline_name character varying, type_name character varying, total_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_page   integer := COALESCE(p_page, 1);
          v_limit  integer := COALESCE(p_limit, 10);
          v_offset integer;
      BEGIN
          IF v_page < 1 THEN v_page := 1; END IF;
          IF v_limit < 1 THEN v_limit := 10; END IF;
          v_offset := (v_page - 1) * v_limit;

          RETURN QUERY
          SELECT
              l.id::integer,
              l.title::character varying,
              l.description::text,
              l.lead_value::numeric,
              l.status::boolean,
              l.lost_reason::character varying,
              l.closed_at::timestamp without time zone,
              l.user_id::integer,
              l.person_id::integer,
              l.lead_source_id::integer,
              l.lead_type_id::integer,
              l.lead_pipeline_id::integer,
              l.lead_pipeline_stage_id::integer,
              l.expected_close_date::date,
              l.created_at::timestamp without time zone,
              l.updated_at::timestamp without time zone,
              p.name::character varying                  AS person_name,
              ls.name::character varying                 AS source_name,
              lps.name::character varying                AS stage_name,
              lp.name::character varying                 AS pipeline_name,
              lt.name::character varying                 AS type_name,
              COUNT(*) OVER()::bigint                    AS total_count
          FROM leads l
          LEFT JOIN persons p                 ON p.id = l.person_id
          LEFT JOIN lead_sources ls           ON ls.id = l.lead_source_id
          LEFT JOIN lead_pipeline_stages lps  ON lps.id = l.lead_pipeline_stage_id
          LEFT JOIN lead_pipelines lp         ON lp.id = l.lead_pipeline_id
          LEFT JOIN lead_types lt             ON lt.id = l.lead_type_id
          WHERE
              (p_search IS NULL OR p_search = '' OR l.title ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%')
              AND (p_id IS NULL OR l.id = p_id)
              AND (p_lead_value IS NULL OR l.lead_value >= p_lead_value)
              AND (p_user_id IS NULL OR l.user_id = p_user_id)
              AND (p_person_id IS NULL OR l.person_id = p_person_id)
              AND (p_lead_type_id IS NULL OR l.lead_type_id = p_lead_type_id)
              AND (p_lead_source_id IS NULL OR l.lead_source_id = p_lead_source_id)
              AND (p_expected_close_date IS NULL OR l.expected_close_date = p_expected_close_date)
              AND (p_created_at IS NULL OR DATE(l.created_at) = p_created_at)
              AND (p_lead_pipeline_id IS NULL OR l.lead_pipeline_id = p_lead_pipeline_id)
              AND (p_lead_pipeline_stage_id IS NULL OR l.lead_pipeline_stage_id = p_lead_pipeline_stage_id)
              AND (p_tag IS NULL OR p_tag = '' OR (l.custom_attributes->'tags')::text ILIKE '%' || p_tag || '%')
          ORDER BY l.id DESC
          LIMIT v_limit
          OFFSET v_offset;
      END;
      $$;


ALTER FUNCTION public.fn_get_all_leads(p_search character varying, p_page integer, p_limit integer, p_id integer, p_lead_value numeric, p_user_id integer, p_person_id integer, p_lead_type_id integer, p_lead_source_id integer, p_expected_close_date date, p_created_at date, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_tag character varying) OWNER TO crm_saas_app;

--
-- TOC entry 789 (class 1255 OID 99396)
-- Name: fn_get_all_notifications(integer, boolean, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_notifications(p_user_id integer DEFAULT NULL::integer, p_is_read boolean DEFAULT NULL::boolean, p_module character varying DEFAULT NULL::character varying, p_page integer DEFAULT 1, p_limit integer DEFAULT 10) RETURNS TABLE(id integer, user_id integer, title character varying, message text, module character varying, entity_id integer, action_type character varying, is_read boolean, created_by integer, created_by_name character varying, created_at timestamp without time zone, total_count bigint)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_offset INTEGER;
BEGIN
    v_offset := (GREATEST(p_page, 1) - 1) * GREATEST(p_limit, 1);

    RETURN QUERY
    WITH filtered_notifications AS (
        SELECT 
            n.id,
            n.user_id,
            n.title,
            n.message,
            n.module,
            n.entity_id,
            n.action_type,
            n.is_read,
            n.created_by,
            COALESCE(u.name, 'System')::VARCHAR AS created_by_name,
            n.created_at
        FROM notifications n
        LEFT JOIN users u ON u.id = n.created_by
        WHERE (p_user_id IS NULL OR n.user_id IS NULL OR n.user_id = p_user_id)
          AND (p_is_read IS NULL OR n.is_read = p_is_read)
          AND (
            p_module IS NULL OR p_module = '' OR LOWER(p_module) = 'all'
            OR LOWER(n.module) = LOWER(p_module)
            OR (LOWER(p_module) IN ('leads', 'lead') AND LOWER(n.module) IN ('lead', 'leads'))
            OR (LOWER(p_module) IN ('quotes', 'quote') AND LOWER(n.module) IN ('quote', 'quotes'))
            OR (LOWER(p_module) IN ('activities', 'activity') AND LOWER(n.module) IN ('activity', 'activities'))
            OR (LOWER(p_module) IN ('mails', 'mail') AND LOWER(n.module) IN ('mail', 'mails'))
          )
    ),
    counted AS (
        SELECT COUNT(*)::BIGINT as total FROM filtered_notifications
    )
    SELECT 
        fn.id,
        fn.user_id,
        fn.title,
        fn.message,
        fn.module,
        fn.entity_id,
        fn.action_type,
        fn.is_read,
        fn.created_by,
        fn.created_by_name,
        fn.created_at,
        c.total
    FROM filtered_notifications fn
    CROSS JOIN counted c
    ORDER BY fn.created_at DESC
    LIMIT p_limit OFFSET v_offset;
END;
$$;


ALTER FUNCTION public.fn_get_all_notifications(p_user_id integer, p_is_read boolean, p_module character varying, p_page integer, p_limit integer) OWNER TO crm_saas_app;

--
-- TOC entry 568 (class 1255 OID 99397)
-- Name: fn_get_all_products(character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_products(p_search character varying DEFAULT ''::character varying, p_page integer DEFAULT 1, p_limit integer DEFAULT 10) RETURNS TABLE(id integer, sku character varying, name character varying, description text, quantity integer, price numeric, created_at timestamp with time zone, updated_at timestamp with time zone, total_count bigint, type character varying, custom_attributes jsonb)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_page   integer := COALESCE(p_page, 1);
          v_limit  integer := COALESCE(p_limit, 10);
          v_offset integer;
      BEGIN
          IF v_page < 1 THEN v_page := 1; END IF;
          IF v_limit < 1 THEN v_limit := 10; END IF;
          v_offset := (v_page - 1) * v_limit;

          RETURN QUERY
          SELECT
              p.id::integer,
              p.sku::character varying,
              p.name::character varying,
              p.description::text,
              p.quantity::integer,
              p.price::numeric,
              p.created_at,
              p.updated_at,
              COUNT(*) OVER()::bigint AS total_count,
              COALESCE(p.type, 'Product')::character varying AS type,
              COALESCE(p.custom_attributes, '{}'::jsonb) AS custom_attributes
          FROM products p
          WHERE
              (p_search IS NULL OR p_search = ''
               OR p.name ILIKE '%' || p_search || '%'
               OR p.sku  ILIKE '%' || p_search || '%')
          ORDER BY p.id DESC
          LIMIT v_limit
          OFFSET v_offset;
      END;
      $$;


ALTER FUNCTION public.fn_get_all_products(p_search character varying, p_page integer, p_limit integer) OWNER TO crm_saas_app;

--
-- TOC entry 608 (class 1255 OID 99398)
-- Name: fn_get_all_quotes(character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_quotes(p_search character varying DEFAULT ''::character varying, p_page integer DEFAULT 1, p_limit integer DEFAULT 10) RETURNS TABLE(id integer, subject character varying, description text, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp without time zone, person_id integer, user_id integer, person_name character varying, user_name character varying, created_at timestamp without time zone, updated_at timestamp without time zone, total_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_page   integer := COALESCE(p_page, 1);
    v_limit  integer := COALESCE(p_limit, 10);
    v_offset integer;
BEGIN
    IF v_page < 1 THEN v_page := 1; END IF;
    IF v_limit < 1 THEN v_limit := 10; END IF;
    v_offset := (v_page - 1) * v_limit;

    RETURN QUERY
    SELECT
        q.id::integer,
        q.subject::character varying,
        q.description::text,
        q.discount_percent::numeric,
        q.discount_amount::numeric,
        q.tax_amount::numeric,
        q.adjustment_amount::numeric,
        q.sub_total::numeric,
        q.grand_total::numeric,
        q.expired_at::timestamp without time zone,
        q.person_id::integer,
        q.user_id::integer,
        p.name::character varying AS person_name,
        u.name::character varying AS user_name,
        q.created_at::timestamp without time zone,
        q.updated_at::timestamp without time zone,
        COUNT(*) OVER()::bigint AS total_count
    FROM quotes q
    LEFT JOIN persons p ON p.id = q.person_id
    LEFT JOIN users u ON u.id = q.user_id
    WHERE
        (p_search IS NULL OR p_search = '' OR q.subject ILIKE '%' || p_search || '%')
    ORDER BY q.id DESC
    LIMIT v_limit
    OFFSET v_offset;
END;
$$;


ALTER FUNCTION public.fn_get_all_quotes(p_search character varying, p_page integer, p_limit integer) OWNER TO crm_saas_app;

--
-- TOC entry 801 (class 1255 OID 99399)
-- Name: fn_get_all_quotes(text, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_all_quotes(p_search text DEFAULT NULL::text, p_page integer DEFAULT 1, p_limit integer DEFAULT 10, p_lead_id integer DEFAULT NULL::integer) RETURNS TABLE(id integer, subject character varying, description text, billing_address jsonb, shipping_address jsonb, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp with time zone, person_id integer, user_id integer, lead_id integer, custom_attributes jsonb, person_name character varying, user_name character varying, created_at timestamp with time zone, updated_at timestamp with time zone, total_count bigint)
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_page   integer := COALESCE(p_page, 1);
          v_limit  integer := COALESCE(p_limit, 10);
          v_offset integer;
      BEGIN
          IF v_page < 1 THEN v_page := 1; END IF;
          IF v_limit < 1 THEN v_limit := 10; END IF;
          v_offset := (v_page - 1) * v_limit;

          RETURN QUERY
          SELECT
              q.id::integer,
              q.subject::character varying,
              q.description::text,
              COALESCE(q.billing_address, '{}'::jsonb) AS billing_address,
              COALESCE(q.shipping_address, '{}'::jsonb) AS shipping_address,
              q.discount_percent::numeric,
              q.discount_amount::numeric,
              q.tax_amount::numeric,
              q.adjustment_amount::numeric,
              q.sub_total::numeric,
              q.grand_total::numeric,
              q.expired_at::timestamp with time zone,
              q.person_id::integer,
              q.user_id::integer,
              q.lead_id::integer,
              COALESCE(q.custom_attributes, '{}'::jsonb) AS custom_attributes,
              p.name::character varying AS person_name,
              u.name::character varying AS user_name,
              q.created_at::timestamp with time zone,
              q.updated_at::timestamp with time zone,
              COUNT(*) OVER()::bigint AS total_count
          FROM quotes q
          LEFT JOIN persons p ON p.id = q.person_id
          LEFT JOIN users u ON u.id = q.user_id
          WHERE (p_lead_id IS NULL OR q.lead_id = p_lead_id OR q.id IN (SELECT lq.quote_id FROM lead_quotes lq WHERE lq.lead_id = p_lead_id))
            AND (p_search IS NULL OR p_search = '' OR q.subject ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%')
          ORDER BY q.id DESC
          LIMIT v_limit
          OFFSET v_offset;
      END;
      $$;


ALTER FUNCTION public.fn_get_all_quotes(p_search text, p_page integer, p_limit integer, p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 635 (class 1255 OID 99400)
-- Name: fn_get_campaign_recipients(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_campaign_recipients(p_target text) RETURNS TABLE(email text)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        IF LOWER(p_target) = 'leads' THEN
          RETURN QUERY
          SELECT DISTINCT
            COALESCE(
              CASE 
                WHEN jsonb_typeof(p.emails::jsonb) = 'array' THEN p.emails->0->>'value' 
                ELSE p.emails::text 
              END,
              NULL
            )::text as email
          FROM public.leads l
          JOIN public.persons p ON p.id = l.person_id
          WHERE p.emails IS NOT NULL;
        ELSE
          RETURN QUERY
          SELECT DISTINCT
            (CASE 
              WHEN jsonb_typeof(emails::jsonb) = 'array' THEN emails->0->>'value' 
              ELSE emails::text 
            END)::text as email
          FROM public.persons
          WHERE emails IS NOT NULL;
        END IF;
      END;
      $$;


ALTER FUNCTION public.fn_get_campaign_recipients(p_target text) OWNER TO crm_saas_app;

--
-- TOC entry 610 (class 1255 OID 99401)
-- Name: fn_get_core_config(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_core_config() RETURNS TABLE(id integer, code character varying, value text, channel character varying, locale character varying, created_at timestamp with time zone, updated_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.id::integer,
        c.code::character varying,
        c.value::text,
        c.channel::character varying,
        c.locale::character varying,
        c.created_at,
        c.updated_at
    FROM core_config c
    ORDER BY c.code ASC;
END;
$$;


ALTER FUNCTION public.fn_get_core_config() OWNER TO crm_saas_app;

--
-- TOC entry 653 (class 1255 OID 99402)
-- Name: fn_get_dashboard_counts(timestamp without time zone, timestamp without time zone); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_dashboard_counts(p_start_date timestamp without time zone, p_end_date timestamp without time zone) RETURNS TABLE(quotes_count bigint, persons_count bigint, organizations_count bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
      SELECT 
        (SELECT COUNT(*) FROM public.quotes WHERE created_at >= p_start_date AND created_at <= p_end_date) as quotes_count,
        (SELECT COUNT(*) FROM public.persons WHERE created_at >= p_start_date AND created_at <= p_end_date) as persons_count,
        (SELECT COUNT(*) FROM public.organizations WHERE created_at >= p_start_date AND created_at <= p_end_date) as organizations_count;
    $$;


ALTER FUNCTION public.fn_get_dashboard_counts(p_start_date timestamp without time zone, p_end_date timestamp without time zone) OWNER TO crm_saas_app;

--
-- TOC entry 686 (class 1255 OID 99403)
-- Name: fn_get_dashboard_counts(timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_dashboard_counts(p_start_date timestamp with time zone, p_end_date timestamp with time zone) RETURNS TABLE(quotes_count bigint, persons_count bigint, organizations_count bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
      SELECT 
        (SELECT COUNT(*) FROM public.quotes WHERE created_at >= p_start_date AND created_at <= p_end_date) as quotes_count,
        (SELECT COUNT(*) FROM public.persons WHERE created_at >= p_start_date AND created_at <= p_end_date) as persons_count,
        (SELECT COUNT(*) FROM public.organizations WHERE created_at >= p_start_date AND created_at <= p_end_date) as organizations_count;
    $$;


ALTER FUNCTION public.fn_get_dashboard_counts(p_start_date timestamp with time zone, p_end_date timestamp with time zone) OWNER TO crm_saas_app;

--
-- TOC entry 744 (class 1255 OID 99404)
-- Name: fn_get_due_campaigns(date); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_due_campaigns(p_date date DEFAULT CURRENT_DATE) RETURNS TABLE(id integer)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT c.id
        FROM public.marketing_campaigns c
        LEFT JOIN public.marketing_events e ON c.marketing_event_id = e.id
        WHERE c.status = TRUE
          AND (e.date IS NULL OR e.date = p_date);
      END;
      $$;


ALTER FUNCTION public.fn_get_due_campaigns(p_date date) OWNER TO crm_saas_app;

--
-- TOC entry 634 (class 1255 OID 99405)
-- Name: fn_get_email_attachment_by_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_attachment_by_id(p_id integer) RETURNS TABLE(id integer, name character varying, path character varying, size character varying, content_type character varying, email_id integer, created_at timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
        SELECT id, name, path, size, content_type, email_id, created_at
        FROM public.email_attachments
        WHERE id = p_id
        LIMIT 1;
      $$;


ALTER FUNCTION public.fn_get_email_attachment_by_id(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 625 (class 1255 OID 99406)
-- Name: fn_get_email_attachments(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_attachments(p_email_id integer) RETURNS SETOF public.email_attachments
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT * FROM public.email_attachments WHERE email_id = p_email_id ORDER BY id ASC;
      END;
      $$;


ALTER FUNCTION public.fn_get_email_attachments(p_email_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 817 (class 1255 OID 99407)
-- Name: fn_get_email_by_message_id(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_by_message_id(p_message_id text) RETURNS TABLE(id integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
      SELECT id FROM public.emails WHERE message_id = p_message_id LIMIT 1;
    $$;


ALTER FUNCTION public.fn_get_email_by_message_id(p_message_id text) OWNER TO crm_saas_app;

--
-- TOC entry 731 (class 1255 OID 99408)
-- Name: fn_get_email_details(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_details(p_id integer) RETURNS TABLE(id integer, user_id integer, person_id integer, lead_id integer, parent_id integer, subject character varying, source character varying, user_type character varying, name character varying, reply text, is_read boolean, folders jsonb, from_email jsonb, sender jsonb, reply_to jsonb, cc jsonb, bcc jsonb, unique_id character varying, message_id character varying, reference_ids jsonb, created_at timestamp with time zone, updated_at timestamp with time zone, person_name character varying, person_emails jsonb, lead_title character varying, user_name character varying, user_email character varying)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT e.id, e.user_id, e.person_id, e.lead_id, e.parent_id,
               e.subject, e.source, e.user_type, e.name, e.reply,
               e.is_read, e.folders, e.from_email, e.sender, e.reply_to, e.cc, e.bcc,
               e.unique_id, e.message_id, e.reference_ids,
               e.created_at, e.updated_at,
               p.name::character varying AS person_name,
               p.emails::jsonb AS person_emails,
               l.title::character varying AS lead_title,
               u.name::character varying AS user_name,
               u.email::character varying AS user_email
        FROM public.emails e
        LEFT JOIN public.persons p ON p.id = e.person_id
        LEFT JOIN public.leads l ON l.id = e.lead_id
        LEFT JOIN public.users u ON u.id = e.user_id
        WHERE e.id = p_id;
      END;
      $$;


ALTER FUNCTION public.fn_get_email_details(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 840 (class 1255 OID 99409)
-- Name: fn_get_email_folder_counts(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_folder_counts() RETURNS TABLE(inbox_unread bigint, inbox_total bigint, important_total bigint, starred_total bigint, draft_total bigint, outbox_total bigint, sent_total bigint, spam_total bigint, trash_total bigint)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT 
          COUNT(*) FILTER (WHERE folders @> '["inbox"]'::jsonb AND is_read = FALSE AND parent_id IS NULL) AS inbox_unread,
          COUNT(*) FILTER (WHERE folders @> '["inbox"]'::jsonb AND parent_id IS NULL) AS inbox_total,
          COUNT(*) FILTER (WHERE folders @> '["important"]'::jsonb AND parent_id IS NULL) AS important_total,
          COUNT(*) FILTER (WHERE folders @> '["starred"]'::jsonb AND parent_id IS NULL) AS starred_total,
          COUNT(*) FILTER (WHERE folders @> '["draft"]'::jsonb) AS draft_total,
          COUNT(*) FILTER (WHERE folders @> '["outbox"]'::jsonb) AS outbox_total,
          COUNT(*) FILTER (WHERE folders @> '["sent"]'::jsonb) AS sent_total,
          COUNT(*) FILTER (WHERE folders @> '["spam"]'::jsonb AND parent_id IS NULL) AS spam_total,
          COUNT(*) FILTER (WHERE folders @> '["trash"]'::jsonb) AS trash_total
        FROM public.emails;
      END;
      $$;


ALTER FUNCTION public.fn_get_email_folder_counts() OWNER TO crm_saas_app;

--
-- TOC entry 636 (class 1255 OID 99410)
-- Name: fn_get_email_thread(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_email_thread(p_parent_id integer) RETURNS TABLE(id integer, user_id integer, person_id integer, lead_id integer, parent_id integer, subject character varying, source character varying, user_type character varying, name character varying, reply text, is_read boolean, folders jsonb, from_email jsonb, sender jsonb, reply_to jsonb, cc jsonb, bcc jsonb, unique_id character varying, message_id character varying, reference_ids jsonb, created_at timestamp with time zone, updated_at timestamp with time zone, person_name character varying, person_emails jsonb, lead_title character varying, user_name character varying, user_email character varying)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT e.id, e.user_id, e.person_id, e.lead_id, e.parent_id,
               e.subject, e.source, e.user_type, e.name, e.reply,
               e.is_read, e.folders, e.from_email, e.sender, e.reply_to, e.cc, e.bcc,
               e.unique_id, e.message_id, e.reference_ids,
               e.created_at, e.updated_at,
               p.name::character varying AS person_name,
               p.emails::jsonb AS person_emails,
               l.title::character varying AS lead_title,
               u.name::character varying AS user_name,
               u.email::character varying AS user_email
        FROM public.emails e
        LEFT JOIN public.persons p ON p.id = e.person_id
        LEFT JOIN public.leads l ON l.id = e.lead_id
        LEFT JOIN public.users u ON u.id = e.user_id
        WHERE e.parent_id = p_parent_id
        ORDER BY e.created_at ASC;
      END;
      $$;


ALTER FUNCTION public.fn_get_email_thread(p_parent_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 689 (class 1255 OID 99411)
-- Name: fn_get_emails(character varying, text, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_emails(p_folder character varying DEFAULT 'inbox'::character varying, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 25, p_offset integer DEFAULT 0) RETURNS TABLE(id integer, subject character varying, source character varying, user_type character varying, name character varying, reply text, is_read boolean, folders jsonb, from_email jsonb, sender jsonb, reply_to jsonb, cc jsonb, bcc jsonb, unique_id character varying, message_id character varying, person_id integer, person_name character varying, lead_id integer, lead_title character varying, parent_id integer, user_id integer, user_name character varying, attachments_count bigint, replies_count bigint, created_at timestamp with time zone, updated_at timestamp with time zone, total_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY
    WITH filtered AS (
        SELECT 
            e.id,
            e.subject,
            e.source,
            e.user_type,
            e.name,
            e.reply,
            e.is_read,
            e.folders,
            e.from_email,
            e.sender,
            e.reply_to,
            e.cc,
            e.bcc,
            e.unique_id,
            e.message_id,
            e.person_id,
            p.name AS person_name,
            e.lead_id,
            l.title AS lead_title,
            e.parent_id,
            e.user_id,
            u.name AS user_name,
            (SELECT COUNT(*) FROM public.email_attachments ea WHERE ea.email_id = e.id) AS attachments_count,
            (SELECT COUNT(*) FROM public.emails er WHERE er.parent_id = e.id) AS replies_count,
            e.created_at,
            e.updated_at
        FROM public.emails e
        LEFT JOIN public.persons p ON p.id = e.person_id
        LEFT JOIN public.leads l ON l.id = e.lead_id
        LEFT JOIN public.users u ON u.id = e.user_id
        WHERE 
            (e.parent_id IS NULL OR p_folder = 'trash')
            AND (p_folder IS NULL OR e.folders @> to_jsonb(ARRAY[p_folder]))
            AND (
                p_search IS NULL 
                OR p_search = ''
                OR e.subject ILIKE '%' || p_search || '%'
                OR e.name ILIKE '%' || p_search || '%'
                OR e.reply ILIKE '%' || p_search || '%'
                OR p.name ILIKE '%' || p_search || '%'
                OR l.title ILIKE '%' || p_search || '%'
            )
    ),
    counted AS (
        SELECT COUNT(*) AS total FROM filtered
    )
    SELECT 
        f.id,
        f.subject,
        f.source,
        f.user_type,
        f.name,
        f.reply,
        f.is_read,
        f.folders,
        f.from_email,
        f.sender,
        f.reply_to,
        f.cc,
        f.bcc,
        f.unique_id,
        f.message_id,
        f.person_id,
        f.person_name,
        f.lead_id,
        f.lead_title,
        f.parent_id,
        f.user_id,
        f.user_name,
        f.attachments_count,
        f.replies_count,
        f.created_at,
        f.updated_at,
        c.total AS total_count
    FROM filtered f
    CROSS JOIN counted c
    ORDER BY f.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;


ALTER FUNCTION public.fn_get_emails(p_folder character varying, p_search text, p_limit integer, p_offset integer) OWNER TO crm_saas_app;

--
-- TOC entry 592 (class 1255 OID 99412)
-- Name: fn_get_entity_for_workflow(text, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_entity_for_workflow(p_entity_type text, p_entity_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_type text := LOWER(p_entity_type);
          v_res jsonb;
      BEGIN
          IF v_type IN ('lead', 'leads') THEN
              SELECT to_jsonb(t) INTO v_res FROM (
                  SELECT l.*, p.name as person_name, p.emails as person_emails,
                         p.contact_numbers as person_contact_numbers,
                         o.name as organization_name,
                         u.name as user_name, u.email as user_email,
                         s.name as stage_name, src.name as source_name,
                         pipe.name as pipeline_name, lt.name as type_name
                  FROM leads l
                  LEFT JOIN persons p ON p.id = l.person_id
                  LEFT JOIN organizations o ON o.id = l.organization_id
                  LEFT JOIN users u ON u.id = l.user_id
                  LEFT JOIN lead_pipeline_stages s ON s.id = l.lead_pipeline_stage_id
                  LEFT JOIN lead_sources src ON src.id = l.lead_source_id
                  LEFT JOIN lead_pipelines pipe ON pipe.id = l.lead_pipeline_id
                  LEFT JOIN lead_types lt ON lt.id = l.lead_type_id
                  WHERE l.id = p_entity_id
              ) t;
          ELSIF v_type IN ('person', 'persons', 'contact', 'contacts') THEN
              SELECT to_jsonb(t) INTO v_res FROM (
                  SELECT p.*, o.name as organization_name,
                         u.name as user_name, u.email as user_email
                  FROM persons p
                  LEFT JOIN organizations o ON o.id = p.organization_id
                  LEFT JOIN users u ON u.id = p.user_id
                  WHERE p.id = p_entity_id
              ) t;
          ELSIF v_type IN ('organization', 'organizations') THEN
              SELECT to_jsonb(t) INTO v_res FROM (
                  SELECT o.*, u.name as user_name, u.email as user_email
                  FROM organizations o
                  LEFT JOIN users u ON u.id = o.user_id
                  WHERE o.id = p_entity_id
              ) t;
          ELSIF v_type IN ('quote', 'quotes') THEN
              SELECT to_jsonb(t) INTO v_res FROM (
                  SELECT q.*, p.name as person_name, p.emails as person_emails,
                         l.title as lead_title,
                         u.name as user_name, u.email as user_email
                  FROM quotes q
                  LEFT JOIN persons p ON p.id = q.person_id
                  LEFT JOIN leads l ON l.id = q.lead_id
                  LEFT JOIN users u ON u.id = q.user_id
                  WHERE q.id = p_entity_id
              ) t;
          ELSIF v_type IN ('activity', 'activities') THEN
              SELECT to_jsonb(t) INTO v_res FROM (
                  SELECT a.*, u.name as user_name, u.email as user_email,
                         la.lead_id, pa.person_id
                  FROM activities a
                  LEFT JOIN users u ON u.id = a.user_id
                  LEFT JOIN lead_activities la ON la.activity_id = a.id
                  LEFT JOIN person_activities pa ON pa.activity_id = a.id
                  WHERE a.id = p_entity_id
              ) t;
          END IF;

          RETURN COALESCE(v_res, '{}'::jsonb);
      END;
      $$;


ALTER FUNCTION public.fn_get_entity_for_workflow(p_entity_type text, p_entity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 786 (class 1255 OID 99413)
-- Name: fn_get_entity_for_workflow(character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_entity_for_workflow(p_entity_type character varying, p_entity_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_type VARCHAR := LOWER(p_entity_type);
    v_result JSONB;
BEGIN
    IF v_type = 'leads' OR v_type = 'lead' THEN
        SELECT jsonb_build_object(
            'id', l.id,
            'title', l.title,
            'description', l.description,
            'lead_value', l.lead_value,
            'status', l.status,
            'user_id', l.user_id,
            'person_id', l.person_id,
            'organization_id', l.organization_id,
            'lead_pipeline_id', l.lead_pipeline_id,
            'lead_pipeline_stage_id', l.lead_pipeline_stage_id,
            'lead_source_id', l.lead_source_id,
            'lead_type_id', l.lead_type_id,
            'created_at', l.created_at,
            'updated_at', l.updated_at,
            'person_name', p.name,
            'person_emails', p.emails,
            'person_contact_numbers', p.contact_numbers,
            'organization_name', o.name,
            'user_name', u.name,
            'user_email', u.email,
            'stage_name', s.name,
            'source_name', src.name,
            'pipeline_name', pipe.name,
            'type_name', lt.name
        ) INTO v_result
        FROM leads l
        LEFT JOIN persons p ON p.id = l.person_id
        LEFT JOIN organizations o ON o.id = l.organization_id
        LEFT JOIN users u ON u.id = l.user_id
        LEFT JOIN lead_pipeline_stages s ON s.id = l.lead_pipeline_stage_id
        LEFT JOIN lead_sources src ON src.id = l.lead_source_id
        LEFT JOIN lead_pipelines pipe ON pipe.id = l.lead_pipeline_id
        LEFT JOIN lead_types lt ON lt.id = l.lead_type_id
        WHERE l.id = p_entity_id;

    ELSIF v_type = 'persons' OR v_type = 'person' OR v_type = 'contacts' OR v_type = 'contact' THEN
        SELECT jsonb_build_object(
            'id', p.id,
            'name', p.name,
            'emails', p.emails,
            'contact_numbers', p.contact_numbers,
            'job_title', p.job_title,
            'organization_id', p.organization_id,
            'user_id', p.user_id,
            'created_at', p.created_at,
            'updated_at', p.updated_at,
            'organization_name', o.name,
            'user_name', u.name,
            'user_email', u.email
        ) INTO v_result
        FROM persons p
        LEFT JOIN organizations o ON o.id = p.organization_id
        LEFT JOIN users u ON u.id = p.user_id
        WHERE p.id = p_entity_id;

    ELSIF v_type = 'organizations' OR v_type = 'organization' THEN
        SELECT jsonb_build_object(
            'id', o.id,
            'name', o.name,
            'address', o.address,
            'user_id', o.user_id,
            'created_at', o.created_at,
            'updated_at', o.updated_at,
            'user_name', u.name,
            'user_email', u.email
        ) INTO v_result
        FROM organizations o
        LEFT JOIN users u ON u.id = o.user_id
        WHERE o.id = p_entity_id;

    ELSIF v_type = 'quotes' OR v_type = 'quote' THEN
        SELECT jsonb_build_object(
            'id', q.id,
            'subject', q.subject,
            'description', q.description,
            'grand_total', q.grand_total,
            'sub_total', q.sub_total,
            'discount_amount', q.discount_amount,
            'tax_amount', q.tax_amount,
            'user_id', q.user_id,
            'person_id', q.person_id,
            'lead_id', q.lead_id,
            'created_at', q.created_at,
            'updated_at', q.updated_at,
            'person_name', p.name,
            'person_emails', p.emails,
            'lead_title', l.title,
            'user_name', u.name,
            'user_email', u.email
        ) INTO v_result
        FROM quotes q
        LEFT JOIN persons p ON p.id = q.person_id
        LEFT JOIN leads l ON l.id = q.lead_id
        LEFT JOIN users u ON u.id = q.user_id
        WHERE q.id = p_entity_id;

    ELSIF v_type = 'activities' OR v_type = 'activity' THEN
        SELECT jsonb_build_object(
            'id', a.id,
            'title', a.title,
            'type', a.type,
            'comment', a.comment,
            'schedule_from', a.schedule_from,
            'schedule_to', a.schedule_to,
            'location', a.location,
            'is_done', a.is_done,
            'user_id', a.user_id,
            'created_at', a.created_at,
            'updated_at', a.updated_at,
            'lead_id', la.lead_id,
            'person_id', pa.person_id,
            'user_name', u.name,
            'user_email', u.email
        ) INTO v_result
        FROM activities a
        LEFT JOIN users u ON u.id = a.user_id
        LEFT JOIN lead_activities la ON la.activity_id = a.id
        LEFT JOIN person_activities pa ON pa.activity_id = a.id
        WHERE a.id = p_entity_id;
    END IF;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_entity_for_workflow(p_entity_type character varying, p_entity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 652 (class 1255 OID 99414)
-- Name: fn_get_latest_lead_by_person(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_latest_lead_by_person(p_person_id integer) RETURNS TABLE(id integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
      SELECT id FROM public.leads WHERE person_id = p_person_id ORDER BY created_at DESC LIMIT 1;
    $$;


ALTER FUNCTION public.fn_get_latest_lead_by_person(p_person_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 595 (class 1255 OID 99415)
-- Name: fn_get_lead_by_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_by_id(p_id integer) RETURNS TABLE(id integer, title character varying, description text, lead_value numeric, status boolean, lost_reason character varying, closed_at timestamp without time zone, user_id integer, person_id integer, lead_source_id integer, lead_type_id integer, lead_pipeline_id integer, lead_pipeline_stage_id integer, expected_close_date date, created_at timestamp without time zone, updated_at timestamp without time zone, person_name character varying, source_name character varying, stage_name character varying, pipeline_name character varying, type_name character varying, organization_id integer, organization_name character varying, user_name character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
        RETURN QUERY
        SELECT
            l.id::integer,
            l.title::character varying,
            l.description::text,
            l.lead_value::numeric,
            l.status::boolean,
            l.lost_reason::character varying,
            l.closed_at::timestamp without time zone,
            l.user_id::integer,
            l.person_id::integer,
            l.lead_source_id::integer,
            l.lead_type_id::integer,
            l.lead_pipeline_id::integer,
            l.lead_pipeline_stage_id::integer,
            l.expected_close_date::date,
            l.created_at::timestamp without time zone,
            l.updated_at::timestamp without time zone,
            p.name::character varying                  AS person_name,
            ls.name::character varying                 AS source_name,
            lps.name::character varying                AS stage_name,
            lp.name::character varying                 AS pipeline_name,
            lt.name::character varying                 AS type_name,
            COALESCE(l.organization_id, p.organization_id)::integer AS organization_id,
            org.name::character varying                AS organization_name,
            u.name::character varying                  AS user_name
        FROM leads l
        LEFT JOIN persons p                 ON p.id = l.person_id
        LEFT JOIN lead_sources ls           ON ls.id = l.lead_source_id
        LEFT JOIN lead_pipeline_stages lps  ON lps.id = l.lead_pipeline_stage_id
        LEFT JOIN lead_pipelines lp         ON lp.id = l.lead_pipeline_id
        LEFT JOIN lead_types lt             ON lt.id = l.lead_type_id
        LEFT JOIN organizations org         ON org.id = COALESCE(l.organization_id, p.organization_id)
        LEFT JOIN users u                   ON u.id = l.user_id
        WHERE l.id = p_id;
    END;
    $$;


ALTER FUNCTION public.fn_get_lead_by_id(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 604 (class 1255 OID 99416)
-- Name: fn_get_lead_latest_activity(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_latest_activity(p_lead_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', a.id,
        'title', a.title,
        'type', a.type,
        'comment', a.comment,
        'schedule_from', a.schedule_from,
        'schedule_to', a.schedule_to,
        'location', a.location,
        'is_done', a.is_done,
        'user_id', a.user_id,
        'created_at', a.created_at,
        'user_name', u.name,
        'user_email', u.email
    ) INTO v_result
    FROM activities a
    LEFT JOIN users u ON u.id = a.user_id
    JOIN lead_activities la ON la.activity_id = a.id
    WHERE la.lead_id = p_lead_id
      AND a.type NOT IN ('email', 'file', 'system')
    ORDER BY a.id DESC LIMIT 1;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_lead_latest_activity(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 836 (class 1255 OID 99417)
-- Name: fn_get_lead_latest_quote(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_latest_quote(p_lead_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', q.id,
        'subject', q.subject,
        'description', q.description,
        'grand_total', q.grand_total,
        'sub_total', q.sub_total,
        'expired_at', q.expired_at,
        'billing_address', q.billing_address,
        'shipping_address', q.shipping_address,
        'user_id', q.user_id,
        'user_name', u.name
    ) INTO v_result
    FROM quotes q
    LEFT JOIN users u ON u.id = q.user_id
    WHERE q.lead_id = p_lead_id
    ORDER BY q.id DESC LIMIT 1;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_lead_latest_quote(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 404 (class 1259 OID 99418)
-- Name: lead_pipelines; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_pipelines (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    rotten_days integer DEFAULT 30 NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_pipelines FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_pipelines OWNER TO crm_saas_app;

--
-- TOC entry 602 (class 1255 OID 99428)
-- Name: fn_get_lead_pipelines(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_pipelines() RETURNS SETOF public.lead_pipelines
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY SELECT * FROM lead_pipelines ORDER BY is_default DESC, name ASC;
END;
$$;


ALTER FUNCTION public.fn_get_lead_pipelines() OWNER TO crm_saas_app;

--
-- TOC entry 824 (class 1255 OID 115061)
-- Name: fn_get_lead_products(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_products(p_lead_id integer) RETURNS TABLE(id integer, lead_id integer, product_id integer, product_name character varying, sku character varying, quantity integer, price numeric, amount numeric, created_at timestamp without time zone, updated_at timestamp without time zone, warehouse_id integer, warehouse_location_id integer, warehouse_name character varying, warehouse_location_name character varying, is_recurring boolean, billing_cycle character varying, contract_duration integer, contract_start_date date, contract_end_date date)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT
              lp.id::integer,
              lp.lead_id::integer,
              lp.product_id::integer,
              p.name::character varying                 AS product_name,
              p.sku::character varying                  AS sku,
              lp.quantity::integer,
              lp.price::numeric,
              lp.amount::numeric,
              lp.created_at::timestamp without time zone,
              lp.updated_at::timestamp without time zone,
              lp.warehouse_id::integer,
              lp.warehouse_location_id::integer,
              w.name::character varying                 AS warehouse_name,
              wl.name::character varying                AS warehouse_location_name,
              COALESCE(lp.is_recurring, false)::boolean AS is_recurring,
              lp.billing_cycle::character varying       AS billing_cycle,
              COALESCE(lp.contract_duration, 1)::integer AS contract_duration,
              lp.contract_start_date::date              AS contract_start_date,
              lp.contract_end_date::date                AS contract_end_date
          FROM lead_products lp
          LEFT JOIN products p ON p.id = lp.product_id
          LEFT JOIN warehouses w ON w.id = lp.warehouse_id
          LEFT JOIN warehouse_locations wl ON wl.id = lp.warehouse_location_id
          WHERE lp.lead_id = p_lead_id
          ORDER BY lp.id ASC;
      END;
      $$;


ALTER FUNCTION public.fn_get_lead_products(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 405 (class 1259 OID 99430)
-- Name: lead_sources; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_sources (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_sources FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_sources OWNER TO crm_saas_app;

--
-- TOC entry 769 (class 1255 OID 99436)
-- Name: fn_get_lead_sources(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_sources() RETURNS SETOF public.lead_sources
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY SELECT * FROM lead_sources ORDER BY name ASC;
END;
$$;


ALTER FUNCTION public.fn_get_lead_sources() OWNER TO crm_saas_app;

--
-- TOC entry 406 (class 1259 OID 99437)
-- Name: lead_types; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_types (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_types FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_types OWNER TO crm_saas_app;

--
-- TOC entry 607 (class 1255 OID 99443)
-- Name: fn_get_lead_types(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_lead_types() RETURNS SETOF public.lead_types
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY SELECT * FROM lead_types ORDER BY name ASC;
END;
$$;


ALTER FUNCTION public.fn_get_lead_types() OWNER TO crm_saas_app;

--
-- TOC entry 705 (class 1255 OID 99444)
-- Name: fn_get_leads_kanban(integer, character varying, integer, numeric, integer, integer, integer, integer, date, date, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_leads_kanban(p_pipeline_id integer DEFAULT NULL::integer, p_search character varying DEFAULT ''::character varying, p_id integer DEFAULT NULL::integer, p_lead_value numeric DEFAULT NULL::numeric, p_user_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer, p_lead_type_id integer DEFAULT NULL::integer, p_lead_source_id integer DEFAULT NULL::integer, p_expected_close_date date DEFAULT NULL::date, p_created_at date DEFAULT NULL::date, p_lead_pipeline_stage_id integer DEFAULT NULL::integer, p_tag character varying DEFAULT NULL::character varying) RETURNS TABLE(id integer, title character varying, description text, lead_value numeric, status boolean, lost_reason character varying, closed_at timestamp without time zone, user_id integer, person_id integer, lead_source_id integer, lead_type_id integer, lead_pipeline_id integer, lead_pipeline_stage_id integer, expected_close_date date, created_at timestamp without time zone, updated_at timestamp without time zone, person_name character varying, source_name character varying, stage_name character varying, pipeline_name character varying, type_name character varying, user_name character varying, organization_id integer, organization_name character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          RETURN QUERY
          SELECT
              l.id::integer,
              l.title::character varying,
              l.description::text,
              l.lead_value::numeric,
              l.status::boolean,
              l.lost_reason::character varying,
              l.closed_at::timestamp without time zone,
              l.user_id::integer,
              l.person_id::integer,
              l.lead_source_id::integer,
              l.lead_type_id::integer,
              l.lead_pipeline_id::integer,
              l.lead_pipeline_stage_id::integer,
              l.expected_close_date::date,
              l.created_at::timestamp without time zone,
              l.updated_at::timestamp without time zone,
              p.name::character varying                  AS person_name,
              ls.name::character varying                 AS source_name,
              lps.name::character varying                AS stage_name,
              lp.name::character varying                 AS pipeline_name,
              lt.name::character varying                 AS type_name,
              u.name::character varying                  AS user_name,
              COALESCE(l.organization_id, p.organization_id)::integer AS organization_id,
              org.name::character varying                AS organization_name
          FROM leads l
          LEFT JOIN persons p                 ON p.id = l.person_id
          LEFT JOIN lead_sources ls           ON ls.id = l.lead_source_id
          LEFT JOIN lead_pipeline_stages lps  ON lps.id = l.lead_pipeline_stage_id
          LEFT JOIN lead_pipelines lp         ON lp.id = l.lead_pipeline_id
          LEFT JOIN lead_types lt             ON lt.id = l.lead_type_id
          LEFT JOIN organizations org         ON org.id = COALESCE(l.organization_id, p.organization_id)
          LEFT JOIN users u                   ON u.id = l.user_id
          WHERE
              (p_pipeline_id IS NULL OR l.lead_pipeline_id = p_pipeline_id)
              AND (p_search IS NULL OR p_search = '' OR l.title ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%' OR org.name ILIKE '%' || p_search || '%')
              AND (p_id IS NULL OR l.id = p_id)
              AND (p_lead_value IS NULL OR l.lead_value >= p_lead_value)
              AND (p_user_id IS NULL OR l.user_id = p_user_id)
              AND (p_person_id IS NULL OR l.person_id = p_person_id)
              AND (p_lead_type_id IS NULL OR l.lead_type_id = p_lead_type_id)
              AND (p_lead_source_id IS NULL OR l.lead_source_id = p_lead_source_id)
              AND (p_expected_close_date IS NULL OR l.expected_close_date = p_expected_close_date)
              AND (p_created_at IS NULL OR DATE(l.created_at) = p_created_at)
              AND (p_lead_pipeline_stage_id IS NULL OR l.lead_pipeline_stage_id = p_lead_pipeline_stage_id)
              AND (p_tag IS NULL OR p_tag = '' OR (l.custom_attributes->'tags')::text ILIKE '%' || p_tag || '%')
          ORDER BY l.id DESC;
      END;
      $$;


ALTER FUNCTION public.fn_get_leads_kanban(p_pipeline_id integer, p_search character varying, p_id integer, p_lead_value numeric, p_user_id integer, p_person_id integer, p_lead_type_id integer, p_lead_source_id integer, p_expected_close_date date, p_created_at date, p_lead_pipeline_stage_id integer, p_tag character varying) OWNER TO crm_saas_app;

--
-- TOC entry 569 (class 1255 OID 99445)
-- Name: fn_get_matching_workflows(text[], text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_matching_workflows(p_entity_types text[], p_event text) RETURNS TABLE(id integer, name character varying, description character varying, entity_type character varying, event character varying, condition_type character varying, conditions jsonb, actions jsonb, created_at timestamp with time zone, updated_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_clean_event text;
      BEGIN
          v_clean_event := LOWER(SPLIT_PART(p_event, ':', 2));
          IF v_clean_event = '' OR v_clean_event IS NULL THEN
              v_clean_event := LOWER(p_event);
          END IF;

          RETURN QUERY
          SELECT w.id, w.name, w.description, w.entity_type, w.event, w.condition_type,
                 COALESCE(w.conditions, '[]'::jsonb), COALESCE(w.actions, '[]'::jsonb),
                 w.created_at, w.updated_at
          FROM workflows w
          WHERE LOWER(w.entity_type) = ANY(SELECT LOWER(unnest(p_entity_types)))
            AND (LOWER(w.event) = LOWER(p_event)
                 OR LOWER(w.event) LIKE '%' || LOWER(p_event) || '%'
                 OR LOWER(p_event) LIKE '%' || LOWER(w.event) || '%'
                 OR LOWER(w.event) LIKE '%' || v_clean_event || '%');
      END;
      $$;


ALTER FUNCTION public.fn_get_matching_workflows(p_entity_types text[], p_event text) OWNER TO crm_saas_app;

--
-- TOC entry 557 (class 1255 OID 99446)
-- Name: fn_get_paginated_users(text, boolean, integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_paginated_users(p_search text DEFAULT NULL::text, p_status boolean DEFAULT NULL::boolean, p_role_id integer DEFAULT NULL::integer, p_exclude_role_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    DECLARE
        v_total bigint;
        v_rows jsonb;
    BEGIN
        SELECT COUNT(*) INTO v_total
        FROM users u
        WHERE (p_search IS NULL OR p_search = '' OR u.name ILIKE '%' || p_search || '%' OR u.email ILIKE '%' || p_search || '%')
          AND (p_status IS NULL OR u.status = p_status)
          AND (p_role_id IS NULL OR u.role_id = p_role_id)
          AND (p_exclude_role_id IS NULL OR u.role_id != p_exclude_role_id);

        SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_rows
        FROM (
            SELECT jsonb_build_object(
                'id', u.id,
                'name', u.name,
                'email', u.email,
                'status', u.status,
                'view_permission', u.view_permission,
                'role_id', u.role_id,
                'role_name', r.name,
                'image', u.image,
                'created_at', u.created_at,
                'updated_at', u.updated_at
            ) AS row_data
            FROM users u
            LEFT JOIN roles r ON u.role_id = r.id
            WHERE (p_search IS NULL OR p_search = '' OR u.name ILIKE '%' || p_search || '%' OR u.email ILIKE '%' || p_search || '%')
              AND (p_status IS NULL OR u.status = p_status)
              AND (p_role_id IS NULL OR u.role_id = p_role_id)
              AND (p_exclude_role_id IS NULL OR u.role_id != p_exclude_role_id)
            ORDER BY u.id ASC
            LIMIT p_limit OFFSET p_offset
        ) sub;

        RETURN jsonb_build_object('rows', v_rows, 'total', v_total);
    END;
    $$;


ALTER FUNCTION public.fn_get_paginated_users(p_search text, p_status boolean, p_role_id integer, p_exclude_role_id integer, p_limit integer, p_offset integer) OWNER TO crm_saas_app;

--
-- TOC entry 746 (class 1255 OID 99447)
-- Name: fn_get_person_latest_activity(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_person_latest_activity(p_person_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', a.id,
        'title', a.title,
        'type', a.type,
        'comment', a.comment,
        'schedule_from', a.schedule_from,
        'schedule_to', a.schedule_to,
        'location', a.location,
        'is_done', a.is_done,
        'user_id', a.user_id,
        'created_at', a.created_at,
        'user_name', u.name,
        'user_email', u.email
    ) INTO v_result
    FROM activities a
    LEFT JOIN users u ON u.id = a.user_id
    JOIN person_activities pa ON pa.activity_id = a.id
    WHERE pa.person_id = p_person_id
      AND a.type NOT IN ('email', 'file', 'system')
    ORDER BY a.id DESC LIMIT 1;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_person_latest_activity(p_person_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 407 (class 1259 OID 99448)
-- Name: lead_pipeline_stages; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_pipeline_stages (
    id integer NOT NULL,
    code character varying(255) DEFAULT NULL::character varying,
    name character varying(255) DEFAULT NULL::character varying,
    probability integer DEFAULT 0 NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    lead_pipeline_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_pipeline_stages FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_pipeline_stages OWNER TO crm_saas_app;

--
-- TOC entry 683 (class 1255 OID 99462)
-- Name: fn_get_pipeline_stages(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_pipeline_stages(p_pipeline_id integer DEFAULT NULL::integer) RETURNS SETOF public.lead_pipeline_stages
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    IF p_pipeline_id IS NOT NULL THEN
        RETURN QUERY
            SELECT * FROM lead_pipeline_stages
            WHERE lead_pipeline_id = p_pipeline_id
            ORDER BY sort_order ASC;
    ELSE
        RETURN QUERY
            SELECT * FROM lead_pipeline_stages
            ORDER BY lead_pipeline_id ASC, sort_order ASC;
    END IF;
END;
$$;


ALTER FUNCTION public.fn_get_pipeline_stages(p_pipeline_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 622 (class 1255 OID 99463)
-- Name: fn_get_product_by_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_product_by_id(p_id integer) RETURNS SETOF public.products
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY SELECT * FROM products WHERE id = p_id;
END;
$$;


ALTER FUNCTION public.fn_get_product_by_id(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 629 (class 1255 OID 99464)
-- Name: fn_get_product_inventories(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_product_inventories(p_product_id integer) RETURNS TABLE(id integer, product_id integer, warehouse_id integer, warehouse_location_id integer, in_stock integer, allocated integer, warehouse_name character varying, warehouse_location_name character varying)
    LANGUAGE plpgsql
    AS $$
      BEGIN
        RETURN QUERY
        SELECT pi.id, pi.product_id, pi.warehouse_id, pi.warehouse_location_id, 
               COALESCE(pi.in_stock, 0) AS in_stock, COALESCE(pi.allocated, 0) AS allocated,
               COALESCE(w.name, '')::VARCHAR as warehouse_name, 
               COALESCE(wl.name, '')::VARCHAR as warehouse_location_name
        FROM product_inventories pi
        LEFT JOIN warehouses w ON w.id = pi.warehouse_id
        LEFT JOIN warehouse_locations wl ON wl.id = pi.warehouse_location_id
        WHERE pi.product_id = p_product_id
        ORDER BY pi.id ASC;
      END;
      $$;


ALTER FUNCTION public.fn_get_product_inventories(p_product_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 775 (class 1255 OID 99465)
-- Name: fn_get_quote_by_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_quote_by_id(p_id integer) RETURNS TABLE(id integer, subject character varying, description text, billing_address jsonb, shipping_address jsonb, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp with time zone, person_id integer, user_id integer, lead_id integer, custom_attributes jsonb, person_name character varying, user_name character varying, created_at timestamp with time zone, updated_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
      BEGIN
          RETURN QUERY
          SELECT
              q.id::integer,
              q.subject::character varying,
              q.description::text,
              COALESCE(q.billing_address, '{}'::jsonb) AS billing_address,
              COALESCE(q.shipping_address, '{}'::jsonb) AS shipping_address,
              q.discount_percent::numeric,
              q.discount_amount::numeric,
              q.tax_amount::numeric,
              q.adjustment_amount::numeric,
              q.sub_total::numeric,
              q.grand_total::numeric,
              q.expired_at::timestamp with time zone,
              q.person_id::integer,
              q.user_id::integer,
              COALESCE(q.lead_id, lq.lead_id)::integer AS lead_id,
              COALESCE(q.custom_attributes, '{}'::jsonb) AS custom_attributes,
              p.name::character varying AS person_name,
              u.name::character varying AS user_name,
              q.created_at::timestamp with time zone,
              q.updated_at::timestamp with time zone
          FROM quotes q
          LEFT JOIN persons p ON p.id = q.person_id
          LEFT JOIN users u ON u.id = q.user_id
          LEFT JOIN LATERAL (SELECT lead_quotes.lead_id FROM lead_quotes WHERE lead_quotes.quote_id = q.id LIMIT 1) lq ON true
          WHERE q.id = p_id;
      END;
      $$;


ALTER FUNCTION public.fn_get_quote_by_id(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 714 (class 1255 OID 99466)
-- Name: fn_get_quote_items(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_quote_items(p_quote_id integer) RETURNS SETOF public.quote_items
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
BEGIN
    RETURN QUERY SELECT * FROM quote_items WHERE quote_items.quote_id = p_quote_id ORDER BY id ASC;
END;
$$;


ALTER FUNCTION public.fn_get_quote_items(p_quote_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 754 (class 1255 OID 114436)
-- Name: fn_get_report_accounts(timestamp with time zone, timestamp with time zone, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_accounts(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        revenue_by_org_data jsonb;
        engagement_mix_data jsonb;
        orgs_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._account_stats;
        CREATE TEMP TABLE _account_stats AS
        WITH org_base AS (
          SELECT o.id, o.name, o.address, o.created_at
          FROM organizations o
          WHERE (p_search IS NULL OR p_search = '' OR o.name ILIKE '%' || p_search || '%')
        ),
        org_contacts AS (
          SELECT p.organization_id, COUNT(p.id)::int as contacts_count
          FROM persons p
          GROUP BY p.organization_id
        ),
        org_leads AS (
          SELECT 
            l.organization_id,
            COUNT(*)::int as total_deals,
            COUNT(*) FILTER (WHERE l.outcome = 'won')::int as won_deals,
            COUNT(*) FILTER (WHERE l.outcome = 'open')::int as open_deals,
            COALESCE(SUM(l.lead_value) FILTER (WHERE l.outcome = 'won'), 0)::numeric as won_value,
            COALESCE(SUM(l.lead_value) FILTER (WHERE l.outcome = 'open'), 0)::numeric as open_value
          FROM v_lead_report l
          WHERE l.organization_id IS NOT NULL
            AND (p_from IS NULL OR l.created_at >= p_from)
            AND (p_to IS NULL OR l.created_at <= p_to + interval '1 day')
          GROUP BY l.organization_id
        ),
        org_activities AS (
          SELECT 
            l.organization_id,
            COUNT(DISTINCT a.id)::int as total_activities,
            MAX(a.schedule_from) as last_activity_at
          FROM activities a
          JOIN lead_activities la ON la.activity_id = a.id
          JOIN leads l ON l.id = la.lead_id
          WHERE l.organization_id IS NOT NULL
          GROUP BY l.organization_id
        )
        SELECT 
          ob.id as organization_id,
          ob.name as organization_name,
          COALESCE(ob.address->>'city', ob.address->>'country', 'India') as location,
          COALESCE(oc.contacts_count, 0) as contacts_count,
          COALESCE(ol.total_deals, 0) as total_deals,
          COALESCE(ol.won_deals, 0) as won_deals,
          COALESCE(ol.open_deals, 0) as open_deals,
          COALESCE(ol.won_value, 0) as won_value,
          COALESCE(ol.open_value, 0) as open_value,
          COALESCE(oa.total_activities, 0) as total_activities,
          oa.last_activity_at,
          CASE 
            WHEN oa.last_activity_at >= now() - interval '30 days' THEN 'Active Engagement'
            WHEN oa.last_activity_at IS NOT NULL AND oa.last_activity_at < now() - interval '30 days' THEN 'Stale Account'
            WHEN COALESCE(ol.total_deals, 0) > 0 THEN 'Deals Pending'
            ELSE 'Unengaged'
          END as engagement_status
        FROM org_base ob
        LEFT JOIN org_contacts oc ON oc.organization_id = ob.id
        LEFT JOIN org_leads ol ON ol.organization_id = ob.id
        LEFT JOIN org_activities oa ON oa.organization_id = ob.id;

        SELECT jsonb_build_object(
          'total_accounts', COUNT(*),
          'total_won_revenue', COALESCE(SUM(won_value), 0),
          'total_open_value', COALESCE(SUM(open_value), 0),
          'active_accounts_count', COUNT(*) FILTER (WHERE engagement_status = 'Active Engagement'),
          'stale_accounts_count', COUNT(*) FILTER (WHERE engagement_status = 'Stale Account'),
          'top_account_name', (SELECT organization_name FROM _account_stats ORDER BY won_value DESC LIMIT 1)
        ) INTO kpis_data
        FROM _account_stats;

        SELECT jsonb_agg(sub) INTO revenue_by_org_data FROM (
          SELECT organization_name as label, won_value as value, won_deals as count
          FROM _account_stats
          WHERE won_value > 0
          ORDER BY won_value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(sub) INTO engagement_mix_data FROM (
          SELECT engagement_status as label, COUNT(*)::int as count, COUNT(*)::int as value
          FROM _account_stats
          GROUP BY engagement_status
          ORDER BY count DESC
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO orgs_data FROM (
          SELECT * FROM _account_stats
          ORDER BY won_value DESC, total_deals DESC
        ) f;

        DROP TABLE IF EXISTS pg_temp._account_stats;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'revenue_by_org', COALESCE(revenue_by_org_data, '[]'::jsonb),
          'engagement_mix', COALESCE(engagement_mix_data, '[]'::jsonb),
          'accounts', COALESCE(orgs_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_accounts(p_from timestamp with time zone, p_to timestamp with time zone, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 788 (class 1255 OID 114437)
-- Name: fn_get_report_accounts(timestamp with time zone, timestamp with time zone, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_accounts(p_from timestamp with time zone, p_to timestamp with time zone, p_search character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
        SELECT public.fn_get_report_accounts(p_from, p_to, p_search);
      $$;


ALTER FUNCTION public.fn_get_report_accounts(p_from timestamp with time zone, p_to timestamp with time zone, p_search character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 669 (class 1255 OID 99467)
-- Name: fn_get_report_activities(timestamp with time zone, timestamp with time zone, integer, character varying, character varying, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_activities(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_user_id integer DEFAULT NULL::integer, p_type character varying DEFAULT NULL::character varying, p_status character varying DEFAULT NULL::character varying, p_overdue boolean DEFAULT NULL::boolean) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        acts_data jsonb;
        type_data jsonb;
        user_data jsonb;
        days_data jsonb;
        kpis_data jsonb;
        v_total_acts int;
        v_completed int;
        v_pending int;
        v_overdue int;
        v_scheduled_today int;
      BEGIN
        WITH filtered AS (
          SELECT a.id,
                 a.title,
                 a.type,
                 a.comment,
                 a.location,
                 a.schedule_from,
                 a.schedule_to,
                 a.is_done,
                 a.created_at,
                 a.completed_at,
                 u.name as user_name,
                 l.id as lead_id,
                 l.title as lead_title,
                 p.name as person_name,
                 (NOT a.is_done AND a.schedule_to < now()) as is_overdue,
                 CASE 
                   WHEN a.is_done THEN 'Completed'
                   WHEN (NOT a.is_done AND a.schedule_to < now()) THEN 'Overdue'
                   ELSE 'Pending'
                 END as computed_status
          FROM activities a
          LEFT JOIN users u ON u.id = a.user_id
          LEFT JOIN lead_activities la ON la.activity_id = a.id
          LEFT JOIN leads l ON l.id = la.lead_id
          LEFT JOIN person_activities pa ON pa.activity_id = a.id
          LEFT JOIN persons p ON p.id = pa.person_id
          WHERE (p_from IS NULL OR a.schedule_from >= p_from)
            AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
            AND (p_user_id IS NULL OR a.user_id = p_user_id)
            AND (p_type IS NULL OR p_type = '' OR a.type = p_type)
            AND (p_overdue IS NULL OR (NOT a.is_done AND a.schedule_to < now()) = p_overdue)
            AND (
              p_status IS NULL OR p_status = '' OR
              (p_status = 'Completed' AND a.is_done) OR
              (p_status = 'Pending' AND NOT a.is_done) OR
              (p_status = 'Overdue' AND NOT a.is_done AND a.schedule_to < now())
            )
        )
        SELECT 
          COUNT(*),
          COUNT(*) FILTER (WHERE is_done),
          COUNT(*) FILTER (WHERE NOT is_done),
          COUNT(*) FILTER (WHERE is_overdue),
          COUNT(*) FILTER (WHERE schedule_from::date = CURRENT_DATE)
        INTO v_total_acts, v_completed, v_pending, v_overdue, v_scheduled_today
        FROM filtered;

        kpis_data := jsonb_build_object(
          'total_activities', v_total_acts,
          'completed_count', v_completed,
          'pending_count', v_pending,
          'overdue_count', v_overdue,
          'scheduled_today_count', v_scheduled_today,
          'completion_rate', CASE WHEN v_total_acts > 0 THEN ROUND(100.0 * v_completed / v_total_acts, 1) ELSE 0 END
        );

        -- Type breakdown
        WITH filtered AS (
          SELECT type FROM activities a
          WHERE (p_from IS NULL OR a.schedule_from >= p_from)
            AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
            AND (p_user_id IS NULL OR a.user_id = p_user_id)
        )
        SELECT jsonb_agg(to_jsonb(t)) INTO type_data FROM (
          SELECT type as label, COUNT(*) as count
          FROM filtered
          GROUP BY type
          ORDER BY count DESC
        ) t;

        -- User breakdown
        WITH filtered AS (
          SELECT u.name as user_name, a.is_done, (NOT a.is_done AND a.schedule_to < now()) as is_overdue
          FROM activities a
          LEFT JOIN users u ON u.id = a.user_id
          WHERE (p_from IS NULL OR a.schedule_from >= p_from)
            AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
        )
        SELECT jsonb_agg(to_jsonb(u)) INTO user_data FROM (
          SELECT user_name as label,
                 COUNT(*) FILTER (WHERE is_done) as completed,
                 COUNT(*) FILTER (WHERE NOT is_done AND NOT is_overdue) as pending,
                 COUNT(*) FILTER (WHERE is_overdue) as overdue
          FROM filtered
          GROUP BY user_name
          ORDER BY COUNT(*) DESC
          LIMIT 8
        ) u;

        -- Next 7 days
        SELECT jsonb_agg(to_jsonb(d)) INTO days_data FROM (
          SELECT to_char(d_series, 'Dy, DD') as label,
                 (
                   SELECT COUNT(*) FROM activities a
                   WHERE NOT a.is_done
                     AND a.schedule_from::date = d_series::date
                     AND (p_user_id IS NULL OR a.user_id = p_user_id)
                 ) as count
          FROM generate_series(CURRENT_DATE, CURRENT_DATE + interval '6 days', '1 day') d_series
        ) d;

        -- Activity details list
        WITH filtered AS (
          SELECT DISTINCT ON (a.id)
                 a.id,
                 a.title,
                 a.type,
                 a.comment,
                 a.location,
                 a.schedule_from,
                 a.schedule_to,
                 a.is_done,
                 a.created_at,
                 a.completed_at,
                 u.name as user_name,
                 l.id as lead_id,
                 l.title as lead_title,
                 p.name as person_name,
                 CASE 
                   WHEN a.is_done THEN 'Completed'
                   WHEN (NOT a.is_done AND a.schedule_to < now()) THEN 'Overdue'
                   ELSE 'Pending'
                 END as computed_status
          FROM activities a
          LEFT JOIN users u ON u.id = a.user_id
          LEFT JOIN lead_activities la ON la.activity_id = a.id
          LEFT JOIN leads l ON l.id = la.lead_id
          LEFT JOIN person_activities pa ON pa.activity_id = a.id
          LEFT JOIN persons p ON p.id = pa.person_id
          WHERE (p_from IS NULL OR a.schedule_from >= p_from)
            AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
            AND (p_user_id IS NULL OR a.user_id = p_user_id)
            AND (p_type IS NULL OR p_type = '' OR a.type = p_type)
            AND (p_overdue IS NULL OR (NOT a.is_done AND a.schedule_to < now()) = p_overdue)
            AND (
              p_status IS NULL OR p_status = '' OR
              (p_status = 'Completed' AND a.is_done) OR
              (p_status = 'Pending' AND NOT a.is_done) OR
              (p_status = 'Overdue' AND NOT a.is_done AND a.schedule_to < now())
            )
          ORDER BY a.id, a.schedule_from DESC
          LIMIT 500
        )
        SELECT jsonb_agg(to_jsonb(f)) INTO acts_data FROM filtered f;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'type_mix', COALESCE(type_data, '[]'::jsonb),
          'user_breakdown', COALESCE(user_data, '[]'::jsonb),
          'upcoming_days', COALESCE(days_data, '[]'::jsonb),
          'activities', COALESCE(acts_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_activities(p_from timestamp with time zone, p_to timestamp with time zone, p_user_id integer, p_type character varying, p_status character varying, p_overdue boolean) OWNER TO crm_saas_app;

--
-- TOC entry 539 (class 1255 OID 99469)
-- Name: fn_get_report_activities(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_activities(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_type character varying, p_status character varying, p_overdue character varying, p_lead character varying, p_person character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        type_mix_data jsonb;
        user_breakdown_data jsonb;
        upcoming_data jsonb;
        activities_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_activities;
        CREATE TEMP TABLE _filtered_activities AS
        SELECT 
          a.id,
          a.title,
          a.type,
          a.comment,
          a.location,
          a.schedule_from,
          a.schedule_to,
          a.is_done,
          a.created_at,
          a.completed_at,
          COALESCE(u.name, 'Unassigned') as user_name,
          a.user_id,
          l.id as lead_id,
          l.title as lead_title,
          p.name as person_name,
          p.id as person_id,
          CASE 
            WHEN a.is_done THEN 'Completed'
            WHEN a.schedule_to < now() THEN 'Overdue'
            ELSE 'Pending'
          END as computed_status
        FROM activities a
        LEFT JOIN users u ON u.id = a.user_id
        LEFT JOIN lead_activities la ON la.activity_id = a.id
        LEFT JOIN leads l ON l.id = la.lead_id
        LEFT JOIN person_activities pa ON pa.activity_id = a.id
        LEFT JOIN persons p ON p.id = pa.person_id
        WHERE (p_from IS NULL OR a.schedule_from >= p_from)
          AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
          AND (p_user IS NULL OR p_user = '' OR a.user_id::text = p_user OR u.name ILIKE p_user)
          AND (p_type IS NULL OR p_type = '' OR a.type ILIKE p_type)
          AND (
            p_status IS NULL OR p_status = '' OR
            (p_status = 'Completed' AND a.is_done) OR
            (p_status = 'Pending' AND NOT a.is_done)
          )
          AND (
            p_overdue IS NULL OR p_overdue = '' OR
            (p_overdue = 'yes' AND NOT a.is_done AND a.schedule_to < now()) OR
            (p_overdue = 'no' AND (a.is_done OR a.schedule_to >= now()))
          )
          AND (p_lead IS NULL OR p_lead = '' OR l.title ILIKE '%' || p_lead || '%' OR l.id::text = p_lead)
          AND (p_person IS NULL OR p_person = '' OR p.name ILIKE p_person OR p.id::text = p_person);

        SELECT jsonb_build_object(
          'total_activities', COUNT(*),
          'completed_count', COUNT(*) FILTER (WHERE computed_status = 'Completed'),
          'pending_count', COUNT(*) FILTER (WHERE computed_status = 'Pending'),
          'overdue_count', COUNT(*) FILTER (WHERE computed_status = 'Overdue'),
          'scheduled_today_count', COUNT(*) FILTER (WHERE schedule_from::date = CURRENT_DATE),
          'completion_rate', CASE WHEN COUNT(*) > 0 THEN ROUND(100.0 * COUNT(*) FILTER (WHERE computed_status = 'Completed') / COUNT(*), 1) ELSE 0 END
        ) INTO kpis_data
        FROM pg_temp._filtered_activities;

        SELECT jsonb_agg(sub) INTO type_mix_data FROM (
          SELECT type as label, COUNT(*)::int as count
          FROM pg_temp._filtered_activities
          GROUP BY type
          ORDER BY count DESC
        ) sub;

        SELECT jsonb_agg(jsonb_build_object(
          'label', s.user_name,
          'completed', s.completed,
          'pending', s.pending,
          'overdue', s.overdue
        )) INTO user_breakdown_data FROM (
          SELECT 
            user_name,
            COUNT(*) FILTER (WHERE computed_status = 'Completed')::int as completed,
            COUNT(*) FILTER (WHERE computed_status = 'Pending')::int as pending,
            COUNT(*) FILTER (WHERE computed_status = 'Overdue')::int as overdue
          FROM pg_temp._filtered_activities
          GROUP BY user_name
          ORDER BY COUNT(*) DESC
          LIMIT 10
        ) s;

        WITH days_cte AS (
          SELECT generate_series(CURRENT_DATE, CURRENT_DATE + interval '6 days', '1 day'::interval)::date as d
        ),
        counts_cte AS (
          SELECT d.d, to_char(d.d, 'Dy DD') as label, COUNT(f.id)::int as count
          FROM days_cte d
          LEFT JOIN pg_temp._filtered_activities f ON f.schedule_from::date = d.d AND NOT f.is_done
          GROUP BY d.d
          ORDER BY d.d ASC
        )
        SELECT jsonb_agg(jsonb_build_object('label', c.label, 'count', c.count)) INTO upcoming_data
        FROM counts_cte c;

        SELECT jsonb_agg(to_jsonb(f)) INTO activities_data FROM (
          SELECT * FROM pg_temp._filtered_activities
          ORDER BY schedule_from DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_activities;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'type_mix', COALESCE(type_mix_data, '[]'::jsonb),
          'user_breakdown', COALESCE(user_breakdown_data, '[]'::jsonb),
          'upcoming_days', COALESCE(upcoming_data, '[]'::jsonb),
          'activities', COALESCE(activities_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_activities(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_type character varying, p_status character varying, p_overdue character varying, p_lead character varying, p_person character varying) OWNER TO crm_saas_app;

--
-- TOC entry 567 (class 1255 OID 99470)
-- Name: fn_get_report_activities(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_activities(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_type character varying, p_status character varying, p_overdue character varying, p_lead character varying, p_person character varying, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
  result jsonb;
  kpis_data jsonb;
  type_mix_data jsonb;
  user_breakdown_data jsonb;
  upcoming_data jsonb;
  activities_data jsonb;
BEGIN
  DROP TABLE IF EXISTS pg_temp._filtered_activities;
  CREATE TEMP TABLE _filtered_activities AS
  SELECT 
    a.id,
    a.title,
    a.type,
    a.comment,
    a.location,
    a.schedule_from,
    a.schedule_to,
    a.is_done,
    a.created_at,
    a.completed_at,
    COALESCE(u.name, 'Unassigned') as user_name,
    a.user_id,
    l.id as lead_id,
    l.title as lead_title,
    p.name as person_name,
    p.id as person_id,
    CASE 
      WHEN a.is_done THEN 'Completed'
      WHEN a.schedule_to < now() THEN 'Overdue'
      ELSE 'Pending'
    END as computed_status
  FROM activities a
  LEFT JOIN users u ON u.id = a.user_id
  LEFT JOIN lead_activities la ON la.activity_id = a.id
  LEFT JOIN leads l ON l.id = la.lead_id
  LEFT JOIN person_activities pa ON pa.activity_id = a.id
  LEFT JOIN persons p ON p.id = pa.person_id
  WHERE (p_from IS NULL OR a.schedule_from >= p_from)
    AND (p_to IS NULL OR a.schedule_from <= p_to + interval '1 day')
    AND (p_tenant_id IS NULL OR a.tenant_id = p_tenant_id)
    AND (p_user IS NULL OR p_user = '' OR a.user_id::text = p_user OR u.name ILIKE p_user)
    AND (p_type IS NULL OR p_type = '' OR a.type ILIKE p_type)
    AND (
      p_status IS NULL OR p_status = '' OR
      (p_status = 'Completed' AND a.is_done) OR
      (p_status = 'Pending' AND NOT a.is_done)
    )
    AND (
      p_overdue IS NULL OR p_overdue = '' OR
      (p_overdue = 'yes' AND NOT a.is_done AND a.schedule_to < now()) OR
      (p_overdue = 'no' AND (a.is_done OR a.schedule_to >= now()))
    )
    AND (p_lead IS NULL OR p_lead = '' OR l.title ILIKE '%' || p_lead || '%' OR l.id::text = p_lead)
    AND (p_person IS NULL OR p_person = '' OR p.name ILIKE p_person OR p.id::text = p_person);

  SELECT jsonb_build_object(
    'total_activities', COUNT(*),
    'completed_count', COUNT(*) FILTER (WHERE computed_status = 'Completed'),
    'pending_count', COUNT(*) FILTER (WHERE computed_status = 'Pending'),
    'overdue_count', COUNT(*) FILTER (WHERE computed_status = 'Overdue'),
    'scheduled_today_count', COUNT(*) FILTER (WHERE schedule_from::date = CURRENT_DATE),
    'completion_rate', CASE WHEN COUNT(*) > 0 THEN ROUND(100.0 * COUNT(*) FILTER (WHERE computed_status = 'Completed') / COUNT(*), 1) ELSE 0 END
  ) INTO kpis_data
  FROM pg_temp._filtered_activities;

  SELECT jsonb_agg(sub) INTO type_mix_data FROM (
    SELECT INITCAP(type) as label, COUNT(*)::int as count
    FROM pg_temp._filtered_activities
    GROUP BY INITCAP(type)
    ORDER BY count DESC
  ) sub;

  SELECT jsonb_agg(jsonb_build_object(
    'label', s.user_name,
    'completed', s.completed,
    'pending', s.pending,
    'overdue', s.overdue
  )) INTO user_breakdown_data FROM (
    SELECT 
      user_name,
      COUNT(*) FILTER (WHERE computed_status = 'Completed')::int as completed,
      COUNT(*) FILTER (WHERE computed_status = 'Pending')::int as pending,
      COUNT(*) FILTER (WHERE computed_status = 'Overdue')::int as overdue
    FROM pg_temp._filtered_activities
    GROUP BY user_name
    ORDER BY COUNT(*) DESC
    LIMIT 10
  ) s;

  WITH days_cte AS (
    SELECT generate_series(CURRENT_DATE, CURRENT_DATE + interval '6 days', '1 day'::interval)::date as d
  ),
  counts_cte AS (
    SELECT d.d, to_char(d.d, 'Dy DD') as label, COUNT(f.id)::int as count
    FROM days_cte d
    LEFT JOIN pg_temp._filtered_activities f ON f.schedule_from::date = d.d AND NOT f.is_done
    GROUP BY d.d
    ORDER BY d.d ASC
  )
  SELECT jsonb_agg(jsonb_build_object('label', c.label, 'count', c.count)) INTO upcoming_data
  FROM counts_cte c;

  SELECT jsonb_agg(to_jsonb(f)) INTO activities_data FROM (
    SELECT * FROM pg_temp._filtered_activities
    ORDER BY schedule_from DESC
    LIMIT 500
  ) f;

  DROP TABLE IF EXISTS pg_temp._filtered_activities;

  result := jsonb_build_object(
    'kpis', kpis_data,
    'type_mix', COALESCE(type_mix_data, '[]'::jsonb),
    'user_breakdown', COALESCE(user_breakdown_data, '[]'::jsonb),
    'upcoming_days', COALESCE(upcoming_data, '[]'::jsonb),
    'activities', COALESCE(activities_data, '[]'::jsonb)
  );

  RETURN result;
END;
$$;


ALTER FUNCTION public.fn_get_report_activities(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_type character varying, p_status character varying, p_overdue character varying, p_lead character varying, p_person character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 620 (class 1255 OID 99472)
-- Name: fn_get_report_filter_options(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_filter_options() RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        v_owners jsonb;
        v_orgs jsonb;
        v_sources jsonb;
        v_types jsonb;
        v_pipelines jsonb;
        v_stages jsonb;
        v_warehouses jsonb;
        v_products jsonb;
        v_persons jsonb;
      BEGIN
        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_owners
        FROM (SELECT id, name FROM users WHERE status = true ORDER BY name) u;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_orgs
        FROM (SELECT id, name FROM organizations ORDER BY name) o;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_sources
        FROM (SELECT id, name FROM lead_sources ORDER BY name) s;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_types
        FROM (SELECT id, name FROM lead_types ORDER BY name) t;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_pipelines
        FROM (SELECT id, name FROM lead_pipelines ORDER BY name) p;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'pipeline_id', lead_pipeline_id)) INTO v_stages
        FROM (SELECT id, name, lead_pipeline_id FROM lead_pipeline_stages ORDER BY sort_order) st;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_warehouses
        FROM (SELECT id, name FROM warehouses ORDER BY name) w;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_products
        FROM (SELECT id, name FROM products ORDER BY name) pr;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_persons
        FROM (SELECT id, name FROM persons ORDER BY name) pe;

        result := jsonb_build_object(
          'owners', COALESCE(v_owners, '[]'::jsonb),
          'organizations', COALESCE(v_orgs, '[]'::jsonb),
          'sources', COALESCE(v_sources, '[]'::jsonb),
          'types', COALESCE(v_types, '[]'::jsonb),
          'pipelines', COALESCE(v_pipelines, '[]'::jsonb),
          'stages', COALESCE(v_stages, '[]'::jsonb),
          'warehouses', COALESCE(v_warehouses, '[]'::jsonb),
          'products', COALESCE(v_products, '[]'::jsonb),
          'persons', COALESCE(v_persons, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_filter_options() OWNER TO crm_saas_app;

--
-- TOC entry 750 (class 1255 OID 99473)
-- Name: fn_get_report_filter_options(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_filter_options(p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        v_owners jsonb;
        v_orgs jsonb;
        v_sources jsonb;
        v_types jsonb;
        v_pipelines jsonb;
        v_stages jsonb;
        v_warehouses jsonb;
        v_products jsonb;
        v_persons jsonb;
      BEGIN
        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_owners
        FROM (
          SELECT id, name FROM users 
          WHERE status = true AND (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) u;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_orgs
        FROM (
          SELECT id, name FROM organizations 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) o;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_sources
        FROM (
          SELECT id, name FROM lead_sources 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) s;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_types
        FROM (
          SELECT id, name FROM lead_types 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) t;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_pipelines
        FROM (
          SELECT id, name FROM lead_pipelines 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) p;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name, 'pipeline_id', lead_pipeline_id)) INTO v_stages
        FROM (
          SELECT st.id, st.name, st.lead_pipeline_id 
          FROM lead_pipeline_stages st
          JOIN lead_pipelines lp ON lp.id = st.lead_pipeline_id
          WHERE (p_tenant_id IS NULL OR lp.tenant_id = p_tenant_id OR st.tenant_id = p_tenant_id)
          ORDER BY st.sort_order
        ) st;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_warehouses
        FROM (
          SELECT id, name FROM warehouses 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) w;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_products
        FROM (
          SELECT id, name FROM products 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) pr;

        SELECT jsonb_agg(jsonb_build_object('id', id, 'name', name)) INTO v_persons
        FROM (
          SELECT id, name FROM persons 
          WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
          ORDER BY name
        ) pe;

        result := jsonb_build_object(
          'owners', COALESCE(v_owners, '[]'::jsonb),
          'organizations', COALESCE(v_orgs, '[]'::jsonb),
          'sources', COALESCE(v_sources, '[]'::jsonb),
          'types', COALESCE(v_types, '[]'::jsonb),
          'pipelines', COALESCE(v_pipelines, '[]'::jsonb),
          'stages', COALESCE(v_stages, '[]'::jsonb),
          'warehouses', COALESCE(v_warehouses, '[]'::jsonb),
          'products', COALESCE(v_products, '[]'::jsonb),
          'persons', COALESCE(v_persons, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_filter_options(p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 699 (class 1255 OID 114438)
-- Name: fn_get_report_forecast(timestamp with time zone, timestamp with time zone, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_forecast(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_pipeline character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      monthly_forecast_data jsonb;
      confidence_mix_data jsonb;
      forecast_deals_data jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._forecast_leads;
      CREATE TEMP TABLE _forecast_leads AS
      SELECT 
        l.id as lead_id,
        l.title as lead_title,
        COALESCE(o.name, 'Direct Client') as organization_name,
        COALESCE(u.name, 'Unassigned') as owner_name,
        COALESCE(l.pipeline_name, lp.name, 'Default Pipeline') as pipeline_name,
        COALESCE(lps.name, l.stage_name, 'New') as stage_name,
        COALESCE(lps.probability, 10)::int as probability,
        COALESCE(l.lead_value, 0)::numeric as lead_value,
        ROUND((COALESCE(l.lead_value, 0) * COALESCE(lps.probability, 10) / 100.0), 2)::numeric as weighted_value,
        COALESCE(l.expected_close_date, (l.created_at + interval '30 days')::date) as expected_close_date,
        l.created_at,
        ROUND(EXTRACT(EPOCH FROM (now() - l.created_at)) / 86400.0, 0)::int as age_days,
        CASE 
          WHEN COALESCE(lps.probability, 10) >= 80 THEN 'Commit'
          WHEN COALESCE(lps.probability, 10) >= 50 THEN 'Best Case'
          ELSE 'Pipeline'
        END as confidence_category
      FROM v_lead_report l
      LEFT JOIN organizations o ON o.id = l.organization_id
      LEFT JOIN users u ON u.id = l.user_id
      LEFT JOIN lead_pipelines lp ON lp.id = l.lead_pipeline_id
      LEFT JOIN lead_pipeline_stages lps ON lps.id = l.lead_pipeline_stage_id
      WHERE l.outcome = 'open'
        AND (
          p_pipeline IS NULL OR p_pipeline = ''
          OR l.lead_pipeline_id::text = p_pipeline
          OR l.pipeline_name ILIKE p_pipeline
          OR lp.id::text = p_pipeline
          OR lp.name ILIKE p_pipeline
          OR lp.name IN (SELECT name FROM lead_pipelines WHERE id::text = p_pipeline)
        )
        AND (p_from IS NULL OR COALESCE(l.expected_close_date, l.created_at::date) >= p_from::date)
        AND (p_to IS NULL OR COALESCE(l.expected_close_date, l.created_at::date) <= p_to::date);

      SELECT jsonb_build_object(
        'total_open_deals', COUNT(*),
        'unweighted_pipeline', COALESCE(SUM(lead_value), 0),
        'weighted_forecast', COALESCE(SUM(weighted_value), 0),
        'avg_probability', CASE WHEN COUNT(*) > 0 THEN ROUND(AVG(probability), 1) ELSE 0 END,
        'closing_this_month_count', COUNT(*) FILTER (WHERE date_trunc('month', expected_close_date) = date_trunc('month', CURRENT_DATE)),
        'closing_this_month_value', COALESCE(SUM(weighted_value) FILTER (WHERE date_trunc('month', expected_close_date) = date_trunc('month', CURRENT_DATE)), 0),
        'commit_deals_value', COALESCE(SUM(weighted_value) FILTER (WHERE confidence_category = 'Commit'), 0)
      ) INTO kpis_data
      FROM _forecast_leads;

      SELECT jsonb_agg(sub) INTO monthly_forecast_data FROM (
        SELECT 
          to_char(date_trunc('month', expected_close_date), 'Mon YYYY') as label,
          COALESCE(SUM(lead_value), 0)::numeric as unweighted,
          COALESCE(SUM(weighted_value), 0)::numeric as value,
          COUNT(*)::int as count
        FROM _forecast_leads
        GROUP BY date_trunc('month', expected_close_date)
        ORDER BY date_trunc('month', expected_close_date) ASC
      ) sub;

      SELECT jsonb_agg(sub) INTO confidence_mix_data FROM (
        SELECT 
          confidence_category as label, 
          COALESCE(SUM(weighted_value), 0)::numeric as value,
          COUNT(*)::int as count
        FROM _forecast_leads
        GROUP BY confidence_category
        ORDER BY value DESC
      ) sub;

      SELECT jsonb_agg(to_jsonb(f)) INTO forecast_deals_data FROM (
        SELECT * FROM _forecast_leads
        ORDER BY expected_close_date ASC, weighted_value DESC
      ) f;

      DROP TABLE IF EXISTS pg_temp._forecast_leads;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'monthly_forecast', COALESCE(monthly_forecast_data, '[]'::jsonb),
        'confidence_mix', COALESCE(confidence_mix_data, '[]'::jsonb),
        'deals', COALESCE(forecast_deals_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_forecast(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying) OWNER TO crm_saas_app;

--
-- TOC entry 661 (class 1255 OID 114439)
-- Name: fn_get_report_forecast(timestamp with time zone, timestamp with time zone, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_forecast(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
        SELECT public.fn_get_report_forecast(p_from, p_to, p_pipeline);
      $$;


ALTER FUNCTION public.fn_get_report_forecast(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 813 (class 1255 OID 114440)
-- Name: fn_get_report_inventory(character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_inventory(p_warehouse character varying DEFAULT NULL::character varying, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      valuation_by_warehouse jsonb;
      stock_status_mix jsonb;
      inventory_items jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._inv_stats;
      CREATE TEMP TABLE _inv_stats AS
      SELECT 
        p.id as product_id,
        p.name as product_name,
        p.sku,
        COALESCE(p.price, 0)::numeric as unit_price,
        w.id as warehouse_id,
        COALESCE(w.name, 'Default Warehouse') as warehouse_name,
        COALESCE(pi.in_stock, 0)::int as in_stock,
        COALESCE(pi.allocated, 0)::int as allocated,
        (COALESCE(pi.in_stock, 0) - COALESCE(pi.allocated, 0))::int as available_stock,
        ROUND((COALESCE(pi.in_stock, 0) * COALESCE(p.price, 0)), 2)::numeric as asset_valuation,
        CASE 
          WHEN COALESCE(pi.in_stock, 0) <= 0 THEN 'Out of Stock'
          WHEN COALESCE(pi.in_stock, 0) < 15 THEN 'Low Stock'
          ELSE 'In Stock'
        END as stock_status
      FROM products p
      LEFT JOIN product_inventories pi ON pi.product_id = p.id
      LEFT JOIN warehouses w ON w.id = pi.warehouse_id
      WHERE (
        p_warehouse IS NULL OR p_warehouse = ''
        OR w.id::text = p_warehouse
        OR w.name ILIKE p_warehouse
        OR w.name ILIKE '%' || p_warehouse || '%'
      )
      AND (
        p_search IS NULL OR p_search = ''
        OR p.name ILIKE '%' || p_search || '%'
        OR p.sku ILIKE '%' || p_search || '%'
      );

      SELECT jsonb_build_object(
        'total_skus', COUNT(DISTINCT product_id),
        'total_warehouses', COUNT(DISTINCT warehouse_id) FILTER (WHERE warehouse_id IS NOT NULL),
        'total_inventory_valuation', COALESCE(SUM(asset_valuation), 0),
        'total_stock_units', COALESCE(SUM(in_stock), 0),
        'low_stock_skus', COUNT(*) FILTER (WHERE stock_status = 'Low Stock'),
        'out_of_stock_skus', COUNT(*) FILTER (WHERE stock_status = 'Out of Stock')
      ) INTO kpis_data
      FROM _inv_stats;

      SELECT jsonb_agg(sub) INTO valuation_by_warehouse FROM (
        SELECT 
          warehouse_name as label, 
          COALESCE(SUM(asset_valuation), 0)::numeric as value,
          COALESCE(SUM(in_stock), 0)::int as count
        FROM _inv_stats
        WHERE warehouse_name IS NOT NULL
        GROUP BY warehouse_name
        ORDER BY value DESC
      ) sub;

      SELECT jsonb_agg(sub) INTO stock_status_mix FROM (
        SELECT 
          stock_status as label, 
          COUNT(*)::int as count,
          COUNT(*)::int as value
        FROM _inv_stats
        GROUP BY stock_status
        ORDER BY count DESC
      ) sub;

      SELECT jsonb_agg(to_jsonb(f)) INTO inventory_items FROM (
        SELECT * FROM _inv_stats
        ORDER BY asset_valuation DESC, in_stock DESC
        LIMIT 200
      ) f;

      DROP TABLE IF EXISTS pg_temp._inv_stats;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'valuation_by_warehouse', COALESCE(valuation_by_warehouse, '[]'::jsonb),
        'stock_status_mix', COALESCE(stock_status_mix, '[]'::jsonb),
        'items', COALESCE(inventory_items, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_inventory(p_warehouse character varying, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 684 (class 1255 OID 114441)
-- Name: fn_get_report_inventory(character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_inventory(p_warehouse character varying, p_search character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
        SELECT public.fn_get_report_inventory(p_warehouse, p_search);
      $$;


ALTER FUNCTION public.fn_get_report_inventory(p_warehouse character varying, p_search character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 627 (class 1255 OID 99474)
-- Name: fn_get_report_lead_sources(timestamp with time zone, timestamp with time zone, integer, integer, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner_id integer DEFAULT NULL::integer, p_pipeline_id integer DEFAULT NULL::integer, p_type_id integer DEFAULT NULL::integer, p_outcome character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        sources_data jsonb;
        kpis_data jsonb;
        v_total_leads int;
        v_open_val numeric;
        v_won_val numeric;
        v_lost_val numeric;
        v_won_count int;
        v_lost_count int;
        v_win_rate numeric;
        v_avg_val numeric;
      BEGIN
        WITH filtered AS (
          SELECT v.* FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_type_id IS NULL OR v.lead_type_id = p_type_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        ),
        src_agg AS (
          SELECT 
            source_name,
            COUNT(*) as total_leads,
            COUNT(*) FILTER (WHERE outcome = 'open') as open_leads,
            COUNT(*) FILTER (WHERE outcome = 'won') as won_leads,
            COUNT(*) FILTER (WHERE outcome = 'lost') as lost_leads,
            COALESCE(SUM(lead_value), 0) as total_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0) as open_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0) as won_value,
            CASE 
              WHEN COUNT(*) FILTER (WHERE outcome IN ('won', 'lost')) > 0 
              THEN ROUND(100.0 * COUNT(*) FILTER (WHERE outcome = 'won') / COUNT(*) FILTER (WHERE outcome IN ('won', 'lost')), 1)
              ELSE 0
            END as win_rate,
            CASE 
              WHEN COUNT(*) > 0 THEN ROUND(SUM(lead_value) / COUNT(*), 0)
              ELSE 0 
            END as avg_lead_value
          FROM filtered
          GROUP BY source_name
          ORDER BY total_leads DESC
        )
        SELECT jsonb_agg(to_jsonb(s)) INTO sources_data FROM src_agg s;

        WITH filtered AS (
          SELECT v.* FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_type_id IS NULL OR v.lead_type_id = p_type_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        )
        SELECT 
          COUNT(*),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'lost'), 0),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome = 'lost'),
          COALESCE(AVG(lead_value), 0)
        INTO v_total_leads, v_open_val, v_won_val, v_lost_val, v_won_count, v_lost_count, v_avg_val
        FROM filtered;

        v_win_rate := CASE 
          WHEN (v_won_count + v_lost_count) > 0 THEN ROUND(100.0 * v_won_count / (v_won_count + v_lost_count), 1)
          ELSE 0 
        END;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_leads,
          'open_lead_value', v_open_val,
          'won_lead_value', v_won_val,
          'lost_lead_value', v_lost_val,
          'win_rate', v_win_rate,
          'avg_lead_value', v_avg_val
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'sources', COALESCE(sources_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner_id integer, p_pipeline_id integer, p_type_id integer, p_outcome character varying) OWNER TO crm_saas_app;

--
-- TOC entry 609 (class 1255 OID 99475)
-- Name: fn_get_report_lead_sources(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        sources_data jsonb;
        v_total_leads int;
        v_open_val numeric;
        v_won_val numeric;
        v_lost_val numeric;
        v_won_count int;
        v_closed_count int;
      BEGIN
        WITH filtered AS (
          SELECT v.*
          FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
            AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
            AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
            AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        ),
        grouped AS (
          SELECT 
            COALESCE(source_name, 'Unknown / Not specified') as source_name,
            COUNT(*)::int as total_leads,
            COUNT(*) FILTER (WHERE outcome = 'open')::int as open_leads,
            COUNT(*) FILTER (WHERE outcome = 'won')::int as won_leads,
            COUNT(*) FILTER (WHERE outcome = 'lost')::int as lost_leads,
            COALESCE(SUM(lead_value), 0)::numeric as total_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
            ROUND(100.0 * COUNT(*) FILTER (WHERE outcome = 'won') / NULLIF(COUNT(*) FILTER (WHERE outcome IN ('won','lost')), 0), 1)::numeric as win_rate,
            COALESCE(AVG(lead_value), 0)::numeric as avg_lead_value
          FROM filtered
          GROUP BY COALESCE(source_name, 'Unknown / Not specified')
          ORDER BY total_leads DESC
        )
        SELECT jsonb_agg(to_jsonb(g)) INTO sources_data FROM grouped g;

        SELECT 
          COUNT(*),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'lost'), 0),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome IN ('won','lost'))
        INTO v_total_leads, v_open_val, v_won_val, v_lost_val, v_won_count, v_closed_count
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome);

        kpis_data := jsonb_build_object(
          'total_leads', v_total_leads,
          'open_lead_value', v_open_val,
          'won_lead_value', v_won_val,
          'lost_lead_value', v_lost_val,
          'win_rate', CASE WHEN v_closed_count > 0 THEN ROUND(100.0 * v_won_count / v_closed_count, 1) ELSE 0 END,
          'avg_lead_value', CASE WHEN v_total_leads > 0 THEN (v_open_val + v_won_val + v_lost_val) / v_total_leads ELSE 0 END
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'sources', COALESCE(sources_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying) OWNER TO crm_saas_app;

--
-- TOC entry 559 (class 1255 OID 99476)
-- Name: fn_get_report_lead_sources(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying, p_source character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        sources_data jsonb;
        v_total_leads int;
        v_open_val numeric;
        v_won_val numeric;
        v_lost_val numeric;
        v_won_count int;
        v_closed_count int;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_sources_leads;
        CREATE TEMP TABLE _filtered_sources_leads AS
        SELECT v.*
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (
            p_source IS NULL OR p_source = '' OR 
            v.lead_source_id::text = p_source OR 
            v.source_name ILIKE p_source OR
            (LOWER(p_source) = 'unknown' AND (v.source_name IS NULL OR LOWER(v.source_name) = 'unknown'))
          );

        SELECT jsonb_agg(to_jsonb(g)) INTO sources_data FROM (
          SELECT 
            COALESCE(source_name, 'Unknown / Not specified') as source_name,
            COUNT(*)::int as total_leads,
            COUNT(*) FILTER (WHERE outcome = 'open')::int as open_leads,
            COUNT(*) FILTER (WHERE outcome = 'won')::int as won_leads,
            COUNT(*) FILTER (WHERE outcome = 'lost')::int as lost_leads,
            COALESCE(SUM(lead_value), 0)::numeric as total_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
            ROUND(100.0 * COUNT(*) FILTER (WHERE outcome = 'won') / NULLIF(COUNT(*) FILTER (WHERE outcome IN ('won','lost')), 0), 1)::numeric as win_rate,
            COALESCE(AVG(lead_value), 0)::numeric as avg_lead_value
          FROM pg_temp._filtered_sources_leads
          GROUP BY COALESCE(source_name, 'Unknown / Not specified')
          ORDER BY total_leads DESC
        ) g;

        SELECT 
          COUNT(*),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'lost'), 0),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome IN ('won','lost'))
        INTO v_total_leads, v_open_val, v_won_val, v_lost_val, v_won_count, v_closed_count
        FROM pg_temp._filtered_sources_leads;

        DROP TABLE IF EXISTS pg_temp._filtered_sources_leads;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_leads,
          'open_lead_value', v_open_val,
          'won_lead_value', v_won_val,
          'lost_lead_value', v_lost_val,
          'win_rate', CASE WHEN v_closed_count > 0 THEN ROUND(100.0 * v_won_count / v_closed_count, 1) ELSE 0 END,
          'avg_lead_value', CASE WHEN v_total_leads > 0 THEN (v_open_val + v_won_val + v_lost_val) / v_total_leads ELSE 0 END
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'sources', COALESCE(sources_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying, p_source character varying) OWNER TO crm_saas_app;

--
-- TOC entry 583 (class 1255 OID 99477)
-- Name: fn_get_report_lead_sources(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying, p_source character varying DEFAULT NULL::character varying, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        sources_data jsonb;
        v_total_leads int;
        v_open_val numeric;
        v_won_val numeric;
        v_lost_val numeric;
        v_won_count int;
        v_closed_count int;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_sources_leads;
        CREATE TEMP TABLE _filtered_sources_leads AS
        SELECT v.*
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (
            p_source IS NULL OR p_source = '' OR 
            v.lead_source_id::text = p_source OR 
            v.source_name ILIKE p_source OR
            (LOWER(p_source) = 'unknown' AND (v.source_name IS NULL OR LOWER(v.source_name) = 'unknown'))
          );

        SELECT jsonb_agg(to_jsonb(g)) INTO sources_data FROM (
          SELECT 
            COALESCE(source_name, 'Unknown / Not specified') as source_name,
            COUNT(*)::int as total_leads,
            COUNT(*) FILTER (WHERE outcome = 'open')::int as open_leads,
            COUNT(*) FILTER (WHERE outcome = 'won')::int as won_leads,
            COUNT(*) FILTER (WHERE outcome = 'lost')::int as lost_leads,
            COALESCE(SUM(lead_value), 0)::numeric as total_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
            COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
            ROUND(100.0 * COUNT(*) FILTER (WHERE outcome = 'won') / NULLIF(COUNT(*) FILTER (WHERE outcome IN ('won','lost')), 0), 1)::numeric as win_rate,
            COALESCE(AVG(lead_value), 0)::numeric as avg_lead_value
          FROM pg_temp._filtered_sources_leads
          GROUP BY COALESCE(source_name, 'Unknown / Not specified')
          ORDER BY total_leads DESC
        ) g;

        SELECT 
          COUNT(*),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'lost'), 0),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome IN ('won','lost'))
        INTO v_total_leads, v_open_val, v_won_val, v_lost_val, v_won_count, v_closed_count
        FROM pg_temp._filtered_sources_leads;

        DROP TABLE IF EXISTS pg_temp._filtered_sources_leads;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_leads,
          'open_lead_value', v_open_val,
          'won_lead_value', v_won_val,
          'lost_lead_value', v_lost_val,
          'win_rate', CASE WHEN v_closed_count > 0 THEN ROUND(100.0 * v_won_count / v_closed_count, 1) ELSE 0 END,
          'avg_lead_value', CASE WHEN v_total_leads > 0 THEN (v_open_val + v_won_val + v_lost_val) / v_total_leads ELSE 0 END
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'sources', COALESCE(sources_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_sources(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_type character varying, p_org character varying, p_outcome character varying, p_source character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 846 (class 1255 OID 118238)
-- Name: fn_get_report_lead_summary(date, date, integer, integer, integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_summary(p_from date, p_to date, p_owner_id integer, p_source_id integer, p_type_id integer, p_pipeline_id integer, p_stage_id integer, p_tenant_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        weeks_data jsonb;
        outcome_data jsonb;
        owners_data jsonb;
        lost_data jsonb;
        leads_data jsonb;
        v_total_count int;
        v_open_count int;
        v_won_count int;
        v_lost_count int;
        v_open_val numeric;
        v_avg_val numeric;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_leads;
        CREATE TEMP TABLE _filtered_leads AS
        SELECT v.*,
               (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
               ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
          AND (p_source_id IS NULL OR v.lead_source_id = p_source_id)
          AND (p_type_id IS NULL OR v.lead_type_id = p_type_id)
          AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
          AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id);

        SELECT 
          COUNT(*),
          COUNT(*) FILTER (WHERE outcome = 'open'),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome = 'lost'),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(AVG(lead_value), 0)
        INTO v_total_count, v_open_count, v_won_count, v_lost_count, v_open_val, v_avg_val
        FROM pg_temp._filtered_leads;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_count,
          'open_leads', v_open_count,
          'won_leads', v_won_count,
          'lost_leads', v_lost_count,
          'open_lead_value', v_open_val,
          'avg_lead_value', v_avg_val,
          'open_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_open_count / v_total_count, 1) ELSE 0 END,
          'win_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_won_count / v_total_count, 1) ELSE 0 END
        );

        SELECT jsonb_agg(sub) INTO weeks_data FROM (
          SELECT to_char(created_at, 'DD Mon') as label,
                 to_char(date_trunc('day', created_at), 'YYYY-MM-DD') as week_start,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          GROUP BY 1, 2
          ORDER BY week_start ASC
        ) sub;

        outcome_data := jsonb_build_array(
          jsonb_build_object('label', 'Open', 'count', v_open_count, 'color', '#5b7fd6'),
          jsonb_build_object('label', 'Won', 'count', v_won_count, 'color', '#2a8f6a'),
          jsonb_build_object('label', 'Lost', 'count', v_lost_count, 'color', '#c2453b')
        );

        SELECT jsonb_agg(sub) INTO owners_data FROM (
          SELECT owner_name as label,
                 COALESCE(SUM(lead_value), 0) as value,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'open'
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(sub) INTO lost_data FROM (
          SELECT COALESCE(NULLIF(lost_reason, ''), 'Unspecified') as label,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'lost'
          GROUP BY label
          ORDER BY count DESC
          LIMIT 8
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO leads_data FROM (
          SELECT * FROM pg_temp._filtered_leads
          ORDER BY created_at DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_leads;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'weeks', COALESCE(weeks_data, '[]'::jsonb),
          'outcome_mix', COALESCE(outcome_data, '[]'::jsonb),
          'owner_values', COALESCE(owners_data, '[]'::jsonb),
          'lost_reasons', COALESCE(lost_data, '[]'::jsonb),
          'leads', COALESCE(leads_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_summary(p_from date, p_to date, p_owner_id integer, p_source_id integer, p_type_id integer, p_pipeline_id integer, p_stage_id integer, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 843 (class 1255 OID 99478)
-- Name: fn_get_report_lead_summary(timestamp with time zone, timestamp with time zone, integer, integer, integer, integer, integer, character varying, numeric, numeric, character varying, date, date, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner_id integer DEFAULT NULL::integer, p_source_id integer DEFAULT NULL::integer, p_type_id integer DEFAULT NULL::integer, p_pipeline_id integer DEFAULT NULL::integer, p_stage_id integer DEFAULT NULL::integer, p_outcome character varying DEFAULT NULL::character varying, p_min_value numeric DEFAULT NULL::numeric, p_max_value numeric DEFAULT NULL::numeric, p_search character varying DEFAULT NULL::character varying, p_ec_from date DEFAULT NULL::date, p_ec_to date DEFAULT NULL::date, p_aging character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        weeks_data jsonb;
        outcome_data jsonb;
        owners_data jsonb;
        lost_data jsonb;
        leads_data jsonb;
        v_total_count int;
        v_open_count int;
        v_won_count int;
        v_lost_count int;
        v_open_val numeric;
        v_avg_val numeric;
      BEGIN
        -- Filtered leads CTE
        WITH filtered AS (
          SELECT v.*,
                 (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
                 ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage
          FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_source_id IS NULL OR v.lead_source_id = p_source_id)
            AND (p_type_id IS NULL OR v.lead_type_id = p_type_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
            AND (p_min_value IS NULL OR v.lead_value >= p_min_value)
            AND (p_max_value IS NULL OR v.lead_value <= p_max_value)
            AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR COALESCE(v.person_name, '') ILIKE '%' || p_search || '%')
            AND (p_ec_from IS NULL OR v.expected_close_date >= p_ec_from)
            AND (p_ec_to IS NULL OR v.expected_close_date <= p_ec_to)
            AND (
              p_aging IS NULL OR p_aging = '' OR (
                v.outcome = 'open' AND (
                  (p_aging = '7' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 7) OR
                  (p_aging = '15' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 15) OR
                  (p_aging = '30' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 30) OR
                  (p_aging = 'rotten' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days)
                )
              )
            )
        )
        SELECT 
          COUNT(*),
          COUNT(*) FILTER (WHERE outcome = 'open'),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome = 'lost'),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(AVG(lead_value), 0)
        INTO v_total_count, v_open_count, v_won_count, v_lost_count, v_open_val, v_avg_val
        FROM filtered;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_count,
          'open_leads', v_open_count,
          'won_leads', v_won_count,
          'lost_leads', v_lost_count,
          'open_lead_value', v_open_val,
          'avg_lead_value', v_avg_val,
          'open_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_open_count / v_total_count, 1) ELSE 0 END,
          'win_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_won_count / v_total_count, 1) ELSE 0 END
        );

        -- Weekly leads creation
        WITH filtered AS (
          SELECT created_at FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        )
        SELECT jsonb_agg(sub) INTO weeks_data FROM (
          SELECT to_char(date_trunc('week', created_at), 'DD Mon') as label,
                 to_char(date_trunc('week', created_at), 'YYYY-MM-DD') as week_start,
                 COUNT(*) as count
          FROM filtered
          GROUP BY 1, 2
          ORDER BY week_start ASC
          LIMIT 12
        ) sub;

        -- Outcome mix
        outcome_data := jsonb_build_array(
          jsonb_build_object('label', 'Open', 'count', v_open_count, 'color', '#5b7fd6'),
          jsonb_build_object('label', 'Won', 'count', v_won_count, 'color', '#2a8f6a'),
          jsonb_build_object('label', 'Lost', 'count', v_lost_count, 'color', '#c2453b')
        );

        -- Owner open values
        WITH filtered AS (
          SELECT owner_name, lead_value FROM v_lead_report v
          WHERE outcome = 'open'
            AND (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
        )
        SELECT jsonb_agg(sub) INTO owners_data FROM (
          SELECT owner_name as label,
                 COALESCE(SUM(lead_value), 0) as value,
                 COUNT(*) as count
          FROM filtered
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        -- Lost reasons
        WITH filtered AS (
          SELECT COALESCE(NULLIF(lost_reason, ''), 'Unspecified') as reason FROM v_lead_report v
          WHERE outcome = 'lost'
            AND (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
        )
        SELECT jsonb_agg(sub) INTO lost_data FROM (
          SELECT reason as label, COUNT(*) as count
          FROM filtered
          GROUP BY reason
          ORDER BY count DESC
          LIMIT 8
        ) sub;

        -- Full leads detail rows
        WITH filtered AS (
          SELECT v.*,
                 (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
                 ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage
          FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_source_id IS NULL OR v.lead_source_id = p_source_id)
            AND (p_type_id IS NULL OR v.lead_type_id = p_type_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
            AND (p_min_value IS NULL OR v.lead_value >= p_min_value)
            AND (p_max_value IS NULL OR v.lead_value <= p_max_value)
            AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR COALESCE(v.person_name, '') ILIKE '%' || p_search || '%')
            AND (p_ec_from IS NULL OR v.expected_close_date >= p_ec_from)
            AND (p_ec_to IS NULL OR v.expected_close_date <= p_ec_to)
          ORDER BY v.created_at DESC
          LIMIT 500
        )
        SELECT jsonb_agg(to_jsonb(f)) INTO leads_data FROM filtered f;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'weeks', COALESCE(weeks_data, '[]'::jsonb),
          'outcome_mix', COALESCE(outcome_data, '[]'::jsonb),
          'owner_values', COALESCE(owners_data, '[]'::jsonb),
          'lost_reasons', COALESCE(lost_data, '[]'::jsonb),
          'leads', COALESCE(leads_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone, p_to timestamp with time zone, p_owner_id integer, p_source_id integer, p_type_id integer, p_pipeline_id integer, p_stage_id integer, p_outcome character varying, p_min_value numeric, p_max_value numeric, p_search character varying, p_ec_from date, p_ec_to date, p_aging character varying) OWNER TO crm_saas_app;

--
-- TOC entry 816 (class 1255 OID 99480)
-- Name: fn_get_report_lead_summary(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying, numeric, numeric, character varying, date, date, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_source character varying, p_type character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_min_value numeric, p_max_value numeric, p_search character varying, p_ec_from date, p_ec_to date, p_aging character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        weeks_data jsonb;
        outcome_data jsonb;
        owners_data jsonb;
        lost_data jsonb;
        leads_data jsonb;
        v_total_count int;
        v_open_count int;
        v_won_count int;
        v_lost_count int;
        v_open_val numeric;
        v_avg_val numeric;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_leads;
        CREATE TEMP TABLE _filtered_leads AS
        SELECT v.*,
               (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
               ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (
            p_source IS NULL OR p_source = '' OR 
            v.lead_source_id::text = p_source OR 
            v.source_name ILIKE p_source OR
            (LOWER(p_source) = 'unknown' AND (v.source_name IS NULL OR LOWER(v.source_name) = 'unknown'))
          )
          AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (p_min_value IS NULL OR v.lead_value >= p_min_value)
          AND (p_max_value IS NULL OR v.lead_value <= p_max_value)
          AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR COALESCE(v.person_name, '') ILIKE '%' || p_search || '%')
          AND (p_ec_from IS NULL OR v.expected_close_date >= p_ec_from)
          AND (p_ec_to IS NULL OR v.expected_close_date <= p_ec_to)
          AND (
            p_aging IS NULL OR p_aging = '' OR (
              v.outcome = 'open' AND (
                (p_aging = '7' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 7) OR
                (p_aging = '15' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 15) OR
                (p_aging = '30' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 30) OR
                (p_aging = 'rotten' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days)
              )
            )
          );

        SELECT 
          COUNT(*),
          COUNT(*) FILTER (WHERE outcome = 'open'),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome = 'lost'),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(AVG(lead_value), 0)
        INTO v_total_count, v_open_count, v_won_count, v_lost_count, v_open_val, v_avg_val
        FROM pg_temp._filtered_leads;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_count,
          'open_leads', v_open_count,
          'won_leads', v_won_count,
          'lost_leads', v_lost_count,
          'open_lead_value', v_open_val,
          'avg_lead_value', v_avg_val,
          'open_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_open_count / v_total_count, 1) ELSE 0 END,
          'win_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_won_count / v_total_count, 1) ELSE 0 END
        );

        SELECT jsonb_agg(sub) INTO weeks_data FROM (
          SELECT to_char(date_trunc('week', created_at), 'DD Mon') as label,
                 to_char(date_trunc('week', created_at), 'YYYY-MM-DD') as week_start,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          GROUP BY 1, 2
          ORDER BY week_start ASC
          LIMIT 12
        ) sub;

        outcome_data := jsonb_build_array(
          jsonb_build_object('label', 'Open', 'count', v_open_count, 'color', '#5b7fd6'),
          jsonb_build_object('label', 'Won', 'count', v_won_count, 'color', '#2a8f6a'),
          jsonb_build_object('label', 'Lost', 'count', v_lost_count, 'color', '#c2453b')
        );

        SELECT jsonb_agg(sub) INTO owners_data FROM (
          SELECT owner_name as label,
                 COALESCE(SUM(lead_value), 0) as value,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'open'
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(sub) INTO lost_data FROM (
          SELECT COALESCE(NULLIF(lost_reason, ''), 'Unspecified') as label,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'lost'
          GROUP BY label
          ORDER BY count DESC
          LIMIT 8
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO leads_data FROM (
          SELECT * FROM pg_temp._filtered_leads
          ORDER BY created_at DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_leads;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'weeks', COALESCE(weeks_data, '[]'::jsonb),
          'outcome_mix', COALESCE(outcome_data, '[]'::jsonb),
          'owner_values', COALESCE(owners_data, '[]'::jsonb),
          'lost_reasons', COALESCE(lost_data, '[]'::jsonb),
          'leads', COALESCE(leads_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_source character varying, p_type character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_min_value numeric, p_max_value numeric, p_search character varying, p_ec_from date, p_ec_to date, p_aging character varying) OWNER TO crm_saas_app;

--
-- TOC entry 615 (class 1255 OID 99482)
-- Name: fn_get_report_lead_summary(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying, numeric, numeric, character varying, date, date, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_source character varying, p_type character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_min_value numeric, p_max_value numeric, p_search character varying, p_ec_from date, p_ec_to date, p_aging character varying, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        weeks_data jsonb;
        outcome_data jsonb;
        owners_data jsonb;
        lost_data jsonb;
        leads_data jsonb;
        v_total_count int;
        v_open_count int;
        v_won_count int;
        v_lost_count int;
        v_open_val numeric;
        v_avg_val numeric;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_leads;
        CREATE TEMP TABLE _filtered_leads AS
        SELECT v.*,
               (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
               ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (
            p_source IS NULL OR p_source = '' OR 
            v.lead_source_id::text = p_source OR 
            v.source_name ILIKE p_source OR
            (LOWER(p_source) = 'unknown' AND (v.source_name IS NULL OR LOWER(v.source_name) = 'unknown'))
          )
          AND (p_type IS NULL OR p_type = '' OR v.lead_type_id::text = p_type OR v.type_name ILIKE p_type)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (p_min_value IS NULL OR v.lead_value >= p_min_value)
          AND (p_max_value IS NULL OR v.lead_value <= p_max_value)
          AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR COALESCE(v.person_name, '') ILIKE '%' || p_search || '%')
          AND (p_ec_from IS NULL OR v.expected_close_date >= p_ec_from)
          AND (p_ec_to IS NULL OR v.expected_close_date <= p_ec_to)
          AND (
            p_aging IS NULL OR p_aging = '' OR (
              v.outcome = 'open' AND (
                (p_aging = '7' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 7) OR
                (p_aging = '15' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 15) OR
                (p_aging = '30' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 30) OR
                (p_aging = 'rotten' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days)
              )
            )
          );

        SELECT 
          COUNT(*),
          COUNT(*) FILTER (WHERE outcome = 'open'),
          COUNT(*) FILTER (WHERE outcome = 'won'),
          COUNT(*) FILTER (WHERE outcome = 'lost'),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(AVG(lead_value), 0)
        INTO v_total_count, v_open_count, v_won_count, v_lost_count, v_open_val, v_avg_val
        FROM pg_temp._filtered_leads;

        kpis_data := jsonb_build_object(
          'total_leads', v_total_count,
          'open_leads', v_open_count,
          'won_leads', v_won_count,
          'lost_leads', v_lost_count,
          'open_lead_value', v_open_val,
          'avg_lead_value', v_avg_val,
          'open_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_open_count / v_total_count, 1) ELSE 0 END,
          'win_percentage', CASE WHEN v_total_count > 0 THEN ROUND(100.0 * v_won_count / v_total_count, 1) ELSE 0 END
        );

        -- Always group by actual created date so the timeline graph shows the exact lead creation dates (e.g. 27 Oct)
        SELECT jsonb_agg(sub) INTO weeks_data FROM (
          SELECT to_char(created_at, 'DD Mon') as label,
                 to_char(date_trunc('day', created_at), 'YYYY-MM-DD') as week_start,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          GROUP BY 1, 2
          ORDER BY week_start ASC
        ) sub;

        outcome_data := jsonb_build_array(
          jsonb_build_object('label', 'Open', 'count', v_open_count, 'color', '#5b7fd6'),
          jsonb_build_object('label', 'Won', 'count', v_won_count, 'color', '#2a8f6a'),
          jsonb_build_object('label', 'Lost', 'count', v_lost_count, 'color', '#c2453b')
        );

        SELECT jsonb_agg(sub) INTO owners_data FROM (
          SELECT owner_name as label,
                 COALESCE(SUM(lead_value), 0) as value,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'open'
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(sub) INTO lost_data FROM (
          SELECT COALESCE(NULLIF(lost_reason, ''), 'Unspecified') as label,
                 COUNT(*) as count
          FROM pg_temp._filtered_leads
          WHERE outcome = 'lost'
          GROUP BY label
          ORDER BY count DESC
          LIMIT 8
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO leads_data FROM (
          SELECT * FROM pg_temp._filtered_leads
          ORDER BY created_at DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_leads;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'weeks', COALESCE(weeks_data, '[]'::jsonb),
          'outcome_mix', COALESCE(outcome_data, '[]'::jsonb),
          'owner_values', COALESCE(owners_data, '[]'::jsonb),
          'lost_reasons', COALESCE(lost_data, '[]'::jsonb),
          'leads', COALESCE(leads_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_lead_summary(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_source character varying, p_type character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_min_value numeric, p_max_value numeric, p_search character varying, p_ec_from date, p_ec_to date, p_aging character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 761 (class 1255 OID 114442)
-- Name: fn_get_report_marketing(timestamp with time zone, timestamp with time zone); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_marketing(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        submissions_mix_data jsonb;
        submissions_over_time jsonb;
        forms_data jsonb;
        campaigns_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._form_stats;
        CREATE TEMP TABLE _form_stats AS
        SELECT 
          wf.id as form_id,
          wf.form_id as slug,
          wf.title as form_title,
          wf.create_lead,
          COALESCE(lp.name, 'Default') as pipeline_name,
          COUNT(s.id)::int as submission_count,
          MAX(s.created_at) as last_submission_at
        FROM web_forms wf
        LEFT JOIN lead_pipelines lp ON lp.id = wf.lead_pipeline_id
        LEFT JOIN web_form_submissions s ON s.web_form_id = wf.id 
          AND (p_from IS NULL OR s.created_at >= p_from)
          AND (p_to IS NULL OR s.created_at <= p_to + interval '1 day')
        GROUP BY wf.id, wf.form_id, wf.title, wf.create_lead, lp.name;

        SELECT jsonb_build_object(
          'total_submissions', (SELECT COUNT(*)::int FROM web_form_submissions s WHERE (p_from IS NULL OR s.created_at >= p_from) AND (p_to IS NULL OR s.created_at <= p_to + interval '1 day')),
          'active_forms_count', (SELECT COUNT(*)::int FROM web_forms),
          'total_campaigns_count', (SELECT COUNT(*)::int FROM marketing_campaigns),
          'total_events_count', (SELECT COUNT(*)::int FROM marketing_events),
          'top_form_name', (SELECT form_title FROM _form_stats ORDER BY submission_count DESC LIMIT 1)
        ) INTO kpis_data;

        SELECT jsonb_agg(sub) INTO submissions_mix_data FROM (
          SELECT form_title as label, submission_count as value, submission_count as count
          FROM _form_stats
          WHERE submission_count > 0
          ORDER BY submission_count DESC
        ) sub;

        WITH weeks_series AS (
          SELECT generate_series(
            date_trunc('week', COALESCE(p_from, CURRENT_DATE - interval '4 weeks')),
            date_trunc('week', COALESCE(p_to, CURRENT_DATE)),
            '1 week'::interval
          )::date as w
        ),
        counts_cte AS (
          SELECT ws.w, to_char(ws.w, 'DD Mon') as label, COUNT(s.id)::int as count
          FROM weeks_series ws
          LEFT JOIN web_form_submissions s ON date_trunc('week', s.created_at)::date = ws.w
          GROUP BY ws.w
          ORDER BY ws.w ASC
        )
        SELECT jsonb_agg(jsonb_build_object('label', c.label, 'value', c.count, 'count', c.count)) INTO submissions_over_time
        FROM counts_cte c;

        SELECT jsonb_agg(to_jsonb(f)) INTO forms_data FROM (
          SELECT * FROM _form_stats ORDER BY submission_count DESC
        ) f;

        SELECT jsonb_agg(jsonb_build_object(
          'id', mc.id,
          'name', mc.name,
          'subject', mc.subject,
          'status', mc.status,
          'type', mc.type,
          'event_name', me.name,
          'created_at', mc.created_at
        )) INTO campaigns_data
        FROM marketing_campaigns mc
        LEFT JOIN marketing_events me ON me.id = mc.marketing_event_id;

        DROP TABLE IF EXISTS pg_temp._form_stats;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'submissions_by_form', COALESCE(submissions_mix_data, '[]'::jsonb),
          'submissions_trend', COALESCE(submissions_over_time, '[]'::jsonb),
          'forms', COALESCE(forms_data, '[]'::jsonb),
          'campaigns', COALESCE(campaigns_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_marketing(p_from timestamp with time zone, p_to timestamp with time zone) OWNER TO crm_saas_app;

--
-- TOC entry 720 (class 1255 OID 114443)
-- Name: fn_get_report_marketing(timestamp with time zone, timestamp with time zone, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_marketing(p_from timestamp with time zone, p_to timestamp with time zone, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
        SELECT public.fn_get_report_marketing(p_from, p_to);
      $$;


ALTER FUNCTION public.fn_get_report_marketing(p_from timestamp with time zone, p_to timestamp with time zone, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 722 (class 1255 OID 99484)
-- Name: fn_get_report_overview(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_overview() RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        total_open_value numeric;
        open_leads_count int;
        top_source record;
        top_product record;
        overdue_acts_count int;
        expiring_quotes_count int;
        weighted_pipeline_val numeric;
      BEGIN
        SELECT COALESCE(SUM(lead_value), 0), COUNT(*)
        INTO total_open_value, open_leads_count
        FROM v_lead_report WHERE outcome = 'open';

        SELECT source_name, COUNT(*) as count
        INTO top_source
        FROM v_lead_report
        GROUP BY source_name
        ORDER BY count DESC
        LIMIT 1;

        SELECT p.name as product_name, COALESCE(SUM(lp.amount), SUM(lp.quantity * lp.price), 0) as total_val
        INTO top_product
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        GROUP BY p.name
        ORDER BY total_val DESC
        LIMIT 1;

        SELECT COUNT(*)
        INTO overdue_acts_count
        FROM activities
        WHERE NOT is_done AND schedule_to < now();

        SELECT COUNT(*)
        INTO expiring_quotes_count
        FROM quotes
        WHERE (quote_status IN ('draft', 'sent') OR quote_status IS NULL)
          AND expired_at >= now()
          AND expired_at <= now() + interval '7 days';

        SELECT COALESCE(SUM(lead_value * stage_probability / 100.0), 0)
        INTO weighted_pipeline_val
        FROM v_lead_report WHERE outcome = 'open';

        result := jsonb_build_object(
          'open_leads_value', total_open_value,
          'open_leads_count', open_leads_count,
          'top_source_name', COALESCE(top_source.source_name, 'None'),
          'top_source_count', COALESCE(top_source.count, 0),
          'top_product_name', COALESCE(top_product.product_name, 'None'),
          'top_product_value', COALESCE(top_product.total_val, 0),
          'overdue_activities_count', overdue_acts_count,
          'expiring_quotes_count', expiring_quotes_count,
          'weighted_pipeline_value', weighted_pipeline_val
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_overview() OWNER TO crm_saas_app;

--
-- TOC entry 778 (class 1255 OID 99485)
-- Name: fn_get_report_overview(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_overview(p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        total_open_value numeric;
        open_leads_count int;
        top_source record;
        top_product record;
        overdue_acts_count int;
        expiring_quotes_count int;
        weighted_pipeline_val numeric;
      BEGIN
        SELECT COALESCE(SUM(lead_value), 0), COUNT(*)
        INTO total_open_value, open_leads_count
        FROM v_lead_report 
        WHERE outcome = 'open' AND (p_tenant_id IS NULL OR tenant_id = p_tenant_id);

        SELECT source_name, COUNT(*) as count
        INTO top_source
        FROM v_lead_report
        WHERE (p_tenant_id IS NULL OR tenant_id = p_tenant_id)
        GROUP BY source_name
        ORDER BY count DESC
        LIMIT 1;

        SELECT p.name as product_name, COALESCE(SUM(lp.amount), SUM(lp.quantity * lp.price), 0) as total_val
        INTO top_product
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        WHERE (p_tenant_id IS NULL OR lp.tenant_id = p_tenant_id)
        GROUP BY p.name
        ORDER BY total_val DESC
        LIMIT 1;

        SELECT COUNT(*)
        INTO overdue_acts_count
        FROM activities
        WHERE NOT is_done AND schedule_to < now()
          AND (p_tenant_id IS NULL OR tenant_id = p_tenant_id);

        SELECT COUNT(*)
        INTO expiring_quotes_count
        FROM quotes
        WHERE (quote_status IN ('draft', 'sent') OR quote_status IS NULL)
          AND expired_at >= now()
          AND expired_at <= now() + interval '7 days'
          AND (p_tenant_id IS NULL OR tenant_id = p_tenant_id);

        SELECT COALESCE(SUM(lead_value * stage_probability / 100.0), 0)
        INTO weighted_pipeline_val
        FROM v_lead_report 
        WHERE outcome = 'open' AND (p_tenant_id IS NULL OR tenant_id = p_tenant_id);

        result := jsonb_build_object(
          'open_leads_value', total_open_value,
          'open_leads_count', open_leads_count,
          'top_source_name', COALESCE(top_source.source_name, 'None'),
          'top_source_count', COALESCE(top_source.count, 0),
          'top_product_name', COALESCE(top_product.product_name, 'None'),
          'top_product_value', COALESCE(top_product.total_val, 0),
          'overdue_activities_count', overdue_acts_count,
          'expiring_quotes_count', expiring_quotes_count,
          'weighted_pipeline_value', weighted_pipeline_val
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_overview(p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 649 (class 1255 OID 99486)
-- Name: fn_get_report_pipeline(timestamp with time zone, timestamp with time zone, integer, integer, integer, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_pipeline_id integer DEFAULT NULL::integer, p_stage_id integer DEFAULT NULL::integer, p_owner_id integer DEFAULT NULL::integer, p_outcome character varying DEFAULT NULL::character varying, p_aging character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        stages_data jsonb;
        attention_data jsonb;
        kpis_data jsonb;
        v_open_val numeric;
        v_open_count int;
        v_weighted_val numeric;
        v_month_count int;
        v_month_val numeric;
        v_overdue_count int;
        v_overdue_val numeric;
        v_rotten_count int;
      BEGIN
        WITH filtered AS (
          SELECT v.*,
                 ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage,
                 (v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue
          FROM v_lead_report v
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        )
        SELECT 
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          COUNT(*) FILTER (WHERE outcome = 'open'),
          COALESCE(SUM(lead_value * stage_probability / 100.0) FILTER (WHERE outcome = 'open'), 0),
          COUNT(*) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'), 0),
          COUNT(*) FILTER (WHERE outcome = 'open' AND is_overdue),
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open' AND is_overdue), 0),
          COUNT(*) FILTER (WHERE outcome = 'open' AND days_in_stage > rotten_days)
        INTO v_open_val, v_open_count, v_weighted_val, v_month_count, v_month_val, v_overdue_count, v_overdue_val, v_rotten_count
        FROM filtered;

        kpis_data := jsonb_build_object(
          'open_pipeline_value', v_open_val,
          'open_leads_count', v_open_count,
          'weighted_pipeline_value', v_weighted_val,
          'closing_this_month_count', v_month_count,
          'closing_this_month_value', v_month_val,
          'overdue_leads_count', v_overdue_count,
          'overdue_leads_value', v_overdue_val,
          'rotten_stuck_count', v_rotten_count
        );

        -- Stages breakdown
        WITH stg_rows AS (
          SELECT 
            lp.name as pipeline_name,
            s.id as stage_id,
            s.name as stage_name,
            s.sort_order,
            COALESCE(s.probability, 0) as probability,
            s.code as stage_code,
            COUNT(v.id) as leads_count,
            COALESCE(SUM(v.lead_value), 0) as stage_value,
            COALESCE(SUM(v.lead_value * COALESCE(s.probability, 0) / 100.0), 0) as weighted_value,
            COALESCE(AVG(ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0)), 0) as avg_days_in_stage,
            COUNT(v.id) FILTER (WHERE v.expected_close_date < CURRENT_DATE AND v.outcome = 'open') as overdue_count,
            lp.rotten_days
          FROM lead_pipeline_stages s
          JOIN lead_pipelines lp ON lp.id = s.lead_pipeline_id
          LEFT JOIN v_lead_report v ON v.lead_pipeline_stage_id = s.id
            AND (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
          WHERE (p_pipeline_id IS NULL OR lp.id = p_pipeline_id)
            AND (p_stage_id IS NULL OR s.id = p_stage_id)
          GROUP BY lp.name, s.id, s.name, s.sort_order, s.probability, s.code, lp.rotten_days
          ORDER BY lp.name, s.sort_order
        )
        SELECT jsonb_agg(to_jsonb(r)) INTO stages_data FROM stg_rows r;

        -- Attention leads
        WITH att_cte AS (
          SELECT v.id,
                 v.title,
                 v.owner_name,
                 v.stage_name,
                 v.lead_value,
                 v.expected_close_date,
                 ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage,
                 (v.expected_close_date < CURRENT_DATE) as is_overdue,
                 (EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days) as is_stuck
          FROM v_lead_report v
          WHERE v.outcome = 'open'
            AND ((v.expected_close_date < CURRENT_DATE) OR (EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days))
            AND (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          ORDER BY days_in_stage DESC
          LIMIT 50
        )
        SELECT jsonb_agg(to_jsonb(a)) INTO attention_data FROM att_cte a;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'stages', COALESCE(stages_data, '[]'::jsonb),
          'attention_leads', COALESCE(attention_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline_id integer, p_stage_id integer, p_owner_id integer, p_outcome character varying, p_aging character varying) OWNER TO crm_saas_app;

--
-- TOC entry 774 (class 1255 OID 99487)
-- Name: fn_get_report_pipeline(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_stage character varying, p_owner character varying, p_outcome character varying, p_aging character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        stages_data jsonb;
        attention_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_pipeline_leads;
        CREATE TEMP TABLE _filtered_pipeline_leads AS
        SELECT v.*,
               (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
               ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage,
               (v.outcome = 'open' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days) as is_stuck
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (
            p_aging IS NULL OR p_aging = '' OR (
              v.outcome = 'open' AND (
                (p_aging = '7' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 7) OR
                (p_aging = '15' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 15) OR
                (p_aging = '30' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 30) OR
                (p_aging = 'rotten' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days)
              )
            )
          );

        SELECT jsonb_build_object(
          'open_pipeline_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          'open_leads_count', COUNT(*) FILTER (WHERE outcome = 'open'),
          'weighted_pipeline_value', COALESCE(SUM(lead_value * stage_probability / 100.0) FILTER (WHERE outcome = 'open'), 0),
          'closing_this_month_count', COUNT(*) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'),
          'closing_this_month_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'), 0),
          'overdue_leads_count', COUNT(*) FILTER (WHERE is_overdue),
          'overdue_leads_value', COALESCE(SUM(lead_value) FILTER (WHERE is_overdue), 0),
          'rotten_stuck_count', COUNT(*) FILTER (WHERE is_stuck)
        ) INTO kpis_data
        FROM pg_temp._filtered_pipeline_leads;

        SELECT jsonb_agg(to_jsonb(ss)) INTO stages_data FROM (
          SELECT 
            p.name as pipeline_name,
            s.id as stage_id,
            s.name as stage_name,
            s.sort_order,
            s.probability,
            s.code as stage_code,
            COUNT(v.id)::int as leads_count,
            COALESCE(SUM(v.lead_value), 0)::numeric as stage_value,
            COALESCE(SUM(v.lead_value * s.probability / 100.0), 0)::numeric as weighted_value,
            COALESCE(AVG(v.days_in_stage) FILTER (WHERE v.outcome = 'open'), 0)::numeric as avg_days_in_stage,
            COUNT(*) FILTER (WHERE v.is_overdue)::int as overdue_count,
            COALESCE(p.rotten_days, 30) as rotten_days
          FROM lead_pipeline_stages s
          JOIN lead_pipelines p ON p.id = s.lead_pipeline_id
          LEFT JOIN pg_temp._filtered_pipeline_leads v ON v.lead_pipeline_stage_id = s.id
          WHERE (p_pipeline IS NULL OR p_pipeline = '' OR p.id::text = p_pipeline OR p.name ILIKE p_pipeline)
            AND (p_stage IS NULL OR p_stage = '' OR s.id::text = p_stage OR s.name ILIKE p_stage)
          GROUP BY p.name, s.id, s.name, s.sort_order, s.probability, s.code, p.rotten_days
          ORDER BY s.sort_order ASC
        ) ss;

        SELECT jsonb_agg(to_jsonb(a)) INTO attention_data FROM (
          SELECT 
            id,
            title,
            owner_name,
            stage_name,
            lead_value,
            expected_close_date,
            days_in_stage::int,
            is_overdue,
            is_stuck
          FROM pg_temp._filtered_pipeline_leads
          WHERE outcome = 'open' AND (is_overdue OR is_stuck)
          ORDER BY days_in_stage DESC
          LIMIT 50
        ) a;

        DROP TABLE IF EXISTS pg_temp._filtered_pipeline_leads;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'stages', COALESCE(stages_data, '[]'::jsonb),
          'attention_leads', COALESCE(attention_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_stage character varying, p_owner character varying, p_outcome character varying, p_aging character varying) OWNER TO crm_saas_app;

--
-- TOC entry 590 (class 1255 OID 99488)
-- Name: fn_get_report_pipeline(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_stage character varying, p_owner character varying, p_outcome character varying, p_aging character varying, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        stages_data jsonb;
        attention_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_pipeline_leads;
        CREATE TEMP TABLE _filtered_pipeline_leads AS
        SELECT v.*,
               (v.outcome = 'open' AND v.expected_close_date IS NOT NULL AND v.expected_close_date < CURRENT_DATE) as is_overdue,
               ROUND(EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0) as days_in_stage,
               (v.outcome = 'open' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days) as is_stuck
        FROM v_lead_report v
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (
            p_aging IS NULL OR p_aging = '' OR (
              v.outcome = 'open' AND (
                (p_aging = '7' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 7) OR
                (p_aging = '15' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 15) OR
                (p_aging = '30' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > 30) OR
                (p_aging = 'rotten' AND EXTRACT(EPOCH FROM (now() - v.updated_at)) / 86400.0 > v.rotten_days)
              )
            )
          );

        SELECT jsonb_build_object(
          'open_pipeline_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open'), 0),
          'open_leads_count', COUNT(*) FILTER (WHERE outcome = 'open'),
          'weighted_pipeline_value', COALESCE(SUM(lead_value * stage_probability / 100.0) FILTER (WHERE outcome = 'open'), 0),
          'closing_this_month_count', COUNT(*) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'),
          'closing_this_month_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'open' AND expected_close_date >= date_trunc('month', CURRENT_DATE) AND expected_close_date < date_trunc('month', CURRENT_DATE) + interval '1 month'), 0),
          'overdue_leads_count', COUNT(*) FILTER (WHERE is_overdue),
          'overdue_leads_value', COALESCE(SUM(lead_value) FILTER (WHERE is_overdue), 0),
          'rotten_stuck_count', COUNT(*) FILTER (WHERE is_stuck)
        ) INTO kpis_data
        FROM pg_temp._filtered_pipeline_leads;

        SELECT jsonb_agg(to_jsonb(ss)) INTO stages_data FROM (
          SELECT 
            p.name as pipeline_name,
            s.id as stage_id,
            s.name as stage_name,
            s.sort_order,
            s.probability,
            s.code as stage_code,
            COUNT(v.id)::int as leads_count,
            COALESCE(SUM(v.lead_value), 0)::numeric as stage_value,
            COALESCE(SUM(v.lead_value * s.probability / 100.0), 0)::numeric as weighted_value,
            COALESCE(AVG(v.days_in_stage) FILTER (WHERE v.outcome = 'open'), 0)::numeric as avg_days_in_stage,
            COUNT(*) FILTER (WHERE v.is_overdue)::int as overdue_count,
            COALESCE(p.rotten_days, 30) as rotten_days
          FROM lead_pipeline_stages s
          JOIN lead_pipelines p ON p.id = s.lead_pipeline_id
          LEFT JOIN pg_temp._filtered_pipeline_leads v ON v.lead_pipeline_stage_id = s.id
          WHERE (p_tenant_id IS NULL OR p.tenant_id = p_tenant_id)
            AND (p_pipeline IS NULL OR p_pipeline = '' OR p.id::text = p_pipeline OR p.name ILIKE p_pipeline)
            AND (p_stage IS NULL OR p_stage = '' OR s.id::text = p_stage OR s.name ILIKE p_stage)
          GROUP BY p.name, s.id, s.name, s.sort_order, s.probability, s.code, p.rotten_days
          ORDER BY s.sort_order ASC
        ) ss;

        SELECT jsonb_agg(to_jsonb(a)) INTO attention_data FROM (
          SELECT 
            id,
            title,
            owner_name,
            stage_name,
            lead_value,
            expected_close_date,
            days_in_stage::int,
            is_overdue,
            is_stuck
          FROM pg_temp._filtered_pipeline_leads
          WHERE outcome = 'open' AND (is_overdue OR is_stuck)
          ORDER BY days_in_stage DESC
          LIMIT 50
        ) a;

        DROP TABLE IF EXISTS pg_temp._filtered_pipeline_leads;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'stages', COALESCE(stages_data, '[]'::jsonb),
          'attention_leads', COALESCE(attention_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_pipeline(p_from timestamp with time zone, p_to timestamp with time zone, p_pipeline character varying, p_stage character varying, p_owner character varying, p_outcome character varying, p_aging character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 804 (class 1255 OID 99489)
-- Name: fn_get_report_product_lines(timestamp with time zone, timestamp with time zone, integer, integer, integer, integer, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_product_id integer DEFAULT NULL::integer, p_owner_id integer DEFAULT NULL::integer, p_warehouse_id integer DEFAULT NULL::integer, p_pipeline_id integer DEFAULT NULL::integer, p_stage_id integer DEFAULT NULL::integer, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        lines_data jsonb;
        kpis_data jsonb;
        v_total_lines int;
        v_total_qty int;
        v_total_amount numeric;
        v_distinct_products int;
        v_distinct_leads int;
      BEGIN
        WITH lines_cte AS (
          SELECT 
            lp.id,
            lp.lead_id,
            v.title as lead_title,
            p.id as product_id,
            p.name as product_name,
            p.sku,
            lp.quantity,
            lp.price as unit_price,
            COALESCE(lp.amount, lp.quantity * lp.price) as amount,
            (lp.amount IS NULL) as is_calculated,
            v.pipeline_name,
            v.stage_name,
            v.outcome,
            v.owner_name,
            COALESCE(v.organization_name, '—') as organization_name,
            COALESCE(w.name, 'Default Warehouse') as warehouse_name,
            v.created_at as lead_created_at
          FROM lead_products lp
          JOIN v_lead_report v ON v.id = lp.lead_id
          JOIN products p ON p.id = lp.product_id
          LEFT JOIN warehouses w ON w.id = lp.warehouse_id
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_product_id IS NULL OR p.id = p_product_id)
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_warehouse_id IS NULL OR lp.warehouse_id = p_warehouse_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%' OR p.sku ILIKE '%' || p_search || '%')
          ORDER BY amount DESC
          LIMIT 1000
        )
        SELECT 
          COUNT(*),
          COALESCE(SUM(quantity), 0),
          COALESCE(SUM(amount), 0),
          COUNT(DISTINCT product_id),
          COUNT(DISTINCT lead_id),
          COALESCE(jsonb_agg(to_jsonb(lines_cte)), '[]'::jsonb)
        INTO v_total_lines, v_total_qty, v_total_amount, v_distinct_products, v_distinct_leads, lines_data
        FROM lines_cte;

        kpis_data := jsonb_build_object(
          'total_lines', v_total_lines,
          'total_quantity', v_total_qty,
          'total_amount', v_total_amount,
          'distinct_products', v_distinct_products,
          'distinct_leads', v_distinct_leads
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'lines', COALESCE(lines_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product_id integer, p_owner_id integer, p_warehouse_id integer, p_pipeline_id integer, p_stage_id integer, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 797 (class 1255 OID 99490)
-- Name: fn_get_report_product_lines(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        lines_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_product_lines;
        CREATE TEMP TABLE _filtered_product_lines AS
        SELECT 
          lp.id,
          lp.lead_id,
          v.title as lead_title,
          lp.product_id,
          p.name as product_name,
          COALESCE(p.sku, '') as sku,
          lp.quantity,
          COALESCE(lp.price, p.price, 0) as unit_price,
          COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) as amount,
          (lp.amount IS NULL) as is_calculated,
          v.pipeline_name,
          v.stage_name,
          v.outcome,
          v.owner_name,
          COALESCE(v.organization_name, '—') as organization_name,
          COALESCE(w.name, '—') as warehouse_name,
          v.created_at as lead_created_at
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        JOIN v_lead_report v ON v.id = lp.lead_id
        LEFT JOIN warehouses w ON w.id = lp.warehouse_id
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_product IS NULL OR p_product = '' OR lp.product_id::text = p_product OR p.name ILIKE p_product)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_warehouse IS NULL OR p_warehouse = '' OR lp.warehouse_id::text = p_warehouse OR w.name ILIKE p_warehouse)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%');

        SELECT 
          jsonb_build_object(
            'total_lines', COUNT(*),
            'total_quantity', COALESCE(SUM(quantity), 0),
            'total_amount', COALESCE(SUM(amount), 0),
            'distinct_products', COUNT(DISTINCT product_id),
            'distinct_leads', COUNT(DISTINCT lead_id)
          )
        INTO kpis_data
        FROM pg_temp._filtered_product_lines;

        SELECT jsonb_agg(to_jsonb(l)) INTO lines_data
        FROM (
          SELECT * FROM pg_temp._filtered_product_lines
          ORDER BY amount DESC
          LIMIT 500
        ) l;

        DROP TABLE IF EXISTS pg_temp._filtered_product_lines;

        result := jsonb_build_object(
          'kpis', COALESCE(kpis_data, jsonb_build_object(
            'total_lines', 0, 'total_quantity', 0, 'total_amount', 0, 'distinct_products', 0, 'distinct_leads', 0
          )),
          'lines', COALESCE(lines_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 759 (class 1255 OID 114444)
-- Name: fn_get_report_product_lines(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
  SELECT public.fn_get_report_product_lines(
    p_from, p_to, p_product, p_owner, p_warehouse, p_pipeline, p_stage, p_search
  );
$$;


ALTER FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 752 (class 1255 OID 394316)
-- Name: fn_get_report_product_lines(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying, p_type character varying DEFAULT NULL::character varying, p_tenant_id integer DEFAULT NULL::integer, p_organization character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        lines_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_product_lines;
        CREATE TEMP TABLE _filtered_product_lines AS
        SELECT 
          lp.id,
          lp.lead_id,
          v.title as lead_title,
          lp.product_id,
          p.name as product_name,
          COALESCE(p.sku, '') as sku,
          COALESCE(p.type, 'Product') as product_type,
          lp.quantity,
          COALESCE(lp.price, p.price, 0) as unit_price,
          COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) as amount,
          (lp.amount IS NULL) as is_calculated,
          v.pipeline_name,
          v.stage_name,
          v.outcome,
          v.owner_name,
          v.organization_id,
          COALESCE(v.organization_name, '—') as organization_name,
          COALESCE(w.name, '—') as warehouse_name,
          v.created_at as lead_created_at,
          COALESCE(lp.is_recurring, false) as is_recurring,
          lp.billing_cycle,
          lp.contract_duration,
          lp.contract_start_date,
          lp.contract_end_date
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        JOIN v_lead_report v ON v.id = lp.lead_id
        LEFT JOIN warehouses w ON w.id = lp.warehouse_id
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_organization IS NULL OR p_organization = '' OR v.organization_id::text = p_organization OR v.organization_name ILIKE p_organization)
          AND (p_product IS NULL OR p_product = '' OR lp.product_id::text = p_product OR p.name ILIKE p_product)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_warehouse IS NULL OR p_warehouse = '' OR lp.warehouse_id::text = p_warehouse OR w.name ILIKE p_warehouse)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_search IS NULL OR p_search = '' OR v.title ILIKE '%' || p_search || '%' OR p.name ILIKE '%' || p_search || '%')
          AND (p_type IS NULL OR p_type = '' OR p.type ILIKE p_type);

        SELECT 
          jsonb_build_object(
            'total_lines', COUNT(*),
            'total_quantity', COALESCE(SUM(quantity), 0),
            'total_amount', COALESCE(SUM(amount), 0),
            'distinct_products', COUNT(DISTINCT product_id),
            'distinct_leads', COUNT(DISTINCT lead_id)
          )
        INTO kpis_data
        FROM pg_temp._filtered_product_lines;

        SELECT jsonb_agg(to_jsonb(l)) INTO lines_data
        FROM (
          SELECT * FROM pg_temp._filtered_product_lines
          ORDER BY amount DESC
          LIMIT 500
        ) l;

        DROP TABLE IF EXISTS pg_temp._filtered_product_lines;

        result := jsonb_build_object(
          'kpis', COALESCE(kpis_data, jsonb_build_object(
            'total_lines', 0, 'total_quantity', 0, 'total_amount', 0, 'distinct_products', 0, 'distinct_leads', 0
          )),
          'lines', COALESCE(lines_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_product_lines(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_warehouse character varying, p_pipeline character varying, p_stage character varying, p_search character varying, p_type character varying, p_tenant_id integer, p_organization character varying) OWNER TO crm_saas_app;

--
-- TOC entry 809 (class 1255 OID 114446)
-- Name: fn_get_report_product_service_mix(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_service_mix(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner character varying DEFAULT NULL::character varying, p_pipeline character varying DEFAULT NULL::character varying, p_outcome character varying DEFAULT NULL::character varying, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      offering_outcome_data jsonb;
      share_donut_data jsonb;
      top_services_data jsonb;
      deal_types_data jsonb;
      items_breakdown_data jsonb;
      insights_data jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._mix_lines;
      CREATE TEMP TABLE _mix_lines AS
      SELECT 
        lp.id as line_id,
        lp.lead_id,
        v.title as lead_title,
        v.outcome,
        v.owner_name,
        v.pipeline_name,
        v.stage_name,
        p.id as product_id,
        p.name as item_name,
        COALESCE(p.type, 'Product') as item_type,
        COALESCE(p.sku, '') as sku,
        lp.quantity,
        COALESCE(lp.price, p.price, 0)::numeric as unit_price,
        COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0))::numeric as line_amount,
        v.created_at
      FROM lead_products lp
      JOIN products p ON p.id = lp.product_id
      JOIN v_lead_report v ON v.id = lp.lead_id
      WHERE (p_from IS NULL OR v.created_at >= p_from)
        AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
        AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
        AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
        AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        AND (p_search IS NULL OR p_search = '' OR p.name ILIKE '%' || p_search || '%' OR v.title ILIKE '%' || p_search || '%');

      -- KPIs
      WITH calc AS (
        SELECT 
          COALESCE(SUM(line_amount), 0)::numeric as total_value,
          COALESCE(SUM(line_amount) FILTER (WHERE item_type = 'Product'), 0)::numeric as product_value,
          COALESCE(SUM(line_amount) FILTER (WHERE item_type = 'Service'), 0)::numeric as service_value,
          COUNT(DISTINCT lead_id)::int as total_leads_with_items,
          COUNT(DISTINCT lead_id) FILTER (WHERE item_type = 'Product')::int as product_leads_count,
          COUNT(DISTINCT lead_id) FILTER (WHERE item_type = 'Service')::int as service_leads_count
        FROM _mix_lines
      ),
      both_calc AS (
        SELECT COUNT(DISTINCT l1.lead_id)::int as both_count
        FROM _mix_lines l1
        JOIN _mix_lines l2 ON l1.lead_id = l2.lead_id
        WHERE l1.item_type = 'Product' AND l2.item_type = 'Service'
      )
      SELECT jsonb_build_object(
        'total_value', c.total_value,
        'product_value', c.product_value,
        'service_value', c.service_value,
        'product_share_pct', CASE WHEN c.total_value > 0 THEN ROUND((c.product_value / c.total_value) * 100.0, 1) ELSE 0 END,
        'service_share_pct', CASE WHEN c.total_value > 0 THEN ROUND((c.service_value / c.total_value) * 100.0, 1) ELSE 0 END,
        'total_leads_with_items', c.total_leads_with_items,
        'leads_with_both', b.both_count,
        'attach_rate_pct', CASE WHEN c.product_leads_count > 0 THEN ROUND((b.both_count::numeric / c.product_leads_count::numeric) * 100.0, 1) ELSE 0 END
      ) INTO kpis_data
      FROM calc c, both_calc b;

      -- Stacked Offering by Outcome (Won, Open, Lost)
      SELECT jsonb_agg(sub) INTO offering_outcome_data FROM (
        SELECT 
          item_type as label,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'lost'), 0)::numeric as lost_value,
          COALESCE(SUM(line_amount), 0)::numeric as total_value
        FROM _mix_lines
        GROUP BY item_type
        ORDER BY total_value DESC
      ) sub;

      -- Share Donut (Products vs Services)
      SELECT jsonb_agg(sub) INTO share_donut_data FROM (
        SELECT 
          item_type as label,
          COALESCE(SUM(line_amount), 0)::numeric as value,
          COUNT(DISTINCT lead_id)::int as count
        FROM _mix_lines
        GROUP BY item_type
        ORDER BY value DESC
      ) sub;

      -- Top Services by value
      SELECT jsonb_agg(sub) INTO top_services_data FROM (
        SELECT 
          item_name as label,
          COALESCE(SUM(line_amount), 0)::numeric as value,
          COUNT(DISTINCT lead_id)::int as count
        FROM _mix_lines
        WHERE item_type = 'Service'
        GROUP BY item_name
        ORDER BY value DESC
        LIMIT 8
      ) sub;

      -- Deal types summary table (Product only vs Service only vs Both)
      WITH deal_kinds AS (
        SELECT 
          lead_id,
          CASE 
            WHEN COUNT(DISTINCT item_type) > 1 THEN 'Product + Service'
            WHEN MAX(item_type) = 'Service' THEN 'Service only'
            ELSE 'Product only'
          END as deal_kind,
          MAX(outcome) as outcome,
          SUM(line_amount) as deal_value
        FROM _mix_lines
        GROUP BY lead_id
      )
      SELECT jsonb_agg(sub) INTO deal_types_data FROM (
        SELECT 
          deal_kind,
          COUNT(*)::int as leads_count,
          COALESCE(SUM(deal_value) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
          COALESCE(SUM(deal_value) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
          CASE WHEN COUNT(*) FILTER (WHERE outcome != 'open') > 0 
               THEN ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*) FILTER (WHERE outcome != 'open')::numeric) * 100.0, 1)
               ELSE 0 END as win_rate,
          CASE WHEN COUNT(*) > 0 THEN ROUND(AVG(deal_value), 0) ELSE 0 END as avg_value,
          COALESCE(SUM(deal_value), 0)::numeric as total_value
        FROM deal_kinds
        GROUP BY deal_kind
        ORDER BY total_value DESC
      ) sub;

      -- Items breakdown table
      SELECT jsonb_agg(to_jsonb(f)) INTO items_breakdown_data FROM (
        SELECT 
          product_id,
          item_name,
          item_type,
          sku,
          COUNT(DISTINCT lead_id)::int as leads_count,
          SUM(quantity)::int as total_quantity,
          ROUND(AVG(unit_price), 0)::numeric as avg_unit_price,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'lost'), 0)::numeric as lost_value,
          SUM(line_amount)::numeric as total_value
        FROM _mix_lines
        GROUP BY product_id, item_name, item_type, sku
        ORDER BY total_value DESC
        LIMIT 100
      ) f;

      -- Automated Insights
      SELECT jsonb_agg(txt) INTO insights_data FROM (
        SELECT 
          'Physical products represent ' || (kpis_data->>'product_share_pct') || '% of pipeline items, while services represent ' || (kpis_data->>'service_share_pct') || '%.' as txt
        UNION ALL
        SELECT 
          'Cross-sell attach rate is ' || (kpis_data->>'attach_rate_pct') || '%: ' || (kpis_data->>'leads_with_both') || ' deals include both physical products and services.' as txt
      ) ins;

      DROP TABLE IF EXISTS pg_temp._mix_lines;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'offering_outcome', COALESCE(offering_outcome_data, '[]'::jsonb),
        'share_donut', COALESCE(share_donut_data, '[]'::jsonb),
        'top_services', COALESCE(top_services_data, '[]'::jsonb),
        'deal_types', COALESCE(deal_types_data, '[]'::jsonb),
        'items', COALESCE(items_breakdown_data, '[]'::jsonb),
        'insights', COALESCE(insights_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_product_service_mix(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_outcome character varying, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 571 (class 1255 OID 99492)
-- Name: fn_get_report_product_value(timestamp with time zone, timestamp with time zone, integer, integer, integer, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner_id integer DEFAULT NULL::integer, p_pipeline_id integer DEFAULT NULL::integer, p_stage_id integer DEFAULT NULL::integer, p_outcome character varying DEFAULT NULL::character varying, p_warehouse_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        products_data jsonb;
        kpis_data jsonb;
        v_products_count int;
        v_total_qty int;
        v_total_val numeric;
        v_open_val numeric;
        v_won_val numeric;
        v_distinct_leads int;
      BEGIN
        WITH filtered_lines AS (
          SELECT lp.id,
                 lp.lead_id,
                 lp.product_id,
                 lp.quantity,
                 lp.price,
                 COALESCE(lp.amount, lp.quantity * lp.price) as amount,
                 v.outcome,
                 p.name as product_name,
                 p.sku
          FROM lead_products lp
          JOIN v_lead_report v ON v.id = lp.lead_id
          JOIN products p ON p.id = lp.product_id
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
            AND (p_warehouse_id IS NULL OR lp.warehouse_id = p_warehouse_id)
        ),
        grand_total AS (
          SELECT COALESCE(SUM(amount), 0) as total_amt FROM filtered_lines
        ),
        agg AS (
          SELECT 
            product_id,
            product_name,
            sku,
            COUNT(DISTINCT lead_id) as total_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'open') as open_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'won') as won_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'lost') as lost_leads_count,
            COALESCE(SUM(quantity), 0) as total_quantity,
            COALESCE(AVG(price), 0) as avg_unit_price,
            COALESCE(SUM(amount) FILTER (WHERE outcome = 'open'), 0) as open_value,
            COALESCE(SUM(amount) FILTER (WHERE outcome = 'won'), 0) as won_value,
            COALESCE(SUM(amount) FILTER (WHERE outcome = 'lost'), 0) as lost_value,
            COALESCE(SUM(amount), 0) as total_value,
            CASE 
              WHEN (SELECT total_amt FROM grand_total) > 0 
              THEN ROUND(100.0 * SUM(amount) / (SELECT total_amt FROM grand_total), 1)
              ELSE 0 
            END as share_percent
          FROM filtered_lines
          GROUP BY product_id, product_name, sku
          ORDER BY total_value DESC
        )
        SELECT jsonb_agg(to_jsonb(a)) INTO products_data FROM agg a;

        WITH filtered_lines AS (
          SELECT lp.lead_id, lp.product_id, lp.quantity,
                 COALESCE(lp.amount, lp.quantity * lp.price) as amount,
                 v.outcome
          FROM lead_products lp
          JOIN v_lead_report v ON v.id = lp.lead_id
          WHERE (p_from IS NULL OR v.created_at >= p_from)
            AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR v.user_id = p_owner_id)
            AND (p_pipeline_id IS NULL OR v.lead_pipeline_id = p_pipeline_id)
            AND (p_stage_id IS NULL OR v.lead_pipeline_stage_id = p_stage_id)
            AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
            AND (p_warehouse_id IS NULL OR lp.warehouse_id = p_warehouse_id)
        )
        SELECT 
          COUNT(DISTINCT product_id),
          COALESCE(SUM(quantity), 0),
          COALESCE(SUM(amount), 0),
          COALESCE(SUM(amount) FILTER (WHERE outcome = 'open'), 0),
          COALESCE(SUM(amount) FILTER (WHERE outcome = 'won'), 0),
          COUNT(DISTINCT lead_id)
        INTO v_products_count, v_total_qty, v_total_val, v_open_val, v_won_val, v_distinct_leads
        FROM filtered_lines;

        kpis_data := jsonb_build_object(
          'products_count', v_products_count,
          'total_quantity', v_total_qty,
          'total_product_value', v_total_val,
          'open_product_value', v_open_val,
          'won_product_value', v_won_val,
          'leads_with_products_count', v_distinct_leads
        );

        result := jsonb_build_object(
          'kpis', kpis_data,
          'products', COALESCE(products_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_owner_id integer, p_pipeline_id integer, p_stage_id integer, p_outcome character varying, p_warehouse_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 807 (class 1255 OID 99493)
-- Name: fn_get_report_product_value(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_warehouse character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        products_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._filtered_product_value;
        CREATE TEMP TABLE _filtered_product_value AS
        SELECT 
          lp.id,
          lp.lead_id,
          lp.product_id,
          p.name as product_name,
          COALESCE(p.sku, '') as sku,
          lp.quantity,
          COALESCE(lp.price, p.price, 0) as unit_price,
          COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) as line_amount,
          v.outcome,
          v.user_id,
          v.owner_name,
          v.lead_pipeline_id,
          v.pipeline_name,
          v.lead_pipeline_stage_id,
          v.stage_name,
          v.organization_id,
          v.organization_name,
          w.name as warehouse_name
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        JOIN v_lead_report v ON v.id = lp.lead_id
        LEFT JOIN warehouses w ON w.id = lp.warehouse_id
        WHERE (p_from IS NULL OR v.created_at >= p_from)
          AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
          AND (p_product IS NULL OR p_product = '' OR lp.product_id::text = p_product OR p.name ILIKE p_product)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
          AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
          AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
          AND (p_warehouse IS NULL OR p_warehouse = '' OR lp.warehouse_id::text = p_warehouse OR w.name ILIKE p_warehouse);

        WITH grouped AS (
          SELECT 
            product_id,
            product_name,
            sku,
            COUNT(DISTINCT lead_id)::int as total_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'open')::int as open_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'won')::int as won_leads_count,
            COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'lost')::int as lost_leads_count,
            SUM(quantity)::int as total_quantity,
            ROUND(AVG(unit_price), 2)::numeric as avg_unit_price,
            COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
            COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
            COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'lost'), 0)::numeric as lost_value,
            SUM(line_amount)::numeric as total_value
          FROM pg_temp._filtered_product_value
          GROUP BY product_id, product_name, sku
        ),
        grand_total AS (
          SELECT COALESCE(SUM(total_value), 0) as total FROM grouped
        )
        SELECT jsonb_agg(jsonb_build_object(
          'product_id', g.product_id,
          'product_name', g.product_name,
          'sku', g.sku,
          'total_leads_count', g.total_leads_count,
          'open_leads_count', g.open_leads_count,
          'won_leads_count', g.won_leads_count,
          'lost_leads_count', g.lost_leads_count,
          'total_quantity', g.total_quantity,
          'avg_unit_price', g.avg_unit_price,
          'open_value', g.open_value,
          'won_value', g.won_value,
          'lost_value', g.lost_value,
          'total_value', g.total_value,
          'share_percent', CASE WHEN gt.total > 0 THEN ROUND(100.0 * g.total_value / gt.total, 1) ELSE 0 END
        ) ORDER BY g.total_value DESC) INTO products_data
        FROM grouped g
        CROSS JOIN grand_total gt;

        SELECT jsonb_build_object(
          'products_count', COUNT(DISTINCT product_id),
          'total_quantity', COALESCE(SUM(quantity), 0),
          'total_product_value', COALESCE(SUM(line_amount), 0),
          'open_product_value', COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0),
          'won_product_value', COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0),
          'leads_with_products_count', COUNT(DISTINCT lead_id)
        ) INTO kpis_data FROM pg_temp._filtered_product_value;

        DROP TABLE IF EXISTS pg_temp._filtered_product_value;

        result := jsonb_build_object(
          'kpis', COALESCE(kpis_data, jsonb_build_object(
            'products_count', 0, 'total_quantity', 0, 'total_product_value', 0,
            'open_product_value', 0, 'won_product_value', 0, 'leads_with_products_count', 0
          )),
          'products', COALESCE(products_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_warehouse character varying) OWNER TO crm_saas_app;

--
-- TOC entry 640 (class 1255 OID 114448)
-- Name: fn_get_report_product_value(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_warehouse character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
  SELECT public.fn_get_report_product_value(
    p_from, p_to, p_product, p_owner, p_pipeline, p_stage, p_org, p_outcome, p_warehouse
  );
$$;


ALTER FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_warehouse character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 637 (class 1255 OID 114449)
-- Name: fn_get_report_product_value(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_product character varying DEFAULT NULL::character varying, p_owner character varying DEFAULT NULL::character varying, p_pipeline character varying DEFAULT NULL::character varying, p_stage character varying DEFAULT NULL::character varying, p_org character varying DEFAULT NULL::character varying, p_outcome character varying DEFAULT NULL::character varying, p_warehouse character varying DEFAULT NULL::character varying, p_type character varying DEFAULT NULL::character varying, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      products_data jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._filtered_product_value;
      CREATE TEMP TABLE _filtered_product_value AS
      SELECT 
        lp.id,
        lp.lead_id,
        lp.product_id,
        p.name as product_name,
        COALESCE(p.sku, '') as sku,
        COALESCE(p.type, 'Product') as product_type,
        lp.quantity,
        COALESCE(lp.price, p.price, 0) as unit_price,
        COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) as line_amount,
        v.outcome,
        v.user_id,
        v.owner_name,
        v.lead_pipeline_id,
        v.pipeline_name,
        v.lead_pipeline_stage_id,
        v.stage_name,
        v.organization_id,
        v.organization_name,
        w.name as warehouse_name
      FROM lead_products lp
      JOIN products p ON p.id = lp.product_id
      JOIN v_lead_report v ON v.id = lp.lead_id
      LEFT JOIN warehouses w ON w.id = lp.warehouse_id
      WHERE (p_from IS NULL OR v.created_at >= p_from)
        AND (p_to IS NULL OR v.created_at <= p_to + interval '1 day')
        AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
        AND (p_product IS NULL OR p_product = '' OR lp.product_id::text = p_product OR p.name ILIKE p_product)
        AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
        AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
        AND (p_stage IS NULL OR p_stage = '' OR v.lead_pipeline_stage_id::text = p_stage OR v.stage_name ILIKE p_stage)
        AND (p_org IS NULL OR p_org = '' OR v.organization_id::text = p_org OR v.organization_name ILIKE p_org)
        AND (p_outcome IS NULL OR p_outcome = '' OR v.outcome = p_outcome)
        AND (p_warehouse IS NULL OR p_warehouse = '' OR lp.warehouse_id::text = p_warehouse OR w.name ILIKE p_warehouse)
        AND (p_type IS NULL OR p_type = '' OR p.type ILIKE p_type);

      WITH grouped AS (
        SELECT 
          product_id,
          product_name,
          sku,
          product_type,
          COUNT(DISTINCT lead_id)::int as total_leads_count,
          COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'open')::int as open_leads_count,
          COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'won')::int as won_leads_count,
          COUNT(DISTINCT lead_id) FILTER (WHERE outcome = 'lost')::int as lost_leads_count,
          SUM(quantity)::int as total_quantity,
          ROUND(AVG(unit_price), 2)::numeric as avg_unit_price,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0)::numeric as open_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
          COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'lost'), 0)::numeric as lost_value,
          SUM(line_amount)::numeric as total_value
        FROM pg_temp._filtered_product_value
        GROUP BY product_id, product_name, sku, product_type
      ),
      grand_total AS (
        SELECT COALESCE(SUM(total_value), 0) as total FROM grouped
      )
      SELECT jsonb_agg(jsonb_build_object(
        'product_id', g.product_id,
        'product_name', g.product_name,
        'sku', g.sku,
        'product_type', g.product_type,
        'total_leads_count', g.total_leads_count,
        'open_leads_count', g.open_leads_count,
        'won_leads_count', g.won_leads_count,
        'lost_leads_count', g.lost_leads_count,
        'total_quantity', g.total_quantity,
        'avg_unit_price', g.avg_unit_price,
        'open_value', g.open_value,
        'won_value', g.won_value,
        'lost_value', g.lost_value,
        'total_value', g.total_value,
        'share_percent', CASE WHEN gt.total > 0 THEN ROUND(100.0 * g.total_value / gt.total, 1) ELSE 0 END
      ) ORDER BY g.total_value DESC) INTO products_data
      FROM grouped g
      CROSS JOIN grand_total gt;

      SELECT jsonb_build_object(
        'products_count', COUNT(DISTINCT product_id),
        'total_quantity', COALESCE(SUM(quantity), 0),
        'total_product_value', COALESCE(SUM(line_amount), 0),
        'open_product_value', COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'open'), 0),
        'won_product_value', COALESCE(SUM(line_amount) FILTER (WHERE outcome = 'won'), 0),
        'leads_with_products_count', COUNT(DISTINCT lead_id)
      ) INTO kpis_data FROM pg_temp._filtered_product_value;

      DROP TABLE IF EXISTS pg_temp._filtered_product_value;

      result := jsonb_build_object(
        'kpis', COALESCE(kpis_data, jsonb_build_object(
          'products_count', 0, 'total_quantity', 0, 'total_product_value', 0,
          'open_product_value', 0, 'won_product_value', 0, 'leads_with_products_count', 0
        )),
        'products', COALESCE(products_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_product_value(p_from timestamp with time zone, p_to timestamp with time zone, p_product character varying, p_owner character varying, p_pipeline character varying, p_stage character varying, p_org character varying, p_outcome character varying, p_warehouse character varying, p_type character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 777 (class 1255 OID 99495)
-- Name: fn_get_report_quotes(timestamp with time zone, timestamp with time zone, integer, character varying, character varying, integer, numeric, numeric, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner_id integer DEFAULT NULL::integer, p_status character varying DEFAULT NULL::character varying, p_expiry character varying DEFAULT NULL::character varying, p_soon_days integer DEFAULT 7, p_min_value numeric DEFAULT NULL::numeric, p_max_value numeric DEFAULT NULL::numeric, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    AS $$
      DECLARE
        result jsonb;
        quotes_data jsonb;
        kpis_data jsonb;
        status_data jsonb;
        owners_data jsonb;
        v_total_quotes int;
        v_total_val numeric;
        v_avg_val numeric;
        v_soon_count int;
        v_expired_count int;
        v_expired_val numeric;
        v_accepted_count int;
        v_accepted_val numeric;
        v_rejected_count int;
        v_rejected_val numeric;
      BEGIN
        WITH filtered AS (
          SELECT q.id,
                 q.subject,
                 q.lead_id,
                 l.title as lead_title,
                 p.name as person_name,
                 u.name as owner_name,
                 COALESCE(q.quote_status, 'draft') as quote_status,
                 COALESCE(q.sub_total, 0) as sub_total,
                 COALESCE(q.discount_amount, 0) as discount_amount,
                 COALESCE(q.tax_amount, 0) as tax_amount,
                 COALESCE(q.adjustment_amount, 0) as adjustment_amount,
                 COALESCE(q.grand_total, 0) as grand_total,
                 q.expired_at,
                 q.created_at,
                 q.updated_at,
                 (q.expired_at IS NOT NULL AND q.expired_at < now()) as is_expired,
                 (q.expired_at IS NOT NULL AND q.expired_at >= now() AND q.expired_at <= now() + (COALESCE(p_soon_days, 7) || ' days')::interval) as is_expiring_soon
          FROM quotes q
          LEFT JOIN leads l ON l.id = q.lead_id
          LEFT JOIN persons p ON p.id = q.person_id
          LEFT JOIN users u ON u.id = q.user_id
          WHERE (p_from IS NULL OR q.created_at >= p_from)
            AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR q.user_id = p_owner_id)
            AND (p_status IS NULL OR p_status = '' OR q.quote_status = p_status)
            AND (p_min_value IS NULL OR q.grand_total >= p_min_value)
            AND (p_max_value IS NULL OR q.grand_total <= p_max_value)
            AND (p_search IS NULL OR p_search = '' OR q.subject ILIKE '%' || p_search || '%' OR COALESCE(l.title, '') ILIKE '%' || p_search || '%')
            AND (
              p_expiry IS NULL OR p_expiry = '' OR
              (p_expiry = 'expired' AND q.expired_at < now()) OR
              (p_expiry = 'valid' AND (q.expired_at IS NULL OR q.expired_at >= now())) OR
              (p_expiry = 'soon' AND q.expired_at >= now() AND q.expired_at <= now() + (COALESCE(p_soon_days, 7) || ' days')::interval)
            )
        )
        SELECT 
          COUNT(*),
          COALESCE(SUM(grand_total), 0),
          COALESCE(AVG(grand_total), 0),
          COUNT(*) FILTER (WHERE is_expiring_soon AND quote_status IN ('draft', 'sent')),
          COUNT(*) FILTER (WHERE is_expired AND quote_status IN ('draft', 'sent')),
          COALESCE(SUM(grand_total) FILTER (WHERE is_expired AND quote_status IN ('draft', 'sent')), 0),
          COUNT(*) FILTER (WHERE quote_status = 'accepted'),
          COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'accepted'), 0),
          COUNT(*) FILTER (WHERE quote_status = 'rejected'),
          COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'rejected'), 0)
        INTO v_total_quotes, v_total_val, v_avg_val, v_soon_count, v_expired_count, v_expired_val,
             v_accepted_count, v_accepted_val, v_rejected_count, v_rejected_val
        FROM filtered;

        kpis_data := jsonb_build_object(
          'total_quotes', v_total_quotes,
          'total_quote_value', v_total_val,
          'avg_quote_value', v_avg_val,
          'expiring_soon_count', v_soon_count,
          'expired_unresolved_count', v_expired_count,
          'expired_unresolved_value', v_expired_val,
          'accepted_count', v_accepted_count,
          'accepted_value', v_accepted_val,
          'rejected_count', v_rejected_count,
          'rejected_value', v_rejected_val
        );

        -- Status mix
        WITH filtered AS (
          SELECT COALESCE(quote_status, 'draft') as st FROM quotes q
          WHERE (p_from IS NULL OR q.created_at >= p_from)
            AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
        )
        SELECT jsonb_agg(to_jsonb(s)) INTO status_data FROM (
          SELECT st as label, COUNT(*) as count
          FROM filtered
          GROUP BY st
        ) s;

        -- Quotes by owner
        WITH filtered AS (
          SELECT u.name as owner_name, q.grand_total
          FROM quotes q
          LEFT JOIN users u ON u.id = q.user_id
          WHERE (p_from IS NULL OR q.created_at >= p_from)
            AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
        )
        SELECT jsonb_agg(to_jsonb(o)) INTO owners_data FROM (
          SELECT COALESCE(owner_name, 'Unassigned') as label,
                 COALESCE(SUM(grand_total), 0) as value,
                 COUNT(*) as count
          FROM filtered
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 8
        ) o;

        -- Quotes details
        WITH filtered AS (
          SELECT q.id,
                 q.subject,
                 q.lead_id,
                 l.title as lead_title,
                 p.name as person_name,
                 COALESCE(u.name, 'Unassigned') as owner_name,
                 COALESCE(q.quote_status, 'draft') as quote_status,
                 COALESCE(q.sub_total, 0) as sub_total,
                 COALESCE(q.discount_amount, 0) as discount_amount,
                 COALESCE(q.tax_amount, 0) as tax_amount,
                 COALESCE(q.adjustment_amount, 0) as adjustment_amount,
                 COALESCE(q.grand_total, 0) as grand_total,
                 q.expired_at,
                 q.created_at,
                 q.updated_at,
                 (q.expired_at IS NOT NULL AND q.expired_at < now()) as is_expired,
                 (q.expired_at IS NOT NULL AND q.expired_at >= now() AND q.expired_at <= now() + (COALESCE(p_soon_days, 7) || ' days')::interval) as is_expiring_soon
          FROM quotes q
          LEFT JOIN leads l ON l.id = q.lead_id
          LEFT JOIN persons p ON p.id = q.person_id
          LEFT JOIN users u ON u.id = q.user_id
          WHERE (p_from IS NULL OR q.created_at >= p_from)
            AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
            AND (p_owner_id IS NULL OR q.user_id = p_owner_id)
            AND (p_status IS NULL OR p_status = '' OR q.quote_status = p_status)
            AND (p_min_value IS NULL OR q.grand_total >= p_min_value)
            AND (p_max_value IS NULL OR q.grand_total <= p_max_value)
            AND (p_search IS NULL OR p_search = '' OR q.subject ILIKE '%' || p_search || '%' OR COALESCE(l.title, '') ILIKE '%' || p_search || '%')
          ORDER BY q.created_at DESC
          LIMIT 500
        )
        SELECT jsonb_agg(to_jsonb(f)) INTO quotes_data FROM filtered f;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'status_mix', COALESCE(status_data, '[]'::jsonb),
          'owner_values', COALESCE(owners_data, '[]'::jsonb),
          'quotes', COALESCE(quotes_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone, p_to timestamp with time zone, p_owner_id integer, p_status character varying, p_expiry character varying, p_soon_days integer, p_min_value numeric, p_max_value numeric, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 549 (class 1255 OID 99497)
-- Name: fn_get_report_quotes(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, integer, numeric, numeric, character varying, date, date); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_status character varying, p_expiry character varying, p_soon_days integer, p_min_value numeric, p_max_value numeric, p_search character varying, p_ex_from date, p_ex_to date) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        status_mix_data jsonb;
        owner_values_data jsonb;
        quotes_data jsonb;
        v_soon int;
      BEGIN
        v_soon := COALESCE(p_soon_days, 7);

        DROP TABLE IF EXISTS pg_temp._filtered_quotes;
        CREATE TEMP TABLE _filtered_quotes AS
        SELECT 
          q.id,
          q.subject,
          q.lead_id,
          l.title as lead_title,
          p.name as person_name,
          COALESCE(u.name, 'Unassigned') as owner_name,
          INITCAP(q.quote_status::text) as quote_status,
          COALESCE(q.sub_total, 0) as sub_total,
          COALESCE(q.discount_amount, 0) as discount_amount,
          COALESCE(q.tax_amount, 0) as tax_amount,
          COALESCE(q.adjustment_amount, 0) as adjustment_amount,
          COALESCE(q.grand_total, 0) as grand_total,
          q.expired_at,
          q.created_at,
          q.updated_at,
          (q.expired_at IS NOT NULL AND q.expired_at < now() AND q.quote_status IN ('draft', 'sent')) as is_expired,
          (q.expired_at IS NOT NULL AND q.expired_at >= now() AND q.expired_at <= now() + (v_soon || ' days')::interval AND q.quote_status IN ('draft', 'sent')) as is_expiring_soon
        FROM quotes q
        LEFT JOIN users u ON u.id = q.user_id
        LEFT JOIN leads l ON l.id = q.lead_id
        LEFT JOIN persons p ON p.id = q.person_id
        WHERE (p_from IS NULL OR q.created_at >= p_from)
          AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
          AND (p_owner IS NULL OR p_owner = '' OR q.user_id::text = p_owner OR u.name ILIKE p_owner)
          AND (p_status IS NULL OR p_status = '' OR q.quote_status::text ILIKE p_status)
          AND (p_min_value IS NULL OR q.grand_total >= p_min_value)
          AND (p_max_value IS NULL OR q.grand_total <= p_max_value)
          AND (p_ex_from IS NULL OR q.expired_at >= p_ex_from)
          AND (p_ex_to IS NULL OR q.expired_at <= p_ex_to + interval '1 day')
          AND (
            p_search IS NULL OR p_search = '' OR
            q.subject ILIKE '%' || p_search || '%' OR
            COALESCE(l.title, '') ILIKE '%' || p_search || '%' OR
            COALESCE(p.name, '') ILIKE '%' || p_search || '%'
          )
          AND (
            p_expiry IS NULL OR p_expiry = '' OR
            (p_expiry = 'expired' AND q.expired_at < now()) OR
            (p_expiry = 'valid' AND (q.expired_at IS NULL OR q.expired_at >= now())) OR
            (p_expiry = 'soon' AND q.expired_at >= now() AND q.expired_at <= now() + (v_soon || ' days')::interval AND q.quote_status IN ('draft', 'sent'))
          );

        SELECT jsonb_build_object(
          'total_quotes', COUNT(*),
          'total_quote_value', COALESCE(SUM(grand_total), 0),
          'avg_quote_value', COALESCE(AVG(grand_total), 0),
          'expiring_soon_count', COUNT(*) FILTER (WHERE is_expiring_soon),
          'expired_unresolved_count', COUNT(*) FILTER (WHERE is_expired),
          'expired_unresolved_value', COALESCE(SUM(grand_total) FILTER (WHERE is_expired), 0),
          'accepted_count', COUNT(*) FILTER (WHERE quote_status = 'Accepted'),
          'accepted_value', COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'Accepted'), 0),
          'rejected_count', COUNT(*) FILTER (WHERE quote_status = 'Rejected'),
          'rejected_value', COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'Rejected'), 0)
        ) INTO kpis_data
        FROM pg_temp._filtered_quotes;

        SELECT jsonb_agg(sub) INTO status_mix_data FROM (
          SELECT quote_status as label, COUNT(*)::int as count
          FROM pg_temp._filtered_quotes
          GROUP BY quote_status
          ORDER BY count DESC
        ) sub;

        SELECT jsonb_agg(sub) INTO owner_values_data FROM (
          SELECT owner_name as label, COALESCE(SUM(grand_total), 0)::numeric as value, COUNT(*)::int as count
          FROM pg_temp._filtered_quotes
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO quotes_data FROM (
          SELECT * FROM pg_temp._filtered_quotes
          ORDER BY created_at DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_quotes;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'status_mix', COALESCE(status_mix_data, '[]'::jsonb),
          'owner_values', COALESCE(owner_values_data, '[]'::jsonb),
          'quotes', COALESCE(quotes_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_status character varying, p_expiry character varying, p_soon_days integer, p_min_value numeric, p_max_value numeric, p_search character varying, p_ex_from date, p_ex_to date) OWNER TO crm_saas_app;

--
-- TOC entry 738 (class 1255 OID 99498)
-- Name: fn_get_report_quotes(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, integer, numeric, numeric, character varying, date, date, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_status character varying, p_expiry character varying, p_soon_days integer, p_min_value numeric, p_max_value numeric, p_search character varying, p_ex_from date, p_ex_to date, p_tenant_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        status_mix_data jsonb;
        owner_values_data jsonb;
        quotes_data jsonb;
        v_soon int;
      BEGIN
        v_soon := COALESCE(p_soon_days, 7);

        DROP TABLE IF EXISTS pg_temp._filtered_quotes;
        CREATE TEMP TABLE _filtered_quotes AS
        SELECT 
          q.id,
          q.subject,
          q.lead_id,
          l.title as lead_title,
          p.name as person_name,
          COALESCE(u.name, 'Unassigned') as owner_name,
          INITCAP(q.quote_status::text) as quote_status,
          COALESCE(q.sub_total, 0) as sub_total,
          COALESCE(q.discount_amount, 0) as discount_amount,
          COALESCE(q.tax_amount, 0) as tax_amount,
          COALESCE(q.adjustment_amount, 0) as adjustment_amount,
          COALESCE(q.grand_total, 0) as grand_total,
          q.expired_at,
          q.created_at,
          q.updated_at,
          (q.expired_at IS NOT NULL AND q.expired_at < now() AND q.quote_status IN ('draft', 'sent')) as is_expired,
          (q.expired_at IS NOT NULL AND q.expired_at >= now() AND q.expired_at <= now() + (v_soon || ' days')::interval AND q.quote_status IN ('draft', 'sent')) as is_expiring_soon
        FROM quotes q
        LEFT JOIN users u ON u.id = q.user_id
        LEFT JOIN leads l ON l.id = q.lead_id
        LEFT JOIN persons p ON p.id = q.person_id
        WHERE (p_from IS NULL OR q.created_at >= p_from)
          AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
          AND (p_tenant_id IS NULL OR q.tenant_id = p_tenant_id)
          AND (p_owner IS NULL OR p_owner = '' OR q.user_id::text = p_owner OR u.name ILIKE p_owner)
          AND (p_status IS NULL OR p_status = '' OR q.quote_status::text ILIKE p_status)
          AND (p_min_value IS NULL OR q.grand_total >= p_min_value)
          AND (p_max_value IS NULL OR q.grand_total <= p_max_value)
          AND (p_ex_from IS NULL OR q.expired_at >= p_ex_from)
          AND (p_ex_to IS NULL OR q.expired_at <= p_ex_to + interval '1 day')
          AND (
            p_search IS NULL OR p_search = '' OR
            q.subject ILIKE '%' || p_search || '%' OR
            COALESCE(l.title, '') ILIKE '%' || p_search || '%' OR
            COALESCE(p.name, '') ILIKE '%' || p_search || '%'
          )
          AND (
            p_expiry IS NULL OR p_expiry = '' OR
            (p_expiry = 'expired' AND q.expired_at < now()) OR
            (p_expiry = 'valid' AND (q.expired_at IS NULL OR q.expired_at >= now())) OR
            (p_expiry = 'soon' AND q.expired_at >= now() AND q.expired_at <= now() + (v_soon || ' days')::interval AND q.quote_status IN ('draft', 'sent'))
          );

        SELECT jsonb_build_object(
          'total_quotes', COUNT(*),
          'total_quote_value', COALESCE(SUM(grand_total), 0),
          'avg_quote_value', COALESCE(AVG(grand_total), 0),
          'expiring_soon_count', COUNT(*) FILTER (WHERE is_expiring_soon),
          'expired_unresolved_count', COUNT(*) FILTER (WHERE is_expired),
          'expired_unresolved_value', COALESCE(SUM(grand_total) FILTER (WHERE is_expired), 0),
          'accepted_count', COUNT(*) FILTER (WHERE quote_status = 'Accepted'),
          'accepted_value', COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'Accepted'), 0),
          'rejected_count', COUNT(*) FILTER (WHERE quote_status = 'Rejected'),
          'rejected_value', COALESCE(SUM(grand_total) FILTER (WHERE quote_status = 'Rejected'), 0)
        ) INTO kpis_data
        FROM pg_temp._filtered_quotes;

        SELECT jsonb_agg(sub) INTO status_mix_data FROM (
          SELECT quote_status as label, COUNT(*)::int as count
          FROM pg_temp._filtered_quotes
          GROUP BY quote_status
          ORDER BY count DESC
        ) sub;

        SELECT jsonb_agg(sub) INTO owner_values_data FROM (
          SELECT owner_name as label, COALESCE(SUM(grand_total), 0)::numeric as value, COUNT(*)::int as count
          FROM pg_temp._filtered_quotes
          GROUP BY owner_name
          ORDER BY value DESC
          LIMIT 10
        ) sub;

        SELECT jsonb_agg(to_jsonb(f)) INTO quotes_data FROM (
          SELECT * FROM pg_temp._filtered_quotes
          ORDER BY created_at DESC
          LIMIT 500
        ) f;

        DROP TABLE IF EXISTS pg_temp._filtered_quotes;

        result := jsonb_build_object(
          'kpis', kpis_data,
          'status_mix', COALESCE(status_mix_data, '[]'::jsonb),
          'owner_values', COALESCE(owner_values_data, '[]'::jsonb),
          'quotes', COALESCE(quotes_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_quotes(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_status character varying, p_expiry character varying, p_soon_days integer, p_min_value numeric, p_max_value numeric, p_search character varying, p_ex_from date, p_ex_to date, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 573 (class 1255 OID 394317)
-- Name: fn_get_report_recurring_contracts(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying, character varying, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_recurring_contracts(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_cycle character varying, p_status character varying, p_product_type character varying, p_search character varying, p_tenant_id integer DEFAULT NULL::integer, p_organization character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
        result jsonb;
        kpis_data jsonb;
        status_mix_data jsonb;
        cycle_breakdown_data jsonb;
        offering_mix_data jsonb;
        upcoming_expiries_data jsonb;
        contracts_data jsonb;
        insights_data jsonb;
      BEGIN
        DROP TABLE IF EXISTS pg_temp._rec_contracts;
        CREATE TEMP TABLE _rec_contracts AS
        SELECT 
          lp.id as line_id,
          lp.lead_id,
          v.title as lead_title,
          v.outcome,
          v.owner_name,
          v.user_id,
          v.lead_pipeline_id,
          v.pipeline_name,
          v.stage_name,
          v.organization_id,
          COALESCE(v.organization_name, '—') as organization_name,
          COALESCE(v.person_name, '—') as person_name,
          p.id as product_id,
          p.name as item_name,
          COALESCE(p.type, 'Product') as item_type,
          COALESCE(p.sku, '') as sku,
          lp.quantity,
          COALESCE(lp.price, p.price, 0)::numeric as unit_price,
          COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0))::numeric as cycle_amount,
          lp.is_recurring,
          LOWER(COALESCE(lp.billing_cycle, 'monthly')) as billing_cycle,
          COALESCE(lp.contract_duration, 1) as contract_duration_months,
          lp.contract_start_date,
          lp.contract_end_date,
          v.created_at as lead_created_at,
          -- Normalized MRR:
          CASE 
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'quarterly' THEN ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 3.0, 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'half_yearly' THEN ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 6.0, 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') IN ('yearly', 'annually') THEN ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 12.0, 2)
            ELSE ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)), 2)
          END::numeric as mrr,
          -- Annual Recurring Revenue:
          CASE 
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'quarterly' THEN ROUND((COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 3.0) * 12.0, 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'half_yearly' THEN ROUND((COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 6.0) * 12.0, 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') IN ('yearly', 'annually') THEN ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)), 2)
            ELSE ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) * 12.0, 2)
          END::numeric as arr,
          -- Total Contract Value (TCV):
          CASE 
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'quarterly' THEN ROUND((COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 3.0) * GREATEST(COALESCE(lp.contract_duration, 3), 1), 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') = 'half_yearly' THEN ROUND((COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 6.0) * GREATEST(COALESCE(lp.contract_duration, 6), 1), 2)
            WHEN REPLACE(LOWER(COALESCE(lp.billing_cycle, 'monthly')), '-', '_') IN ('yearly', 'annually') THEN ROUND((COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) / 12.0) * GREATEST(COALESCE(lp.contract_duration, 12), 1), 2)
            ELSE ROUND(COALESCE(lp.amount, lp.quantity * COALESCE(lp.price, p.price, 0)) * GREATEST(COALESCE(lp.contract_duration, 1), 1), 2)
          END::numeric as total_contract_value,
          -- Days until expiry:
          CASE 
            WHEN lp.contract_end_date IS NULL THEN 9999
            ELSE (lp.contract_end_date - CURRENT_DATE)
          END as days_until_expiry,
          -- Expiry status:
          CASE 
            WHEN lp.contract_end_date IS NULL THEN 'active'
            WHEN lp.contract_end_date < CURRENT_DATE THEN 'expired'
            WHEN lp.contract_end_date <= CURRENT_DATE + interval '30 days' THEN 'expiring_30'
            WHEN lp.contract_end_date <= CURRENT_DATE + interval '60 days' THEN 'expiring_60'
            WHEN lp.contract_end_date <= CURRENT_DATE + interval '90 days' THEN 'expiring_90'
            ELSE 'active'
          END as expiry_status
        FROM lead_products lp
        JOIN products p ON p.id = lp.product_id
        JOIN v_lead_report v ON v.id = lp.lead_id
        WHERE lp.is_recurring = true
          AND (p_tenant_id IS NULL OR v.tenant_id = p_tenant_id)
          AND (p_organization IS NULL OR p_organization = '' OR v.organization_id::text = p_organization OR v.organization_name ILIKE p_organization)
          AND (p_from IS NULL OR COALESCE(lp.contract_start_date, v.created_at::date) >= p_from::date)
          AND (p_to IS NULL OR COALESCE(lp.contract_start_date, v.created_at::date) <= p_to::date)
          AND (p_owner IS NULL OR p_owner = '' OR v.user_id::text = p_owner OR v.owner_name ILIKE p_owner)
          AND (p_pipeline IS NULL OR p_pipeline = '' OR v.lead_pipeline_id::text = p_pipeline OR v.pipeline_name ILIKE p_pipeline)
          AND (p_cycle IS NULL OR p_cycle = '' OR REPLACE(LOWER(lp.billing_cycle), '-', '_') = REPLACE(LOWER(p_cycle), '-', '_'))
          AND (p_product_type IS NULL OR p_product_type = '' OR p.type ILIKE p_product_type)
          AND (p_search IS NULL OR p_search = '' 
               OR p.name ILIKE '%' || p_search || '%' 
               OR v.title ILIKE '%' || p_search || '%'
               OR v.organization_name ILIKE '%' || p_search || '%'
               OR p.sku ILIKE '%' || p_search || '%');

        -- Compute KPIs
        SELECT jsonb_build_object(
          'total_contracts', COUNT(*),
          'active_contracts', COUNT(*) FILTER (WHERE expiry_status != 'expired'),
          'total_mrr', COALESCE(SUM(mrr) FILTER (WHERE expiry_status != 'expired'), 0)::numeric,
          'total_arr', COALESCE(SUM(arr) FILTER (WHERE expiry_status != 'expired'), 0)::numeric,
          'total_tcv', COALESCE(SUM(total_contract_value), 0)::numeric,
          'expiring_30_count', COUNT(*) FILTER (WHERE expiry_status = 'expiring_30'),
          'expiring_30_mrr', COALESCE(SUM(mrr) FILTER (WHERE expiry_status = 'expiring_30'), 0)::numeric,
          'expiring_60_count', COUNT(*) FILTER (WHERE expiry_status = 'expiring_60'),
          'expiring_90_count', COUNT(*) FILTER (WHERE expiry_status = 'expiring_90'),
          'expired_count', COUNT(*) FILTER (WHERE expiry_status = 'expired'),
          'expired_mrr', COALESCE(SUM(mrr) FILTER (WHERE expiry_status = 'expired'), 0)::numeric,
          'won_contracts', COUNT(*) FILTER (WHERE outcome = 'won'),
          'open_contracts', COUNT(*) FILTER (WHERE outcome = 'open')
        ) INTO kpis_data
        FROM pg_temp._rec_contracts;

        -- Expiry / Renewal Status Mix Chart
        SELECT jsonb_agg(sub) INTO status_mix_data FROM (
          SELECT 
            CASE 
              WHEN expiry_status = 'active' THEN 'Active (> 90 Days)'
              WHEN expiry_status = 'expiring_30' THEN 'Renewals Due (<= 30 Days)'
              WHEN expiry_status = 'expiring_60' THEN 'Expiring in 31-60 Days'
              WHEN expiry_status = 'expiring_90' THEN 'Expiring in 61-90 Days'
              WHEN expiry_status = 'expired' THEN 'Expired Contracts'
              ELSE 'Other'
            END as label,
            COUNT(*)::int as count,
            COALESCE(SUM(mrr), 0)::numeric as value,
            CASE 
              WHEN expiry_status = 'active' THEN '#10b981'
              WHEN expiry_status = 'expiring_30' THEN '#f97316'
              WHEN expiry_status = 'expiring_60' THEN '#f59e0b'
              WHEN expiry_status = 'expiring_90' THEN '#3b82f6'
              WHEN expiry_status = 'expired' THEN '#ef4444'
              ELSE '#94a3b8'
            END as color
          FROM pg_temp._rec_contracts
          GROUP BY expiry_status
          ORDER BY 
            CASE 
              WHEN expiry_status = 'expiring_30' THEN 1
              WHEN expiry_status = 'expiring_60' THEN 2
              WHEN expiry_status = 'expiring_90' THEN 3
              WHEN expiry_status = 'active' THEN 4
              WHEN expiry_status = 'expired' THEN 5
              ELSE 6
            END
        ) sub;

        -- Billing Cycle Breakdown
        SELECT jsonb_agg(sub) INTO cycle_breakdown_data FROM (
          SELECT 
            INITCAP(REPLACE(billing_cycle, '_', '-')) as label,
            COUNT(*)::int as count,
            COALESCE(SUM(cycle_amount), 0)::numeric as total_cycle_amount,
            COALESCE(SUM(mrr), 0)::numeric as total_mrr,
            COALESCE(SUM(arr), 0)::numeric as total_arr
          FROM pg_temp._rec_contracts
          GROUP BY billing_cycle
          ORDER BY total_mrr DESC
        ) sub;

        -- Offering Type Mix (Products vs Services)
        SELECT jsonb_agg(sub) INTO offering_mix_data FROM (
          SELECT 
            item_type as label,
            COUNT(*)::int as count,
            COALESCE(SUM(mrr), 0)::numeric as value
          FROM pg_temp._rec_contracts
          GROUP BY item_type
          ORDER BY value DESC
        ) sub;

        -- Upcoming Expiries by Month (Next 12 months)
        SELECT jsonb_agg(sub) INTO upcoming_expiries_data FROM (
          SELECT 
            TO_CHAR(contract_end_date, 'Mon YYYY') as label,
            DATE_TRUNC('month', contract_end_date) as month_date,
            COUNT(*)::int as count,
            COALESCE(SUM(mrr), 0)::numeric as value
          FROM pg_temp._rec_contracts
          WHERE contract_end_date IS NOT NULL 
            AND contract_end_date >= CURRENT_DATE
            AND contract_end_date <= CURRENT_DATE + interval '12 months'
          GROUP BY TO_CHAR(contract_end_date, 'Mon YYYY'), DATE_TRUNC('month', contract_end_date)
          ORDER BY month_date ASC
        ) sub;

        -- Contracts List (Filtered by p_status if provided)
        SELECT jsonb_agg(to_jsonb(c)) INTO contracts_data FROM (
          SELECT * FROM pg_temp._rec_contracts
          WHERE (
            p_status IS NULL OR p_status = '' OR p_status = 'all'
            OR (p_status = 'active' AND expiry_status = 'active')
            OR (p_status = 'expiring_30' AND expiry_status = 'expiring_30')
            OR (p_status = 'expiring_60' AND expiry_status = 'expiring_60')
            OR (p_status = 'expiring_90' AND expiry_status = 'expiring_90')
            OR (p_status = 'expired' AND expiry_status = 'expired')
          )
          ORDER BY 
            CASE 
              WHEN expiry_status = 'expiring_30' THEN 1
              WHEN expiry_status = 'expiring_60' THEN 2
              WHEN expiry_status = 'expiring_90' THEN 3
              WHEN expiry_status = 'active' THEN 4
              ELSE 5
            END,
            days_until_expiry ASC
          LIMIT 500
        ) c;

        -- Automated Insights
        SELECT jsonb_agg(txt) INTO insights_data FROM (
          SELECT 
            'Total Active MRR is ₹' || COALESCE(TO_CHAR((kpis_data->>'total_mrr')::numeric, 'FM99,99,999.00'), '0') || ' across ' || (kpis_data->>'active_contracts') || ' active contracts.' as txt
          UNION ALL
          SELECT 
            (kpis_data->>'expiring_30_count') || ' contracts are expiring within the next 30 days (₹' || COALESCE(TO_CHAR((kpis_data->>'expiring_30_mrr')::numeric, 'FM99,99,999.00'), '0') || ' MRR at risk).' as txt
          WHERE (kpis_data->>'expiring_30_count')::int > 0
          UNION ALL
          SELECT 
            (kpis_data->>'expired_count') || ' contracts have passed their end date and require renewal follow-up.' as txt
          WHERE (kpis_data->>'expired_count')::int > 0
        ) ins;

        DROP TABLE IF EXISTS pg_temp._rec_contracts;

        result := jsonb_build_object(
          'kpis', COALESCE(kpis_data, jsonb_build_object(
            'total_contracts', 0, 'active_contracts', 0, 'total_mrr', 0, 'total_arr', 0, 'total_tcv', 0,
            'expiring_30_count', 0, 'expiring_30_mrr', 0, 'expiring_60_count', 0, 'expiring_90_count', 0,
            'expired_count', 0, 'expired_mrr', 0, 'won_contracts', 0, 'open_contracts', 0
          )),
          'status_mix', COALESCE(status_mix_data, '[]'::jsonb),
          'cycle_breakdown', COALESCE(cycle_breakdown_data, '[]'::jsonb),
          'offering_mix', COALESCE(offering_mix_data, '[]'::jsonb),
          'upcoming_expiries', COALESCE(upcoming_expiries_data, '[]'::jsonb),
          'contracts', COALESCE(contracts_data, '[]'::jsonb),
          'insights', COALESCE(insights_data, '[]'::jsonb)
        );

        RETURN result;
      END;
      $$;


ALTER FUNCTION public.fn_get_report_recurring_contracts(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_cycle character varying, p_status character varying, p_product_type character varying, p_search character varying, p_tenant_id integer, p_organization character varying) OWNER TO crm_saas_app;

--
-- TOC entry 541 (class 1255 OID 114451)
-- Name: fn_get_report_sales_reps(timestamp with time zone, timestamp with time zone, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_sales_reps(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_user character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      revenue_mix_data jsonb;
      win_rate_mix_data jsonb;
      reps_data jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._rep_stats;
      CREATE TEMP TABLE _rep_stats AS
      WITH user_base AS (
        SELECT u.id, u.name, u.email
        FROM users u
        WHERE (p_user IS NULL OR p_user = '' OR u.id::text = p_user OR u.name ILIKE '%' || p_user || '%')
      ),
      user_leads AS (
        SELECT 
          l.user_id,
          COUNT(*)::int as total_leads,
          COUNT(*) FILTER (WHERE l.outcome = 'won')::int as won_leads,
          COUNT(*) FILTER (WHERE l.outcome = 'lost')::int as lost_leads,
          COUNT(*) FILTER (WHERE l.outcome = 'open')::int as open_leads,
          COALESCE(SUM(l.lead_value) FILTER (WHERE l.outcome = 'won'), 0)::numeric as won_value,
          COALESCE(SUM(l.lead_value) FILTER (WHERE l.outcome = 'open'), 0)::numeric as open_value,
          AVG(CASE WHEN l.outcome = 'won' AND l.closed_at IS NOT NULL THEN EXTRACT(EPOCH FROM (l.closed_at - l.created_at))/86400.0 ELSE NULL END) as avg_days_to_close
        FROM v_lead_report l
        WHERE l.user_id IS NOT NULL
          AND (p_from IS NULL OR l.created_at >= p_from)
          AND (p_to IS NULL OR l.created_at <= p_to + interval '1 day')
        GROUP BY l.user_id
      ),
      user_activities AS (
        SELECT 
          a.user_id,
          COUNT(*)::int as total_activities,
          COUNT(*) FILTER (WHERE a.is_done = true)::int as completed_activities,
          COUNT(*) FILTER (WHERE a.is_done = false AND COALESCE(a.schedule_to, a.schedule_from) < now())::int as overdue_activities
        FROM activities a
        WHERE a.user_id IS NOT NULL
          AND (p_from IS NULL OR COALESCE(a.schedule_from, a.created_at) >= p_from)
          AND (p_to IS NULL OR COALESCE(a.schedule_from, a.created_at) <= p_to + interval '1 day')
        GROUP BY a.user_id
      ),
      user_quotes AS (
        SELECT 
          q.user_id,
          COUNT(*)::int as total_quotes,
          COALESCE(SUM(q.grand_total), 0)::numeric as total_quote_value,
          COALESCE(SUM(q.grand_total) FILTER (WHERE q.quote_status = 'Accepted'), 0)::numeric as accepted_quote_value
        FROM quotes q
        WHERE q.user_id IS NOT NULL
          AND (p_from IS NULL OR q.created_at >= p_from)
          AND (p_to IS NULL OR q.created_at <= p_to + interval '1 day')
        GROUP BY q.user_id
      )
      SELECT 
        ub.id as user_id,
        ub.name as rep_name,
        ub.email,
        COALESCE(ul.total_leads, 0) as total_leads,
        COALESCE(ul.won_leads, 0) as won_leads,
        COALESCE(ul.lost_leads, 0) as lost_leads,
        COALESCE(ul.open_leads, 0) as open_leads,
        COALESCE(ul.won_value, 0) as won_value,
        COALESCE(ul.open_value, 0) as open_value,
        CASE 
          WHEN COALESCE(ul.total_leads, 0) > 0 
          THEN ROUND((COALESCE(ul.won_leads, 0)::numeric / ul.total_leads::numeric) * 100.0, 1) 
          ELSE 0 
        END as win_rate,
        ROUND(COALESCE(ul.avg_days_to_close, 0), 1) as avg_cycle_days,
        COALESCE(ua.total_activities, 0) as total_activities,
        COALESCE(ua.completed_activities, 0) as completed_activities,
        COALESCE(ua.overdue_activities, 0) as overdue_activities,
        COALESCE(uq.total_quotes, 0) as total_quotes,
        COALESCE(uq.total_quote_value, 0) as total_quote_value,
        COALESCE(uq.accepted_quote_value, 0) as accepted_quote_value
      FROM user_base ub
      LEFT JOIN user_leads ul ON ul.user_id = ub.id
      LEFT JOIN user_activities ua ON ua.user_id = ub.id
      LEFT JOIN user_quotes uq ON uq.user_id = ub.id
      WHERE (p_user IS NOT NULL AND p_user != '')
         OR (COALESCE(ul.total_leads, 0) > 0 
          OR COALESCE(ua.total_activities, 0) > 0 
          OR COALESCE(uq.total_quotes, 0) > 0);

      SELECT jsonb_build_object(
        'total_active_reps', COUNT(*),
        'team_won_revenue', COALESCE(SUM(won_value), 0),
        'team_open_pipeline', COALESCE(SUM(open_value), 0),
        'team_win_rate', CASE WHEN SUM(total_leads) > 0 THEN ROUND((SUM(won_leads)::numeric / SUM(total_leads)::numeric) * 100.0, 1) ELSE 0 END,
        'total_team_activities', COALESCE(SUM(total_activities), 0),
        'top_performer_name', COALESCE((SELECT rep_name FROM _rep_stats ORDER BY won_value DESC, won_leads DESC LIMIT 1), '—')
      ) INTO kpis_data
      FROM _rep_stats;

      SELECT jsonb_agg(sub) INTO revenue_mix_data FROM (
        SELECT rep_name as label, won_value as value, won_leads as count
        FROM _rep_stats
        WHERE won_value > 0
        ORDER BY won_value DESC
        LIMIT 10
      ) sub;

      SELECT jsonb_agg(sub) INTO win_rate_mix_data FROM (
        SELECT rep_name as label, win_rate as value, total_leads as count
        FROM _rep_stats
        WHERE total_leads > 0
        ORDER BY win_rate DESC
        LIMIT 10
      ) sub;

      SELECT jsonb_agg(to_jsonb(f)) INTO reps_data FROM (
        SELECT * FROM _rep_stats
        ORDER BY won_value DESC, total_leads DESC
      ) f;

      DROP TABLE IF EXISTS pg_temp._rep_stats;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'revenue_by_rep', COALESCE(revenue_mix_data, '[]'::jsonb),
        'win_rate_by_rep', COALESCE(win_rate_mix_data, '[]'::jsonb),
        'reps', COALESCE(reps_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_sales_reps(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying) OWNER TO crm_saas_app;

--
-- TOC entry 681 (class 1255 OID 114453)
-- Name: fn_get_report_sales_reps(timestamp with time zone, timestamp with time zone, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_sales_reps(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_tenant_id integer) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
        SELECT public.fn_get_report_sales_reps(p_from, p_to, p_user);
      $$;


ALTER FUNCTION public.fn_get_report_sales_reps(p_from timestamp with time zone, p_to timestamp with time zone, p_user character varying, p_tenant_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 790 (class 1255 OID 114454)
-- Name: fn_get_report_stale_leads(timestamp with time zone, timestamp with time zone, character varying, character varying, integer, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_stale_leads(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner character varying DEFAULT NULL::character varying, p_pipeline character varying DEFAULT NULL::character varying, p_stale_days integer DEFAULT 14, p_flag character varying DEFAULT NULL::character varying, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      issues_by_type_data jsonb;
      issues_by_owner_data jsonb;
      leads_data jsonb;
      v_stale_limit int;
    BEGIN
      v_stale_limit := COALESCE(p_stale_days, 14);

      DROP TABLE IF EXISTS pg_temp._stale_calc;
      CREATE TEMP TABLE _stale_calc AS
      WITH lead_touches AS (
        SELECT 
          la.lead_id,
          MAX(a.completed_at) FILTER (WHERE a.is_done = true) as last_completed,
          MAX(COALESCE(a.schedule_from, a.created_at)) FILTER (WHERE a.is_done = true) as last_done_touch,
          MIN(a.schedule_from) FILTER (WHERE a.is_done = false AND a.schedule_from >= now()) as next_scheduled_activity
        FROM lead_activities la
        JOIN activities a ON a.id = la.activity_id
        GROUP BY la.lead_id
      ),
      lead_items_count AS (
        SELECT lead_id, COUNT(*) as items_count
        FROM lead_products
        GROUP BY lead_id
      )
      SELECT 
        l.id as lead_id,
        l.title as lead_title,
        COALESCE(l.organization_name, 'Direct Client') as organization_name,
        COALESCE(l.person_name, '') as person_name,
        COALESCE(l.owner_name, 'Unassigned') as owner_name,
        l.user_id,
        COALESCE(l.pipeline_name, 'Default Pipeline') as pipeline_name,
        l.stage_name,
        COALESCE(l.lead_value, 0)::numeric as lead_value,
        l.expected_close_date,
        l.created_at,
        l.updated_at,
        COALESCE(lt.last_completed, lt.last_done_touch) as last_activity_at,
        lt.next_scheduled_activity,
        ROUND(EXTRACT(EPOCH FROM (now() - COALESCE(lt.last_completed, lt.last_done_touch, l.created_at))) / 86400.0, 0)::int as days_idle,
        COALESCE(lic.items_count, 0)::int as items_count,
        -- Issue flags array
        ARRAY_REMOVE(ARRAY[
          CASE WHEN lt.next_scheduled_activity IS NULL THEN 'No next step' ELSE NULL END,
          CASE WHEN (COALESCE(lt.last_completed, lt.last_done_touch) IS NULL OR EXTRACT(EPOCH FROM (now() - COALESCE(lt.last_completed, lt.last_done_touch, l.created_at))) / 86400.0 > v_stale_limit) THEN 'No recent activity' ELSE NULL END,
          CASE WHEN (l.expected_close_date IS NOT NULL AND l.expected_close_date < CURRENT_DATE) THEN 'Past close date' ELSE NULL END,
          CASE WHEN (l.lead_source_id IS NULL OR l.person_id IS NULL OR COALESCE(lic.items_count, 0) = 0) THEN 'Missing details' ELSE NULL END
        ], NULL) as issue_flags
      FROM v_lead_report l
      LEFT JOIN lead_touches lt ON lt.lead_id = l.id
      LEFT JOIN lead_items_count lic ON lic.lead_id = l.id
      WHERE l.outcome = 'open'
        AND (p_from IS NULL OR l.created_at >= p_from)
        AND (p_to IS NULL OR l.created_at <= p_to + interval '1 day')
        AND (p_owner IS NULL OR p_owner = '' OR l.user_id::text = p_owner OR l.owner_name ILIKE p_owner)
        AND (p_pipeline IS NULL OR p_pipeline = '' OR l.lead_pipeline_id::text = p_pipeline OR l.pipeline_name ILIKE p_pipeline)
        AND (p_search IS NULL OR p_search = '' OR l.title ILIKE '%' || p_search || '%' OR COALESCE(l.organization_name, '') ILIKE '%' || p_search || '%');

      -- Filtered rows by specific flag if selected
      DROP TABLE IF EXISTS pg_temp._filtered_stale;
      CREATE TEMP TABLE _filtered_stale AS
      SELECT * FROM _stale_calc
      WHERE (p_flag IS NULL OR p_flag = '' OR p_flag = ANY(issue_flags));

      -- KPIs
      SELECT jsonb_build_object(
        'total_open_leads', COUNT(*),
        'total_open_value', COALESCE(SUM(lead_value), 0),
        'leads_with_issues_count', COUNT(*) FILTER (WHERE array_length(issue_flags, 1) > 0),
        'leads_with_issues_value', COALESCE(SUM(lead_value) FILTER (WHERE array_length(issue_flags, 1) > 0), 0),
        'no_next_step_count', COUNT(*) FILTER (WHERE 'No next step' = ANY(issue_flags)),
        'no_recent_activity_count', COUNT(*) FILTER (WHERE 'No recent activity' = ANY(issue_flags)),
        'past_close_date_count', COUNT(*) FILTER (WHERE 'Past close date' = ANY(issue_flags)),
        'missing_details_count', COUNT(*) FILTER (WHERE 'Missing details' = ANY(issue_flags)),
        'stale_threshold_days', v_stale_limit
      ) INTO kpis_data
      FROM _stale_calc;

      -- Issues by Type
      SELECT jsonb_agg(sub) INTO issues_by_type_data FROM (
        SELECT 'No next step' as label, COUNT(*)::int as count, '#ef4444' as color FROM _stale_calc WHERE 'No next step' = ANY(issue_flags)
        UNION ALL
        SELECT 'No recent activity' as label, COUNT(*)::int as count, '#f59e0b' as color FROM _stale_calc WHERE 'No recent activity' = ANY(issue_flags)
        UNION ALL
        SELECT 'Past close date' as label, COUNT(*)::int as count, '#b05fa8' as color FROM _stale_calc WHERE 'Past close date' = ANY(issue_flags)
        UNION ALL
        SELECT 'Missing details' as label, COUNT(*)::int as count, '#64748b' as color FROM _stale_calc WHERE 'Missing details' = ANY(issue_flags)
      ) sub;

      -- Issues by Owner (Stacked)
      SELECT jsonb_agg(sub) INTO issues_by_owner_data FROM (
        SELECT 
          owner_name as label,
          COUNT(*) FILTER (WHERE 'No next step' = ANY(issue_flags))::int as no_next_step,
          COUNT(*) FILTER (WHERE 'No recent activity' = ANY(issue_flags))::int as no_recent_activity,
          COUNT(*) FILTER (WHERE 'Past close date' = ANY(issue_flags))::int as past_close_date,
          COUNT(*) FILTER (WHERE 'Missing details' = ANY(issue_flags))::int as missing_details,
          COUNT(*)::int as total_issues
        FROM _stale_calc
        WHERE array_length(issue_flags, 1) > 0
        GROUP BY owner_name
        ORDER BY total_issues DESC
        LIMIT 10
      ) sub;

      -- Leads Table
      SELECT jsonb_agg(to_jsonb(f)) INTO leads_data FROM (
        SELECT 
          lead_id,
          lead_title,
          organization_name,
          person_name,
          owner_name,
          pipeline_name,
          stage_name,
          lead_value,
          expected_close_date,
          last_activity_at,
          next_scheduled_activity,
          days_idle,
          issue_flags,
          (array_length(issue_flags, 1) IS NULL OR array_length(issue_flags, 1) = 0) as is_healthy
        FROM _filtered_stale
        ORDER BY array_length(issue_flags, 1) DESC NULLS LAST, lead_value DESC
        LIMIT 300
      ) f;

      DROP TABLE IF EXISTS pg_temp._filtered_stale;
      DROP TABLE IF EXISTS pg_temp._stale_calc;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'issues_by_type', COALESCE(issues_by_type_data, '[]'::jsonb),
        'issues_by_owner', COALESCE(issues_by_owner_data, '[]'::jsonb),
        'leads', COALESCE(leads_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_stale_leads(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_pipeline character varying, p_stale_days integer, p_flag character varying, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 545 (class 1255 OID 114456)
-- Name: fn_get_report_win_loss(timestamp with time zone, timestamp with time zone, character varying, character varying, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_report_win_loss(p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone, p_owner character varying DEFAULT NULL::character varying, p_source character varying DEFAULT NULL::character varying, p_pipeline character varying DEFAULT NULL::character varying, p_deal_type character varying DEFAULT NULL::character varying, p_search character varying DEFAULT NULL::character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      result jsonb;
      kpis_data jsonb;
      deal_types_data jsonb;
      lost_reasons_data jsonb;
      sources_data jsonb;
      deal_size_data jsonb;
      closed_deals_data jsonb;
      insights_data jsonb;
    BEGIN
      DROP TABLE IF EXISTS pg_temp._closed_leads;
      CREATE TEMP TABLE _closed_leads AS
      WITH lead_kinds AS (
        SELECT 
          l.id as lead_id,
          CASE 
            WHEN COUNT(p.id) FILTER (WHERE COALESCE(p.type, 'Product') = 'Product') > 0 
             AND COUNT(p.id) FILTER (WHERE p.type = 'Service') > 0 THEN 'Product + Service'
            WHEN COUNT(p.id) FILTER (WHERE p.type = 'Service') > 0 THEN 'Service only'
            WHEN COUNT(p.id) FILTER (WHERE COALESCE(p.type, 'Product') = 'Product') > 0 THEN 'Product only'
            ELSE 'No items'
          END as deal_type
        FROM v_lead_report l
        LEFT JOIN lead_products lp ON lp.lead_id = l.id
        LEFT JOIN products p ON p.id = lp.product_id
        GROUP BY l.id
      )
      SELECT 
        l.id as lead_id,
        l.title as lead_title,
        COALESCE(l.organization_name, 'Direct Client') as organization_name,
        COALESCE(l.owner_name, 'Unassigned') as owner_name,
        COALESCE(l.source_name, 'Not specified') as source_name,
        COALESCE(l.pipeline_name, 'Default Pipeline') as pipeline_name,
        l.stage_name,
        l.outcome,
        COALESCE(l.lead_value, 0)::numeric as lead_value,
        COALESCE(l.lost_reason, 'No reason specified') as lost_reason,
        l.created_at,
        COALESCE(l.closed_at, l.updated_at) as closed_at,
        ROUND(EXTRACT(EPOCH FROM (COALESCE(l.closed_at, l.updated_at) - l.created_at)) / 86400.0, 1)::numeric as cycle_days,
        lk.deal_type
      FROM v_lead_report l
      JOIN lead_kinds lk ON lk.lead_id = l.id
      WHERE l.outcome IN ('won', 'lost')
        AND (p_from IS NULL OR COALESCE(l.closed_at, l.created_at) >= p_from)
        AND (p_to IS NULL OR COALESCE(l.closed_at, l.created_at) <= p_to + interval '1 day')
        AND (p_owner IS NULL OR p_owner = '' OR l.user_id::text = p_owner OR l.owner_name ILIKE p_owner)
        AND (p_source IS NULL OR p_source = '' OR l.lead_source_id::text = p_source OR l.source_name ILIKE p_source)
        AND (p_pipeline IS NULL OR p_pipeline = '' OR l.lead_pipeline_id::text = p_pipeline OR l.pipeline_name ILIKE p_pipeline)
        AND (p_deal_type IS NULL OR p_deal_type = '' OR lk.deal_type ILIKE p_deal_type)
        AND (p_search IS NULL OR p_search = '' OR l.title ILIKE '%' || p_search || '%' OR COALESCE(l.organization_name, '') ILIKE '%' || p_search || '%');

      -- KPIs
      SELECT jsonb_build_object(
        'total_closed', COUNT(*),
        'won_count', COUNT(*) FILTER (WHERE outcome = 'won'),
        'won_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0),
        'lost_count', COUNT(*) FILTER (WHERE outcome = 'lost'),
        'lost_value', COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'lost'), 0),
        'win_rate_deals', CASE WHEN COUNT(*) > 0 THEN ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*)::numeric) * 100.0, 1) ELSE 0 END,
        'win_rate_value', CASE WHEN SUM(lead_value) > 0 THEN ROUND((COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0) / SUM(lead_value)::numeric) * 100.0, 1) ELSE 0 END,
        'avg_won_deal', CASE WHEN COUNT(*) FILTER (WHERE outcome = 'won') > 0 THEN ROUND(COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0) / COUNT(*) FILTER (WHERE outcome = 'won'), 0) ELSE 0 END,
        'avg_sales_cycle_days', CASE WHEN COUNT(*) FILTER (WHERE outcome = 'won') > 0 THEN ROUND(AVG(cycle_days) FILTER (WHERE outcome = 'won'), 1) ELSE 0 END
      ) INTO kpis_data
      FROM _closed_leads;

      -- Win rate by deal type
      SELECT jsonb_agg(sub) INTO deal_types_data FROM (
        SELECT 
          deal_type,
          COUNT(*)::int as total_deals,
          COUNT(*) FILTER (WHERE outcome = 'won')::int as won_deals,
          COUNT(*) FILTER (WHERE outcome = 'lost')::int as lost_deals,
          CASE WHEN COUNT(*) > 0 THEN ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*)::numeric) * 100.0, 1) ELSE 0 END as win_rate,
          COALESCE(SUM(lead_value) FILTER (WHERE outcome = 'won'), 0)::numeric as won_value,
          CASE WHEN COUNT(*) FILTER (WHERE outcome = 'won') > 0 THEN ROUND(AVG(lead_value) FILTER (WHERE outcome = 'won'), 0) ELSE 0 END as avg_won_value,
          ROUND(COALESCE(AVG(cycle_days) FILTER (WHERE outcome = 'won'), 0), 1) as avg_cycle_days
        FROM _closed_leads
        GROUP BY deal_type
        ORDER BY won_deals DESC, total_deals DESC
      ) sub;

      -- Why we lose (Lost reasons)
      SELECT jsonb_agg(sub) INTO lost_reasons_data FROM (
        SELECT 
          lost_reason as label,
          COUNT(*)::int as count,
          COALESCE(SUM(lead_value), 0)::numeric as value
        FROM _closed_leads
        WHERE outcome = 'lost'
        GROUP BY lost_reason
        ORDER BY value DESC, count DESC
      ) sub;

      -- Win rate by source
      SELECT jsonb_agg(sub) INTO sources_data FROM (
        SELECT 
          source_name as label,
          COUNT(*)::int as count,
          COUNT(*) FILTER (WHERE outcome = 'won')::int as won_count,
          CASE WHEN COUNT(*) > 0 THEN ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*)::numeric) * 100.0, 1) ELSE 0 END as value
        FROM _closed_leads
        GROUP BY source_name
        ORDER BY won_count DESC, count DESC
        LIMIT 10
      ) sub;

      -- Win rate by deal size bands
      SELECT jsonb_agg(sub) INTO deal_size_data FROM (
        WITH bands AS (
          SELECT 
            CASE 
              WHEN lead_value < 200000 THEN 'Under ₹2 L'
              WHEN lead_value < 500000 THEN '₹2–5 L'
              WHEN lead_value < 1000000 THEN '₹5–10 L'
              ELSE '₹10 L and above'
            END as size_band,
            outcome,
            lead_value,
            CASE 
              WHEN lead_value < 200000 THEN 1
              WHEN lead_value < 500000 THEN 2
              WHEN lead_value < 1000000 THEN 3
              ELSE 4
            END as sort_order
          FROM _closed_leads
        )
        SELECT 
          size_band as label,
          COUNT(*)::int as count,
          COUNT(*) FILTER (WHERE outcome = 'won')::int as won_count,
          CASE WHEN COUNT(*) > 0 THEN ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*)::numeric) * 100.0, 1) ELSE 0 END as value
        FROM bands
        GROUP BY size_band, sort_order
        ORDER BY sort_order ASC
      ) sub;

      -- Closed deals details
      SELECT jsonb_agg(to_jsonb(f)) INTO closed_deals_data FROM (
        SELECT * FROM _closed_leads
        ORDER BY closed_at DESC
        LIMIT 500
      ) f;

      -- Key analytical insights
      SELECT jsonb_agg(txt) INTO insights_data FROM (
        SELECT 
          'Top winning deal type is ' || deal_type || ' with ' || win_rate || '% win rate (' || won_deals || ' won of ' || total_deals || ' deals).' as txt
        FROM (
          SELECT deal_type, COUNT(*) as total_deals, COUNT(*) FILTER (WHERE outcome = 'won') as won_deals,
                 ROUND((COUNT(*) FILTER (WHERE outcome = 'won')::numeric / COUNT(*)::numeric) * 100.0, 1) as win_rate
          FROM _closed_leads
          GROUP BY deal_type
          HAVING COUNT(*) >= 1
          ORDER BY win_rate DESC LIMIT 1
        ) d
        UNION ALL
        SELECT 
          'Biggest reason for lost deals is "' || lost_reason || '", accounting for ₹' || TO_CHAR(total_lost_val, 'FM99,99,99,999') || ' across ' || lost_cnt || ' deals.' as txt
        FROM (
          SELECT lost_reason, COUNT(*) as lost_cnt, SUM(lead_value) as total_lost_val
          FROM _closed_leads
          WHERE outcome = 'lost'
          GROUP BY lost_reason
          ORDER BY total_lost_val DESC LIMIT 1
        ) l
      ) ins;

      DROP TABLE IF EXISTS pg_temp._closed_leads;

      result := jsonb_build_object(
        'kpis', kpis_data,
        'deal_types', COALESCE(deal_types_data, '[]'::jsonb),
        'lost_reasons', COALESCE(lost_reasons_data, '[]'::jsonb),
        'win_rate_by_source', COALESCE(sources_data, '[]'::jsonb),
        'win_rate_by_deal_size', COALESCE(deal_size_data, '[]'::jsonb),
        'insights', COALESCE(insights_data, '[]'::jsonb),
        'deals', COALESCE(closed_deals_data, '[]'::jsonb)
      );

      RETURN result;
    END;
    $$;


ALTER FUNCTION public.fn_get_report_win_loss(p_from timestamp with time zone, p_to timestamp with time zone, p_owner character varying, p_source character varying, p_pipeline character varying, p_deal_type character varying, p_search character varying) OWNER TO crm_saas_app;

--
-- TOC entry 570 (class 1255 OID 99499)
-- Name: fn_get_required_attributes(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_required_attributes(p_entity_type text) RETURNS TABLE(code character varying, name character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    AS $$
        SELECT code, name FROM public.attributes WHERE entity_type = p_entity_type AND is_required = true;
    $$;


ALTER FUNCTION public.fn_get_required_attributes(p_entity_type text) OWNER TO crm_saas_app;

--
-- TOC entry 693 (class 1255 OID 99500)
-- Name: fn_get_role_parent_id(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_role_parent_id(p_role_id integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
      DECLARE
        v_parent_id INT;
      BEGIN
        SELECT parent_role_id INTO v_parent_id FROM roles WHERE id = p_role_id;
        RETURN v_parent_id;
      END;
      $$;


ALTER FUNCTION public.fn_get_role_parent_id(p_role_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 815 (class 1255 OID 129324)
-- Name: fn_get_saas_tenant_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_saas_tenant_for_impersonation(p_tenant_id bigint) RETURNS TABLE(id bigint, name text, slug text, domain text, status text, settings jsonb, subscription_expiry_date timestamp with time zone)
    LANGUAGE sql STABLE
    AS $$
      SELECT t.id,
             t.name::TEXT,
             t.slug::TEXT,
             t.domain::TEXT,
             t.status::TEXT,
             t.settings,
             COALESCE(sub.ends_at, (t.settings->>'subscription_expiry_date')::timestamptz) AS subscription_expiry_date
        FROM public.saas_tenants t
        LEFT JOIN (
          SELECT DISTINCT ON (tenant_id) tenant_id, ends_at
            FROM public.platform_subscriptions
           ORDER BY tenant_id, id DESC
        ) sub ON sub.tenant_id = t.id
       WHERE t.id = p_tenant_id;
    $$;


ALTER FUNCTION public.fn_get_saas_tenant_for_impersonation(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 785 (class 1255 OID 99501)
-- Name: fn_get_template_activity_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_template_activity_context(p_activity_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', a.id,
        'title', a.title,
        'type', a.type,
        'comment', a.comment,
        'schedule_from', a.schedule_from,
        'schedule_to', a.schedule_to,
        'location', a.location,
        'is_done', a.is_done,
        'user_id', a.user_id,
        'created_at', a.created_at,
        'updated_at', a.updated_at,
        'user_name', u.name,
        'user_email', u.email
    ) INTO v_result
    FROM activities a
    LEFT JOIN users u ON u.id = a.user_id
    WHERE a.id = p_activity_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_template_activity_context(p_activity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 548 (class 1255 OID 99502)
-- Name: fn_get_template_lead_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_template_lead_context(p_lead_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', l.id,
        'title', l.title,
        'description', l.description,
        'lead_value', l.lead_value,
        'status', l.status,
        'user_id', l.user_id,
        'person_id', l.person_id,
        'organization_id', l.organization_id,
        'lead_pipeline_id', l.lead_pipeline_id,
        'lead_pipeline_stage_id', l.lead_pipeline_stage_id,
        'lead_source_id', l.lead_source_id,
        'lead_type_id', l.lead_type_id,
        'expected_close_date', l.expected_close_date,
        'created_at', l.created_at,
        'updated_at', l.updated_at,
        'person_name', p.name,
        'person_emails', p.emails,
        'person_contact_numbers', p.contact_numbers,
        'organization_name', o.name,
        'user_name', u.name,
        'user_email', u.email,
        'stage_name', s.name,
        'source_name', src.name,
        'pipeline_name', pipe.name,
        'type_name', lt.name
    ) INTO v_result
    FROM leads l
    LEFT JOIN persons p ON p.id = l.person_id
    LEFT JOIN organizations o ON o.id = l.organization_id
    LEFT JOIN users u ON u.id = l.user_id
    LEFT JOIN lead_pipeline_stages s ON s.id = l.lead_pipeline_stage_id
    LEFT JOIN lead_sources src ON src.id = l.lead_source_id
    LEFT JOIN lead_pipelines pipe ON pipe.id = l.lead_pipeline_id
    LEFT JOIN lead_types lt ON lt.id = l.lead_type_id
    WHERE l.id = p_lead_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_template_lead_context(p_lead_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 598 (class 1255 OID 99503)
-- Name: fn_get_template_organization_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_template_organization_context(p_org_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', o.id,
        'name', o.name,
        'address', o.address,
        'created_at', o.created_at,
        'updated_at', o.updated_at
    ) INTO v_result
    FROM organizations o
    WHERE o.id = p_org_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.fn_get_template_organization_context(p_org_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 578 (class 1255 OID 99504)
-- Name: fn_get_template_product_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_template_product_context(p_product_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
        v_result JSONB;
    BEGIN
        SELECT jsonb_build_object(
            'id', pr.id,
            'sku', pr.sku,
            'name', pr.name,
            'description', pr.description,
            'price', pr.price,
            'quantity', pr.quantity,
            'created_at', pr.created_at,
            'updated_at', pr.updated_at
        ) INTO v_result
        FROM products pr
        WHERE pr.id = p_product_id;

        RETURN v_result;
    END;
    $$;


ALTER FUNCTION public.fn_get_template_product_context(p_product_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 666 (class 1255 OID 99505)
-- Name: fn_get_template_quote_context(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_template_quote_context(p_quote_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
        v_result JSONB;
    BEGIN
        SELECT jsonb_build_object(
            'id', q.id,
            'subject', q.subject,
            'description', q.description,
            'grand_total', q.grand_total,
            'sub_total', q.sub_total,
            'discount_amount', q.discount_amount,
            'tax_amount', q.tax_amount,
            'expired_at', q.expired_at,
            'billing_address', q.billing_address,
            'shipping_address', q.shipping_address,
            'user_id', q.user_id,
            'person_id', q.person_id,
            'lead_id', q.lead_id,
            'created_at', q.created_at,
            'updated_at', q.updated_at,
            'user_name', u.name,
            'user_email', u.email,
            'items', COALESCE((
                SELECT jsonb_agg(jsonb_build_object(
                    'id', qi.id,
                    'name', qi.name,
                    'sku', qi.sku,
                    'quantity', qi.quantity,
                    'price', qi.price,
                    'total', qi.total
                ) ORDER BY qi.id ASC)
                FROM quote_items qi
                WHERE qi.quote_id = q.id
            ), '[]'::jsonb)
        ) INTO v_result
        FROM quotes q
        LEFT JOIN users u ON u.id = q.user_id
        WHERE q.id = p_quote_id;

        RETURN v_result;
    END;
    $$;


ALTER FUNCTION public.fn_get_template_quote_context(p_quote_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 617 (class 1255 OID 129326)
-- Name: fn_get_tenant_admin_user_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_tenant_admin_user_for_impersonation(p_tenant_id bigint) RETURNS TABLE(id bigint, name text, email text, tenant_id bigint, role_id bigint, role_name text)
    LANGUAGE sql STABLE
    AS $$
      SELECT u.id::BIGINT,
             u.name::TEXT,
             u.email::TEXT,
             u.tenant_id::BIGINT,
             u.role_id::BIGINT,
             r.name::TEXT AS role_name
        FROM public.users u
        LEFT JOIN public.roles r ON r.id = u.role_id
       WHERE u.tenant_id = p_tenant_id
       ORDER BY CASE WHEN LOWER(COALESCE(r.name, '')) IN ('admin', 'administrator') THEN 0 ELSE 1 END,
                CASE WHEN u.status = true THEN 0 ELSE 1 END,
                u.id ASC
       LIMIT 1;
    $$;


ALTER FUNCTION public.fn_get_tenant_admin_user_for_impersonation(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 739 (class 1255 OID 99506)
-- Name: fn_get_total_persons_count(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_total_persons_count() RETURNS integer
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_count integer;
      BEGIN
          SELECT COUNT(*)::integer INTO v_count FROM persons;
          RETURN v_count;
      END;
      $$;


ALTER FUNCTION public.fn_get_total_persons_count() OWNER TO crm_saas_app;

--
-- TOC entry 643 (class 1255 OID 99507)
-- Name: fn_get_unread_notification_count(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_unread_notification_count(p_user_id integer DEFAULT NULL::integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*)::INTEGER INTO v_count
    FROM notifications
    WHERE is_read = false
      AND (p_user_id IS NULL OR user_id IS NULL OR user_id = p_user_id);
    RETURN COALESCE(v_count, 0);
END;
$$;


ALTER FUNCTION public.fn_get_unread_notification_count(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 827 (class 1255 OID 129325)
-- Name: fn_get_user_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_user_for_impersonation(p_user_id bigint) RETURNS TABLE(id bigint, name text, email text, tenant_id bigint, tenant_slug text, tenant_name text, tenant_status text, subscription_expiry_date timestamp with time zone, role_name text)
    LANGUAGE sql STABLE
    AS $$
      SELECT u.id::BIGINT,
             u.name::TEXT,
             u.email::TEXT,
             u.tenant_id::BIGINT,
             t.slug::TEXT AS tenant_slug,
             t.name::TEXT AS tenant_name,
             t.status::TEXT AS tenant_status,
             COALESCE(sub.ends_at, (t.settings->>'subscription_expiry_date')::timestamptz) AS subscription_expiry_date,
             r.name::TEXT AS role_name
        FROM public.users u
        LEFT JOIN public.saas_tenants t ON t.id = u.tenant_id
        LEFT JOIN (
          SELECT DISTINCT ON (tenant_id) tenant_id, ends_at
            FROM public.platform_subscriptions
           ORDER BY tenant_id, id DESC
        ) sub ON sub.tenant_id = t.id
        LEFT JOIN public.roles r ON r.id = u.role_id
       WHERE u.id = p_user_id;
    $$;


ALTER FUNCTION public.fn_get_user_for_impersonation(p_user_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 585 (class 1255 OID 99508)
-- Name: fn_get_warehouse_locations(integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_warehouse_locations(p_warehouse_ids integer[]) RETURNS TABLE(id integer, warehouse_id integer, name character varying, created_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
      RETURN QUERY
      SELECT wl.id, wl.warehouse_id, wl.name::character varying, wl.created_at
      FROM public.warehouse_locations wl
      WHERE wl.warehouse_id = ANY(p_warehouse_ids)
      ORDER BY wl.id ASC;
    END;
    $$;


ALTER FUNCTION public.fn_get_warehouse_locations(p_warehouse_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 724 (class 1255 OID 99509)
-- Name: fn_get_warehouse_locations(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_warehouse_locations(p_warehouse_id integer) RETURNS TABLE(id integer, warehouse_id integer, name character varying, created_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
      RETURN QUERY
      SELECT wl.id, wl.warehouse_id, wl.name::character varying, wl.created_at
      FROM public.warehouse_locations wl
      WHERE wl.warehouse_id = p_warehouse_id
      ORDER BY wl.id ASC;
    END;
    $$;


ALTER FUNCTION public.fn_get_warehouse_locations(p_warehouse_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 579 (class 1255 OID 99510)
-- Name: fn_get_warehouse_product_counts(integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_warehouse_product_counts(p_warehouse_ids integer[]) RETURNS TABLE(warehouse_id integer, product_count integer)
    LANGUAGE plpgsql
    AS $$
      BEGIN
          RETURN QUERY
          SELECT pi.warehouse_id, COUNT(DISTINCT pi.product_id)::integer AS product_count
          FROM product_inventories pi
          WHERE pi.warehouse_id = ANY(p_warehouse_ids)
          GROUP BY pi.warehouse_id;
      END;
      $$;


ALTER FUNCTION public.fn_get_warehouse_product_counts(p_warehouse_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 727 (class 1255 OID 99511)
-- Name: fn_get_warehouse_products(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_get_warehouse_products(p_warehouse_id integer) RETURNS TABLE(id integer, sku character varying, name character varying, description character varying, price numeric, quantity integer, in_stock integer, allocated integer, warehouse_location_name character varying)
    LANGUAGE plpgsql
    AS $$
      BEGIN
          RETURN QUERY
          SELECT p.id, p.sku, p.name, p.description, p.price, p.quantity,
                 pi.in_stock, pi.allocated,
                 wl.name::character varying AS warehouse_location_name
          FROM product_inventories pi
          JOIN products p ON p.id = pi.product_id
          LEFT JOIN warehouse_locations wl ON wl.id = pi.warehouse_location_id
          WHERE pi.warehouse_id = p_warehouse_id
          ORDER BY p.name ASC;
      END;
      $$;


ALTER FUNCTION public.fn_get_warehouse_products(p_warehouse_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 626 (class 1255 OID 99512)
-- Name: fn_import_upsert_lead(integer, text, text, numeric, integer, integer, integer, boolean, integer, integer, integer, integer, date, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_import_upsert_lead(p_id integer, p_title text, p_description text, p_lead_value numeric, p_person_id integer, p_organization_id integer, p_user_id integer, p_status boolean, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_expected_close_date date, p_custom_attributes jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    DECLARE
        v_id integer;
    BEGIN
        IF p_id IS NOT NULL THEN
            UPDATE public.leads
            SET description = COALESCE(p_description, description),
                lead_value = COALESCE(p_lead_value, lead_value),
                person_id = COALESCE(p_person_id, person_id),
                organization_id = COALESCE(p_organization_id, organization_id),
                user_id = COALESCE(p_user_id, user_id),
                status = COALESCE(p_status, status),
                lead_source_id = COALESCE(p_lead_source_id, lead_source_id),
                lead_type_id = COALESCE(p_lead_type_id, lead_type_id),
                lead_pipeline_id = COALESCE(p_lead_pipeline_id, lead_pipeline_id),
                lead_pipeline_stage_id = COALESCE(p_lead_pipeline_stage_id, lead_pipeline_stage_id),
                expected_close_date = COALESCE(p_expected_close_date, expected_close_date),
                custom_attributes = p_custom_attributes,
                updated_at = NOW()
            WHERE id = p_id
            RETURNING id INTO v_id;
        ELSE
            INSERT INTO public.leads (
                title, description, lead_value, person_id, organization_id, user_id, status,
                lead_source_id, lead_type_id, lead_pipeline_id, lead_pipeline_stage_id, expected_close_date,
                custom_attributes, created_at, updated_at
            ) VALUES (
                p_title, p_description, p_lead_value, p_person_id, p_organization_id, p_user_id, p_status,
                p_lead_source_id, p_lead_type_id, p_lead_pipeline_id, p_lead_pipeline_stage_id, p_expected_close_date,
                p_custom_attributes, NOW(), NOW()
            )
            RETURNING id INTO v_id;
        END IF;
        RETURN v_id;
    END;
    $$;


ALTER FUNCTION public.fn_import_upsert_lead(p_id integer, p_title text, p_description text, p_lead_value numeric, p_person_id integer, p_organization_id integer, p_user_id integer, p_status boolean, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_expected_close_date date, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 793 (class 1255 OID 119740)
-- Name: fn_import_upsert_lead(integer, text, text, numeric, integer, integer, integer, text, integer, integer, integer, integer, date, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_import_upsert_lead(p_id integer, p_title text, p_description text, p_lead_value numeric, p_person_id integer, p_organization_id integer, p_user_id integer, p_status text, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_expected_close_date date, p_custom_attributes jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id integer;
          v_tenant_id integer;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);

          IF p_id IS NOT NULL THEN
              UPDATE public.leads
              SET description = COALESCE(p_description, description),
                  lead_value = COALESCE(p_lead_value, lead_value),
                  person_id = COALESCE(p_person_id, person_id),
                  organization_id = COALESCE(p_organization_id, organization_id),
                  user_id = COALESCE(p_user_id, user_id),
                  status = COALESCE(p_status, status),
                  lead_source_id = COALESCE(p_lead_source_id, lead_source_id),
                  lead_type_id = COALESCE(p_lead_type_id, lead_type_id),
                  lead_pipeline_id = COALESCE(p_lead_pipeline_id, lead_pipeline_id),
                  lead_pipeline_stage_id = COALESCE(p_lead_pipeline_stage_id, lead_pipeline_stage_id),
                  expected_close_date = COALESCE(p_expected_close_date, expected_close_date),
                  custom_attributes = p_custom_attributes,
                  updated_at = NOW()
              WHERE id = p_id
              RETURNING id INTO v_id;
          ELSE
              INSERT INTO public.leads (
                  title, description, lead_value, person_id, organization_id, user_id, status,
                  lead_source_id, lead_type_id, lead_pipeline_id, lead_pipeline_stage_id, expected_close_date,
                  custom_attributes, tenant_id, created_at, updated_at
              ) VALUES (
                  p_title, p_description, p_lead_value, p_person_id, p_organization_id, p_user_id, p_status,
                  p_lead_source_id, p_lead_type_id, p_lead_pipeline_id, p_lead_pipeline_stage_id, p_expected_close_date,
                  p_custom_attributes, v_tenant_id, NOW(), NOW()
              )
              RETURNING id INTO v_id;
          END IF;
          RETURN v_id;
      END;
      $$;


ALTER FUNCTION public.fn_import_upsert_lead(p_id integer, p_title text, p_description text, p_lead_value numeric, p_person_id integer, p_organization_id integer, p_user_id integer, p_status text, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_expected_close_date date, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 734 (class 1255 OID 99513)
-- Name: fn_import_upsert_organization(integer, text, jsonb, integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_import_upsert_organization(p_id integer, p_name text, p_address jsonb, p_user_id integer, p_custom_attributes jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id integer;
          v_tenant_id integer;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);

          IF p_id IS NOT NULL THEN
              UPDATE public.organizations
              SET address = COALESCE(p_address, address),
                  user_id = COALESCE(p_user_id, user_id),
                  custom_attributes = p_custom_attributes,
                  updated_at = NOW()
              WHERE id = p_id
              RETURNING id INTO v_id;
          ELSE
              INSERT INTO public.organizations (
                  name, address, user_id, custom_attributes, tenant_id, created_at, updated_at
              ) VALUES (
                  p_name, p_address, p_user_id, p_custom_attributes, v_tenant_id, NOW(), NOW()
              )
              RETURNING id INTO v_id;
          END IF;
          RETURN v_id;
      END;
      $$;


ALTER FUNCTION public.fn_import_upsert_organization(p_id integer, p_name text, p_address jsonb, p_user_id integer, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 680 (class 1255 OID 99514)
-- Name: fn_import_upsert_person(integer, text, jsonb, jsonb, text, integer, integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_import_upsert_person(p_id integer, p_name text, p_emails jsonb, p_contact_numbers jsonb, p_job_title text, p_organization_id integer, p_user_id integer, p_custom_attributes jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id integer;
          v_tenant_id integer;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);

          IF p_id IS NOT NULL THEN
              UPDATE public.persons
              SET emails = COALESCE(p_emails, emails),
                  contact_numbers = COALESCE(p_contact_numbers, contact_numbers),
                  job_title = COALESCE(p_job_title, job_title),
                  organization_id = COALESCE(p_organization_id, organization_id),
                  user_id = COALESCE(p_user_id, user_id),
                  custom_attributes = p_custom_attributes,
                  updated_at = NOW()
              WHERE id = p_id
              RETURNING id INTO v_id;
          ELSE
              INSERT INTO public.persons (
                  name, emails, contact_numbers, job_title, organization_id,
                  user_id, custom_attributes, tenant_id, created_at, updated_at
              ) VALUES (
                  p_name, p_emails, p_contact_numbers, p_job_title, p_organization_id,
                  p_user_id, p_custom_attributes, v_tenant_id, NOW(), NOW()
              )
              RETURNING id INTO v_id;
          END IF;
          RETURN v_id;
      END;
      $$;


ALTER FUNCTION public.fn_import_upsert_person(p_id integer, p_name text, p_emails jsonb, p_contact_numbers jsonb, p_job_title text, p_organization_id integer, p_user_id integer, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 575 (class 1255 OID 99515)
-- Name: fn_import_upsert_product(integer, text, text, text, integer, numeric, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_import_upsert_product(p_id integer, p_sku text, p_name text, p_description text, p_quantity integer, p_price numeric, p_custom_attributes jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id integer;
          v_tenant_id integer;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);

          IF p_id IS NOT NULL THEN
              UPDATE public.products
              SET name = COALESCE(p_name, name),
                  description = COALESCE(p_description, description),
                  quantity = COALESCE(p_quantity, quantity),
                  price = COALESCE(p_price, price),
                  custom_attributes = p_custom_attributes,
                  updated_at = NOW()
              WHERE id = p_id
              RETURNING id INTO v_id;
          ELSE
              INSERT INTO public.products (
                  sku, name, description, quantity, price, custom_attributes, tenant_id,
                  created_at, updated_at
              ) VALUES (
                  p_sku, p_name, p_description, p_quantity, p_price, p_custom_attributes, v_tenant_id,
                  NOW(), NOW()
              )
              RETURNING id INTO v_id;
          END IF;
          RETURN v_id;
      END;
      $$;


ALTER FUNCTION public.fn_import_upsert_product(p_id integer, p_sku text, p_name text, p_description text, p_quantity integer, p_price numeric, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 646 (class 1255 OID 99516)
-- Name: fn_link_email(integer, integer, integer, boolean, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_link_email(p_email_id integer, p_person_id integer DEFAULT NULL::integer, p_lead_id integer DEFAULT NULL::integer, p_update_person boolean DEFAULT false, p_update_lead boolean DEFAULT false) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      BEGIN
        IF p_update_person THEN
          UPDATE public.emails SET person_id = p_person_id, updated_at = CURRENT_TIMESTAMP WHERE id = p_email_id;
        END IF;
        IF p_update_lead THEN
          UPDATE public.emails SET lead_id = p_lead_id, updated_at = CURRENT_TIMESTAMP WHERE id = p_email_id;
        END IF;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_link_email(p_email_id integer, p_person_id integer, p_lead_id integer, p_update_person boolean, p_update_lead boolean) OWNER TO crm_saas_app;

--
-- TOC entry 780 (class 1255 OID 99517)
-- Name: fn_mark_all_notifications_as_read(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_mark_all_notifications_as_read(p_user_id integer DEFAULT NULL::integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_count INTEGER;
BEGIN
    WITH updated AS (
        UPDATE notifications
        SET is_read = true, updated_at = CURRENT_TIMESTAMP
        WHERE is_read = false
          AND (p_user_id IS NULL OR user_id IS NULL OR user_id = p_user_id)
        RETURNING id
    )
    SELECT COUNT(*)::INTEGER INTO v_count FROM updated;
    RETURN COALESCE(v_count, 0);
END;
$$;


ALTER FUNCTION public.fn_mark_all_notifications_as_read(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 842 (class 1255 OID 99518)
-- Name: fn_mark_notification_as_read(integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_mark_notification_as_read(p_id integer, p_user_id integer DEFAULT NULL::integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE notifications
    SET is_read = true, updated_at = CURRENT_TIMESTAMP
    WHERE id = p_id
      AND (p_user_id IS NULL OR user_id IS NULL OR user_id = p_user_id);
    RETURN TRUE;
END;
$$;


ALTER FUNCTION public.fn_mark_notification_as_read(p_id integer, p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 819 (class 1255 OID 99519)
-- Name: fn_mass_delete_emails(integer[], text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_mass_delete_emails(p_ids integer[], p_type text DEFAULT 'trash'::text) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      BEGIN
        IF p_type = 'trash' THEN
          UPDATE public.emails SET folders = '["trash"]'::jsonb, updated_at = CURRENT_TIMESTAMP WHERE id = ANY(p_ids);
        ELSE
          DELETE FROM public.emails WHERE id = ANY(p_ids);
        END IF;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_mass_delete_emails(p_ids integer[], p_type text) OWNER TO crm_saas_app;

--
-- TOC entry 796 (class 1255 OID 99520)
-- Name: fn_mass_update_emails(integer[], jsonb, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_mass_update_emails(p_ids integer[], p_folders jsonb DEFAULT NULL::jsonb, p_is_read boolean DEFAULT NULL::boolean) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      BEGIN
        IF p_folders IS NOT NULL THEN
          UPDATE public.emails SET folders = p_folders, updated_at = CURRENT_TIMESTAMP WHERE id = ANY(p_ids);
        END IF;
        IF p_is_read IS NOT NULL THEN
          UPDATE public.emails SET is_read = p_is_read, updated_at = CURRENT_TIMESTAMP WHERE id = ANY(p_ids);
        END IF;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_mass_update_emails(p_ids integer[], p_folders jsonb, p_is_read boolean) OWNER TO crm_saas_app;

--
-- TOC entry 631 (class 1255 OID 99521)
-- Name: fn_save_attribute_value(text, integer, integer, text, text, boolean, integer, numeric, date, timestamp without time zone, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_save_attribute_value(p_entity_type text, p_entity_id integer, p_attribute_id integer, p_unique_id text, p_text_value text, p_boolean_value boolean, p_integer_value integer, p_float_value numeric, p_date_value date, p_datetime_value timestamp without time zone, p_json_value jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
    BEGIN
        INSERT INTO public.attribute_values (
            entity_type, entity_id, attribute_id, unique_id,
            text_value, boolean_value, integer_value, float_value, date_value, datetime_value, json_value
        ) VALUES (
            p_entity_type, p_entity_id, p_attribute_id, p_unique_id,
            p_text_value, p_boolean_value, p_integer_value, p_float_value, p_date_value, p_datetime_value, p_json_value
        )
        ON CONFLICT (entity_type, entity_id, attribute_id)
        DO UPDATE SET
            unique_id = EXCLUDED.unique_id,
            text_value = EXCLUDED.text_value,
            boolean_value = EXCLUDED.boolean_value,
            integer_value = EXCLUDED.integer_value,
            float_value = EXCLUDED.float_value,
            date_value = EXCLUDED.date_value,
            datetime_value = EXCLUDED.datetime_value,
            json_value = EXCLUDED.json_value;
    END;
    $$;


ALTER FUNCTION public.fn_save_attribute_value(p_entity_type text, p_entity_id integer, p_attribute_id integer, p_unique_id text, p_text_value text, p_boolean_value boolean, p_integer_value integer, p_float_value numeric, p_date_value date, p_datetime_value timestamp without time zone, p_json_value jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 794 (class 1255 OID 99522)
-- Name: fn_save_core_config(character varying, text, character varying, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_save_core_config(p_code character varying, p_value text, p_channel character varying DEFAULT 'default'::character varying, p_locale character varying DEFAULT 'en'::character varying) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_tenant_id integer;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);
          
          INSERT INTO core_config (code, value, channel, locale, tenant_id, updated_at)
          VALUES (p_code, p_value, p_channel, p_locale, v_tenant_id, CURRENT_TIMESTAMP)
          ON CONFLICT (tenant_id, code)
          DO UPDATE SET value = EXCLUDED.value, updated_at = CURRENT_TIMESTAMP;
      END;
      $$;


ALTER FUNCTION public.fn_save_core_config(p_code character varying, p_value text, p_channel character varying, p_locale character varying) OWNER TO crm_saas_app;

--
-- TOC entry 408 (class 1259 OID 99523)
-- Name: emails; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.emails (
    id integer NOT NULL,
    subject character varying(255) DEFAULT NULL::character varying,
    source character varying(255) NOT NULL,
    user_type character varying(255) NOT NULL,
    name character varying(255) DEFAULT NULL::character varying,
    reply text,
    is_read boolean DEFAULT false NOT NULL,
    folders jsonb,
    "from" jsonb,
    sender jsonb,
    reply_to jsonb,
    cc jsonb,
    bcc jsonb,
    unique_id character varying(255) DEFAULT NULL::character varying,
    message_id character varying(255) NOT NULL,
    reference_ids jsonb,
    person_id integer,
    lead_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    parent_id integer,
    from_email jsonb,
    user_id integer,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.emails FORCE ROW LEVEL SECURITY;


ALTER TABLE public.emails OWNER TO crm_saas_app;

--
-- TOC entry 825 (class 1255 OID 99538)
-- Name: fn_save_email(character varying, character varying, character varying, character varying, text, boolean, jsonb, jsonb, jsonb, jsonb, jsonb, jsonb, character varying, character varying, integer, integer, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_save_email(p_subject character varying, p_source character varying, p_user_type character varying, p_name character varying, p_reply text, p_is_read boolean, p_folders jsonb, p_from_email jsonb, p_sender jsonb, p_reply_to jsonb, p_cc jsonb, p_bcc jsonb, p_unique_id character varying, p_message_id character varying, p_person_id integer, p_lead_id integer, p_parent_id integer, p_user_id integer, p_id integer DEFAULT NULL::integer) RETURNS SETOF public.emails
    LANGUAGE plpgsql
    AS $$
      DECLARE
        v_id integer;
      BEGIN
        IF p_id IS NULL THEN
          INSERT INTO public.emails (
            subject, source, user_type, name, reply, is_read, folders,
            from_email, sender, reply_to, cc, bcc, unique_id, message_id,
            person_id, lead_id, parent_id, user_id, created_at, updated_at
          ) VALUES (
            p_subject, p_source, p_user_type, p_name, p_reply, p_is_read, p_folders,
            p_from_email, p_sender, p_reply_to, p_cc, p_bcc, p_unique_id, p_message_id,
            p_person_id, p_lead_id, p_parent_id, p_user_id, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
          )
          RETURNING id INTO v_id;
        ELSE
          UPDATE public.emails
          SET subject    = COALESCE(p_subject, subject),
              reply      = COALESCE(p_reply, reply),
              reply_to   = COALESCE(p_reply_to, reply_to),
              cc         = COALESCE(p_cc, cc),
              bcc        = COALESCE(p_bcc, bcc),
              folders    = COALESCE(p_folders, folders),
              person_id  = COALESCE(p_person_id, person_id),
              lead_id    = COALESCE(p_lead_id, lead_id),
              updated_at = CURRENT_TIMESTAMP
          WHERE id = p_id;
          v_id := p_id;
        END IF;

        RETURN QUERY SELECT * FROM public.emails WHERE id = v_id;
      END;
      $$;


ALTER FUNCTION public.fn_save_email(p_subject character varying, p_source character varying, p_user_type character varying, p_name character varying, p_reply text, p_is_read boolean, p_folders jsonb, p_from_email jsonb, p_sender jsonb, p_reply_to jsonb, p_cc jsonb, p_bcc jsonb, p_unique_id character varying, p_message_id character varying, p_person_id integer, p_lead_id integer, p_parent_id integer, p_user_id integer, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 740 (class 1255 OID 99539)
-- Name: fn_save_product_inventories(integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_save_product_inventories(p_product_id integer, p_inventories jsonb) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_elem jsonb;
          v_warehouse_id integer;
          v_location_id integer;
          v_in_stock integer;
          v_allocated integer;
      BEGIN
          DELETE FROM product_inventories WHERE product_id = p_product_id;

          IF p_inventories IS NOT NULL AND jsonb_array_length(p_inventories) > 0 THEN
              FOR v_elem IN SELECT * FROM jsonb_array_elements(p_inventories) LOOP
                  v_warehouse_id := (v_elem->>'warehouse_id')::integer;
                  IF v_warehouse_id IS NULL THEN CONTINUE; END IF;

                  v_location_id  := (v_elem->>'warehouse_location_id')::integer;
                  v_in_stock     := COALESCE((v_elem->>'in_stock')::integer, 0);
                  v_allocated    := COALESCE((v_elem->>'allocated')::integer, 0);

                  INSERT INTO product_inventories (
                      product_id, warehouse_id, warehouse_location_id, in_stock, allocated, created_at, updated_at
                  ) VALUES (
                      p_product_id, v_warehouse_id, v_location_id, v_in_stock, v_allocated, NOW(), NOW()
                  );
              END LOOP;
          END IF;

          RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_save_product_inventories(p_product_id integer, p_inventories jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 600 (class 1255 OID 99540)
-- Name: fn_save_quote_items(integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_save_quote_items(p_quote_id integer, p_items jsonb) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_elem jsonb;
          v_prod_id integer;
          v_sku text;
          v_name text;
          v_qty numeric;
          v_price numeric;
          v_disc_pct numeric;
          v_disc_amt numeric;
          v_tax_pct numeric;
          v_tax_amt numeric;
          v_total numeric;
      BEGIN
          DELETE FROM quote_items WHERE quote_id = p_quote_id;

          IF p_items IS NOT NULL AND jsonb_array_length(p_items) > 0 THEN
              FOR v_elem IN SELECT * FROM jsonb_array_elements(p_items) LOOP
                  v_prod_id  := (v_elem->>'product_id')::integer;
                  IF v_prod_id IS NULL THEN CONTINUE; END IF;

                  v_sku      := v_elem->>'sku';
                  v_name     := COALESCE(v_elem->>'name', 'Product');
                  v_qty      := COALESCE((v_elem->>'quantity')::numeric, 1);
                  v_price    := COALESCE((v_elem->>'price')::numeric, 0);
                  v_disc_pct := COALESCE((v_elem->>'discount_percent')::numeric, 0);
                  v_disc_amt := COALESCE((v_elem->>'discount_amount')::numeric, 0);
                  v_tax_pct  := COALESCE((v_elem->>'tax_percent')::numeric, 0);
                  v_tax_amt  := COALESCE((v_elem->>'tax_amount')::numeric, 0);
                  v_total    := COALESCE((v_elem->>'total')::numeric, (v_qty * v_price));

                  INSERT INTO quote_items (
                      quote_id, product_id, sku, name, quantity, price,
                      discount_percent, discount_amount, tax_percent, tax_amount, total,
                      created_at, updated_at
                  ) VALUES (
                      p_quote_id, v_prod_id, v_sku, v_name, v_qty, v_price,
                      v_disc_pct, v_disc_amt, v_tax_pct, v_tax_amt, v_total,
                      NOW(), NOW()
                  );
              END LOOP;
          END IF;

          RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_save_quote_items(p_quote_id integer, p_items jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 818 (class 1255 OID 99541)
-- Name: fn_update_activity(integer, character varying, character varying, text, timestamp without time zone, timestamp without time zone, boolean, integer, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_activity(p_id integer, p_title character varying DEFAULT NULL::character varying, p_type character varying DEFAULT NULL::character varying, p_comment text DEFAULT NULL::text, p_schedule_from timestamp without time zone DEFAULT NULL::timestamp without time zone, p_schedule_to timestamp without time zone DEFAULT NULL::timestamp without time zone, p_is_done boolean DEFAULT NULL::boolean, p_user_id integer DEFAULT NULL::integer, p_location character varying DEFAULT NULL::character varying, p_lead_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer) RETURNS TABLE(id integer, title character varying, type character varying, comment text, schedule_from timestamp without time zone, schedule_to timestamp without time zone, is_done boolean, location character varying, user_id integer, user_name character varying, lead_id integer, person_id integer, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_rec activities%ROWTYPE;
BEGIN
    SELECT * INTO v_rec FROM activities WHERE activities.id = p_id;

    UPDATE activities SET
        title         = COALESCE(p_title,         v_rec.title),
        type          = COALESCE(p_type,          v_rec.type),
        comment       = COALESCE(p_comment,       v_rec.comment),
        schedule_from = COALESCE(p_schedule_from, v_rec.schedule_from),
        schedule_to   = COALESCE(p_schedule_to,   v_rec.schedule_to),
        is_done       = COALESCE(p_is_done,       v_rec.is_done),
        user_id       = COALESCE(p_user_id,       v_rec.user_id),
        location      = COALESCE(p_location,      v_rec.location),
        updated_at    = NOW()
    WHERE activities.id = p_id;

    IF p_lead_id IS NOT NULL THEN
        DELETE FROM lead_activities WHERE activity_id = p_id;
        IF p_lead_id > 0 THEN
            INSERT INTO lead_activities (activity_id, lead_id) VALUES (p_id, p_lead_id) ON CONFLICT DO NOTHING;
        END IF;
    END IF;

    IF p_person_id IS NOT NULL THEN
        DELETE FROM person_activities WHERE activity_id = p_id;
        IF p_person_id > 0 THEN
            INSERT INTO person_activities (activity_id, person_id) VALUES (p_id, p_person_id) ON CONFLICT DO NOTHING;
        END IF;
    END IF;

    RETURN QUERY SELECT * FROM public.fn_get_activity_by_id(p_id);
END;
$$;


ALTER FUNCTION public.fn_update_activity(p_id integer, p_title character varying, p_type character varying, p_comment text, p_schedule_from timestamp without time zone, p_schedule_to timestamp without time zone, p_is_done boolean, p_user_id integer, p_location character varying, p_lead_id integer, p_person_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 679 (class 1255 OID 99542)
-- Name: fn_update_email_read_status(integer, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_email_read_status(p_id integer, p_is_read boolean) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      BEGIN
        UPDATE public.emails SET is_read = p_is_read, updated_at = CURRENT_TIMESTAMP WHERE id = p_id;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_update_email_read_status(p_id integer, p_is_read boolean) OWNER TO crm_saas_app;

--
-- TOC entry 671 (class 1255 OID 99543)
-- Name: fn_update_entity_field(text, integer, text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_entity_field(p_entity_table text, p_id integer, p_field text, p_value text) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      DECLARE
        v_table text := LOWER(p_entity_table);
        v_col text := LOWER(p_field);
      BEGIN
        IF v_table = 'leads' AND v_col IN ('status', 'lead_source_id', 'lead_type_id', 'lead_pipeline_id', 'lead_value', 'title', 'description', 'user_id', 'organization_id', 'person_id', 'lead_pipeline_stage_id') THEN
          IF v_col = 'status' THEN
            EXECUTE format('UPDATE public.leads SET status = %L, updated_at = NOW() WHERE id = %s', (p_value IN ('true', 'open', '1')), p_id);
          ELSIF v_col IN ('lead_source_id', 'lead_type_id', 'lead_pipeline_id', 'user_id', 'organization_id', 'person_id', 'lead_pipeline_stage_id') THEN
            EXECUTE format('UPDATE public.leads SET %I = %s, updated_at = NOW() WHERE id = %s', v_col, NULLIF(p_value, '')::integer, p_id);
          ELSIF v_col = 'lead_value' THEN
            EXECUTE format('UPDATE public.leads SET lead_value = %s, updated_at = NOW() WHERE id = %s', NULLIF(p_value, '')::numeric, p_id);
          ELSE
            EXECUTE format('UPDATE public.leads SET %I = %L, updated_at = NOW() WHERE id = %s', v_col, p_value, p_id);
          END IF;
        ELSIF v_table = 'persons' AND v_col IN ('name', 'user_id', 'organization_id', 'job_title', 'is_vip') THEN
          IF v_col IN ('user_id', 'organization_id') THEN
            EXECUTE format('UPDATE public.persons SET %I = %s, updated_at = NOW() WHERE id = %s', v_col, NULLIF(p_value, '')::integer, p_id);
          ELSIF v_col = 'is_vip' THEN
            EXECUTE format('UPDATE public.persons SET is_vip = %L, updated_at = NOW() WHERE id = %s', (p_value IN ('true', '1')), p_id);
          ELSE
            EXECUTE format('UPDATE public.persons SET %I = %L, updated_at = NOW() WHERE id = %s', v_col, p_value, p_id);
          END IF;
        ELSIF v_table = 'quotes' AND v_col IN ('subject', 'description', 'user_id', 'person_id', 'lead_id', 'grand_total', 'sub_total', 'tax_amount', 'discount_amount') THEN
          IF v_col IN ('user_id', 'person_id', 'lead_id') THEN
            EXECUTE format('UPDATE public.quotes SET %I = %s, updated_at = NOW() WHERE id = %s', v_col, NULLIF(p_value, '')::integer, p_id);
          ELSIF v_col IN ('grand_total', 'sub_total', 'tax_amount', 'discount_amount') THEN
            EXECUTE format('UPDATE public.quotes SET %I = %s, updated_at = NOW() WHERE id = %s', v_col, NULLIF(p_value, '')::numeric, p_id);
          ELSE
            EXECUTE format('UPDATE public.quotes SET %I = %L, updated_at = NOW() WHERE id = %s', v_col, p_value, p_id);
          END IF;
        END IF;
        RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_update_entity_field(p_entity_table text, p_id integer, p_field text, p_value text) OWNER TO crm_saas_app;

--
-- TOC entry 771 (class 1255 OID 99544)
-- Name: fn_update_entity_user(text, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_entity_user(p_entity_type text, p_entity_id integer, p_user_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_type text := LOWER(p_entity_type);
      BEGIN
          IF v_type LIKE 'lead%' THEN
              UPDATE leads SET user_id = p_user_id, updated_at = NOW() WHERE id = p_entity_id;
          ELSIF v_type LIKE 'person%' OR v_type LIKE 'contact%' THEN
              UPDATE persons SET user_id = p_user_id, updated_at = NOW() WHERE id = p_entity_id;
          ELSIF v_type LIKE 'quote%' THEN
              UPDATE quotes SET user_id = p_user_id, updated_at = NOW() WHERE id = p_entity_id;
          ELSIF v_type LIKE 'activit%' THEN
              UPDATE activities SET user_id = p_user_id, updated_at = NOW() WHERE id = p_entity_id;
          END IF;
          RETURN true;
      END;
      $$;


ALTER FUNCTION public.fn_update_entity_user(p_entity_type text, p_entity_id integer, p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 554 (class 1255 OID 99545)
-- Name: fn_update_lead(integer, character varying, text, numeric, boolean, character varying, integer, integer, integer, integer, integer, integer, date); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_lead(p_id integer, p_title character varying DEFAULT NULL::character varying, p_description text DEFAULT NULL::text, p_lead_value numeric DEFAULT NULL::numeric, p_status boolean DEFAULT NULL::boolean, p_lost_reason character varying DEFAULT NULL::character varying, p_user_id integer DEFAULT NULL::integer, p_person_id integer DEFAULT NULL::integer, p_lead_source_id integer DEFAULT NULL::integer, p_lead_type_id integer DEFAULT NULL::integer, p_lead_pipeline_id integer DEFAULT NULL::integer, p_lead_pipeline_stage_id integer DEFAULT NULL::integer, p_expected_close_date date DEFAULT NULL::date) RETURNS TABLE(id integer, title character varying, description text, lead_value numeric, status boolean, lost_reason character varying, closed_at timestamp without time zone, user_id integer, person_id integer, lead_source_id integer, lead_type_id integer, lead_pipeline_id integer, lead_pipeline_stage_id integer, expected_close_date date, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_rec leads%ROWTYPE;
BEGIN
    SELECT * INTO v_rec FROM leads WHERE leads.id = p_id;

    UPDATE leads SET
        title                   = COALESCE(p_title,                  v_rec.title),
        description             = COALESCE(p_description,            v_rec.description),
        lead_value              = COALESCE(p_lead_value,             v_rec.lead_value),
        status                  = COALESCE(p_status,                 v_rec.status),
        lost_reason             = COALESCE(p_lost_reason,            v_rec.lost_reason),
        user_id                 = COALESCE(p_user_id,                v_rec.user_id),
        person_id               = COALESCE(p_person_id,              v_rec.person_id),
        lead_source_id          = COALESCE(p_lead_source_id,         v_rec.lead_source_id),
        lead_type_id            = COALESCE(p_lead_type_id,           v_rec.lead_type_id),
        lead_pipeline_id        = COALESCE(p_lead_pipeline_id,       v_rec.lead_pipeline_id),
        lead_pipeline_stage_id  = COALESCE(p_lead_pipeline_stage_id, v_rec.lead_pipeline_stage_id),
        expected_close_date     = COALESCE(p_expected_close_date,    v_rec.expected_close_date),
        updated_at              = NOW()
    WHERE leads.id = p_id;

    RETURN QUERY
    SELECT
        r.id::integer,
        r.title::character varying,
        r.description::text,
        r.lead_value::numeric,
        r.status::boolean,
        r.lost_reason::character varying,
        r.closed_at::timestamp without time zone,
        r.user_id::integer,
        r.person_id::integer,
        r.lead_source_id::integer,
        r.lead_type_id::integer,
        r.lead_pipeline_id::integer,
        r.lead_pipeline_stage_id::integer,
        r.expected_close_date::date,
        r.created_at::timestamp without time zone,
        r.updated_at::timestamp without time zone
    FROM (SELECT * FROM leads WHERE leads.id = p_id) r;
END;
$$;


ALTER FUNCTION public.fn_update_lead(p_id integer, p_title character varying, p_description text, p_lead_value numeric, p_status boolean, p_lost_reason character varying, p_user_id integer, p_person_id integer, p_lead_source_id integer, p_lead_type_id integer, p_lead_pipeline_id integer, p_lead_pipeline_stage_id integer, p_expected_close_date date) OWNER TO crm_saas_app;

--
-- TOC entry 849 (class 1255 OID 99546)
-- Name: fn_update_lead_custom_attributes(integer, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_lead_custom_attributes(p_lead_id integer, p_custom_attributes jsonb) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE leads SET custom_attributes = p_custom_attributes WHERE id = p_lead_id;
    RETURN TRUE;
END;
$$;


ALTER FUNCTION public.fn_update_lead_custom_attributes(p_lead_id integer, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 756 (class 1255 OID 99547)
-- Name: fn_update_lead_stage(integer, integer, boolean, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_lead_stage(p_lead_id integer, p_stage_id integer, p_status boolean DEFAULT true, p_lost_reason character varying DEFAULT NULL::character varying) RETURNS TABLE(id integer, title character varying, description text, lead_value numeric, status boolean, lost_reason character varying, closed_at timestamp without time zone, user_id integer, person_id integer, lead_source_id integer, lead_type_id integer, lead_pipeline_id integer, lead_pipeline_stage_id integer, expected_close_date date, created_at timestamp without time zone, updated_at timestamp without time zone, person_name character varying, source_name character varying, stage_name character varying, pipeline_name character varying, type_name character varying, organization_id integer, organization_name character varying, user_name character varying)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_pipeline_id integer;
      BEGIN
          SELECT lps.lead_pipeline_id INTO v_pipeline_id FROM lead_pipeline_stages lps WHERE lps.id = p_stage_id;

          UPDATE leads
          SET
              lead_pipeline_stage_id = p_stage_id,
              lead_pipeline_id       = COALESCE(v_pipeline_id, leads.lead_pipeline_id),
              status                 = COALESCE(p_status, leads.status),
              lost_reason            = CASE WHEN p_status = false THEN p_lost_reason ELSE NULL END,
              closed_at              = CASE WHEN p_status = false THEN NOW() ELSE NULL END,
              updated_at             = NOW()
          WHERE leads.id = p_lead_id;

          RETURN QUERY SELECT * FROM public.fn_get_lead_by_id(p_lead_id);
      END;
      $$;


ALTER FUNCTION public.fn_update_lead_stage(p_lead_id integer, p_stage_id integer, p_status boolean, p_lost_reason character varying) OWNER TO crm_saas_app;

--
-- TOC entry 751 (class 1255 OID 99548)
-- Name: fn_update_product(integer, character varying, character varying, text, integer, numeric, character varying, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_product(p_id integer, p_sku character varying DEFAULT NULL::character varying, p_name character varying DEFAULT NULL::character varying, p_description text DEFAULT NULL::text, p_quantity integer DEFAULT NULL::integer, p_price numeric DEFAULT NULL::numeric, p_type character varying DEFAULT NULL::character varying, p_custom_attributes jsonb DEFAULT NULL::jsonb) RETURNS SETOF public.products
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          UPDATE products SET
              sku               = COALESCE(p_sku, sku),
              name              = COALESCE(p_name, name),
              description       = COALESCE(p_description, description),
              quantity          = COALESCE(p_quantity, quantity),
              price             = COALESCE(p_price, price),
              type              = COALESCE(p_type, type),
              custom_attributes = COALESCE(p_custom_attributes, custom_attributes),
              updated_at        = NOW()
          WHERE id = p_id;

          RETURN QUERY SELECT * FROM products WHERE id = p_id;
      END;
      $$;


ALTER FUNCTION public.fn_update_product(p_id integer, p_sku character varying, p_name character varying, p_description text, p_quantity integer, p_price numeric, p_type character varying, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 800 (class 1255 OID 99549)
-- Name: fn_update_quote(integer, character varying, text, integer, integer, numeric, numeric, numeric, numeric, numeric, numeric, timestamp without time zone); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_quote(p_id integer, p_subject character varying DEFAULT NULL::character varying, p_description text DEFAULT NULL::text, p_person_id integer DEFAULT NULL::integer, p_user_id integer DEFAULT NULL::integer, p_discount_percent numeric DEFAULT NULL::numeric, p_discount_amount numeric DEFAULT NULL::numeric, p_tax_amount numeric DEFAULT NULL::numeric, p_adjustment_amount numeric DEFAULT NULL::numeric, p_sub_total numeric DEFAULT NULL::numeric, p_grand_total numeric DEFAULT NULL::numeric, p_expired_at timestamp without time zone DEFAULT NULL::timestamp without time zone) RETURNS TABLE(id integer, subject character varying, description text, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp without time zone, person_id integer, user_id integer, person_name character varying, user_name character varying, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
DECLARE
    v_rec quotes%ROWTYPE;
BEGIN
    SELECT * INTO v_rec FROM quotes WHERE quotes.id = p_id;

    UPDATE quotes SET
        subject           = COALESCE(p_subject,           v_rec.subject),
        description       = COALESCE(p_description,       v_rec.description),
        person_id         = COALESCE(p_person_id,         v_rec.person_id),
        user_id           = COALESCE(p_user_id,           v_rec.user_id),
        discount_percent  = COALESCE(p_discount_percent,  v_rec.discount_percent),
        discount_amount   = COALESCE(p_discount_amount,   v_rec.discount_amount),
        tax_amount        = COALESCE(p_tax_amount,        v_rec.tax_amount),
        adjustment_amount = COALESCE(p_adjustment_amount, v_rec.adjustment_amount),
        sub_total         = COALESCE(p_sub_total,         v_rec.sub_total),
        grand_total       = COALESCE(p_grand_total,       v_rec.grand_total),
        expired_at        = COALESCE(p_expired_at,        v_rec.expired_at),
        updated_at        = NOW()
    WHERE quotes.id = p_id;

    RETURN QUERY
    SELECT
        r.id::integer,
        r.subject::character varying,
        r.description::text,
        r.discount_percent::numeric,
        r.discount_amount::numeric,
        r.tax_amount::numeric,
        r.adjustment_amount::numeric,
        r.sub_total::numeric,
        r.grand_total::numeric,
        r.expired_at::timestamp without time zone,
        r.person_id::integer,
        r.user_id::integer,
        p.name::character varying AS person_name,
        u.name::character varying AS user_name,
        r.created_at::timestamp without time zone,
        r.updated_at::timestamp without time zone
    FROM (SELECT * FROM quotes WHERE quotes.id = p_id) r
    LEFT JOIN persons p ON p.id = r.person_id
    LEFT JOIN users u ON u.id = r.user_id;
END;
$$;


ALTER FUNCTION public.fn_update_quote(p_id integer, p_subject character varying, p_description text, p_person_id integer, p_user_id integer, p_discount_percent numeric, p_discount_amount numeric, p_tax_amount numeric, p_adjustment_amount numeric, p_sub_total numeric, p_grand_total numeric, p_expired_at timestamp without time zone) OWNER TO crm_saas_app;

--
-- TOC entry 648 (class 1255 OID 99550)
-- Name: fn_update_quote(integer, character varying, text, integer, integer, numeric, numeric, numeric, numeric, numeric, numeric, timestamp with time zone, integer, jsonb, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.fn_update_quote(p_id integer, p_subject character varying DEFAULT NULL::character varying, p_description text DEFAULT NULL::text, p_person_id integer DEFAULT NULL::integer, p_user_id integer DEFAULT NULL::integer, p_discount_percent numeric DEFAULT NULL::numeric, p_discount_amount numeric DEFAULT NULL::numeric, p_tax_amount numeric DEFAULT NULL::numeric, p_adjustment_amount numeric DEFAULT NULL::numeric, p_sub_total numeric DEFAULT NULL::numeric, p_grand_total numeric DEFAULT NULL::numeric, p_expired_at timestamp with time zone DEFAULT NULL::timestamp with time zone, p_lead_id integer DEFAULT NULL::integer, p_billing_address jsonb DEFAULT NULL::jsonb, p_shipping_address jsonb DEFAULT NULL::jsonb, p_custom_attributes jsonb DEFAULT NULL::jsonb) RETURNS TABLE(id integer, subject character varying, description text, billing_address jsonb, shipping_address jsonb, discount_percent numeric, discount_amount numeric, tax_amount numeric, adjustment_amount numeric, sub_total numeric, grand_total numeric, expired_at timestamp with time zone, person_id integer, user_id integer, lead_id integer, custom_attributes jsonb, person_name character varying, user_name character varying, created_at timestamp with time zone, updated_at timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_rec quotes%ROWTYPE;
      BEGIN
          SELECT * INTO v_rec FROM quotes WHERE quotes.id = p_id;

          UPDATE quotes SET
              subject           = COALESCE(p_subject,           v_rec.subject),
              description       = COALESCE(p_description,       v_rec.description),
              person_id         = COALESCE(p_person_id,         v_rec.person_id),
              user_id           = COALESCE(p_user_id,           v_rec.user_id),
              lead_id           = COALESCE(p_lead_id,           v_rec.lead_id),
              billing_address   = COALESCE(p_billing_address,   v_rec.billing_address),
              shipping_address  = COALESCE(p_shipping_address,  v_rec.shipping_address),
              custom_attributes = COALESCE(p_custom_attributes, v_rec.custom_attributes),
              discount_percent  = COALESCE(p_discount_percent,  v_rec.discount_percent),
              discount_amount   = COALESCE(p_discount_amount,   v_rec.discount_amount),
              tax_amount        = COALESCE(p_tax_amount,        v_rec.tax_amount),
              adjustment_amount = COALESCE(p_adjustment_amount, v_rec.adjustment_amount),
              sub_total         = COALESCE(p_sub_total,         v_rec.sub_total),
              grand_total       = COALESCE(p_grand_total,       v_rec.grand_total),
              expired_at        = COALESCE(p_expired_at,        v_rec.expired_at),
              updated_at        = NOW()
          WHERE quotes.id = p_id;

          IF p_lead_id IS NOT NULL THEN
              INSERT INTO lead_quotes (quote_id, lead_id) VALUES (p_id, p_lead_id) ON CONFLICT DO NOTHING;
          END IF;

          RETURN QUERY SELECT * FROM public.fn_get_quote_by_id(p_id);
      END;
      $$;


ALTER FUNCTION public.fn_update_quote(p_id integer, p_subject character varying, p_description text, p_person_id integer, p_user_id integer, p_discount_percent numeric, p_discount_amount numeric, p_tax_amount numeric, p_adjustment_amount numeric, p_sub_total numeric, p_grand_total numeric, p_expired_at timestamp with time zone, p_lead_id integer, p_billing_address jsonb, p_shipping_address jsonb, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 639 (class 1255 OID 99551)
-- Name: get_all_attributes(text, text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_attributes(p_search text DEFAULT NULL::text, p_entity_type text DEFAULT NULL::text, p_type text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', a.id,
            'code', a.code,
            'name', a.name,
            'type', a.type,
            'lookup_type', a.lookup_type,
            'entity_type', a.entity_type,
            'sort_order', a.sort_order,
            'validation', a.validation,
            'is_required', a.is_required,
            'is_unique', a.is_unique,
            'quick_add', a.quick_add,
            'is_user_defined', a.is_user_defined,
            'created_at', a.created_at,
            'updated_at', a.updated_at,
            'options', COALESCE((
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'id', ao.id,
                        'name', ao.name,
                        'sort_order', ao.sort_order
                    ) ORDER BY ao.sort_order ASC, ao.id ASC
                )
                FROM attribute_options ao
                WHERE ao.attribute_id = a.id
            ), '[]'::jsonb)
        ) AS row_data
        FROM attributes a
        WHERE (p_search IS NULL OR p_search = '' OR a.name ILIKE '%' || p_search || '%' OR a.code ILIKE '%' || p_search || '%')
          AND (p_entity_type IS NULL OR p_entity_type = '' OR p_entity_type = 'all' OR a.entity_type = p_entity_type)
          AND (p_type IS NULL OR p_type = '' OR p_type = 'all' OR a.type = p_type)
        ORDER BY a.sort_order ASC, a.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_attributes(p_search text, p_entity_type text, p_type text) OWNER TO crm_saas_app;

--
-- TOC entry 828 (class 1255 OID 99552)
-- Name: get_all_attributes(text, text, text, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_attributes(p_search text DEFAULT NULL::text, p_entity_type text DEFAULT NULL::text, p_type text DEFAULT NULL::text, p_quick_add boolean DEFAULT NULL::boolean) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', a.id,
            'code', a.code,
            'name', a.name,
            'type', a.type,
            'lookup_type', a.lookup_type,
            'entity_type', a.entity_type,
            'sort_order', a.sort_order,
            'validation', a.validation,
            'is_required', a.is_required,
            'is_unique', a.is_unique,
            'quick_add', a.quick_add,
            'is_user_defined', a.is_user_defined,
            'created_at', a.created_at,
            'updated_at', a.updated_at,
            'options', COALESCE((
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'id', ao.id,
                        'name', ao.name,
                        'sort_order', ao.sort_order
                    ) ORDER BY ao.sort_order ASC, ao.id ASC
                )
                FROM attribute_options ao
                WHERE ao.attribute_id = a.id
            ), '[]'::jsonb)
        ) AS row_data
        FROM attributes a
        WHERE (p_search IS NULL OR p_search = '' OR a.name ILIKE '%' || p_search || '%' OR a.code ILIKE '%' || p_search || '%')
          AND (p_entity_type IS NULL OR p_entity_type = '' OR p_entity_type = 'all' OR a.entity_type = p_entity_type)
          AND (p_type IS NULL OR p_type = '' OR p_type = 'all' OR a.type = p_type)
          AND (p_quick_add IS NULL OR a.quick_add = p_quick_add)
        ORDER BY a.sort_order ASC, a.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_attributes(p_search text, p_entity_type text, p_type text, p_quick_add boolean) OWNER TO crm_saas_app;

--
-- TOC entry 597 (class 1255 OID 99553)
-- Name: get_all_campaigns(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_campaigns(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', c.id,
            'name', c.name,
            'subject', c.subject,
            'status', c.status,
            'type', c.type,
            'mail_to', c.mail_to,
            'spooling', c.spooling,
            'marketing_template_id', c.marketing_template_id,
            'marketing_event_id', c.marketing_event_id,
            'template_name', t.name,
            'event_name', e.name,
            'created_at', c.created_at,
            'updated_at', c.updated_at
        ) AS row_data
        FROM marketing_campaigns c
        LEFT JOIN email_templates t ON c.marketing_template_id = t.id
        LEFT JOIN marketing_events e ON c.marketing_event_id = e.id
        WHERE (p_search IS NULL OR p_search = '' OR c.name ILIKE '%' || p_search || '%' OR c.subject ILIKE '%' || p_search || '%')
        ORDER BY c.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_campaigns(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 748 (class 1255 OID 99554)
-- Name: get_all_email_templates(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_email_templates(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', e.id,
            'name', e.name,
            'subject', e.subject,
            'content', e.content,
            'created_at', e.created_at,
            'updated_at', e.updated_at
        ) AS row_data
        FROM email_templates e
        WHERE (p_search IS NULL OR p_search = '' OR e.name ILIKE '%' || p_search || '%' OR e.subject ILIKE '%' || p_search || '%')
        ORDER BY e.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_email_templates(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 665 (class 1255 OID 99555)
-- Name: get_all_events(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_events(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', e.id,
            'name', e.name,
            'description', e.description,
            'date', e.date,
            'created_at', e.created_at,
            'updated_at', e.updated_at
        ) AS row_data
        FROM marketing_events e
        WHERE (p_search IS NULL OR p_search = '' OR e.name ILIKE '%' || p_search || '%' OR e.description ILIKE '%' || p_search || '%')
        ORDER BY e.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_events(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 611 (class 1255 OID 99556)
-- Name: get_all_groups(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_groups(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', g.id,
            'name', g.name,
            'description', g.description,
            'created_at', g.created_at,
            'updated_at', g.updated_at,
            'user_count', COALESCE(COUNT(ug.user_id), 0)::int
        ) AS row_data
        FROM groups g
        LEFT JOIN user_groups ug ON ug.group_id = g.id
        WHERE (p_search IS NULL OR p_search = '' OR g.name ILIKE '%' || p_search || '%' OR g.description ILIKE '%' || p_search || '%')
        GROUP BY g.id
        ORDER BY g.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_groups(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 709 (class 1255 OID 99557)
-- Name: get_all_imports(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_imports() RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', i.id,
            'type', i.type,
            'action', i.action,
            'validation_strategy', i.validation_strategy,
            'allowed_errors', i.allowed_errors,
            'field_separator', i.field_separator,
            'process_in_queue', i.process_in_queue,
            'state', i.state,
            'summary', i.summary,
            'error_file', i.error_file,
            'file_path', i.file_path,
            'file_name', i.file_name,
            'created_at', i.created_at,
            'updated_at', i.updated_at
        ) AS row_data
        FROM imports i
        ORDER BY i.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_imports() OWNER TO crm_saas_app;

--
-- TOC entry 834 (class 1255 OID 99558)
-- Name: get_all_organizations(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_organizations(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', o.id,
            'name', o.name,
            'address', o.address,
            'user_id', o.user_id,
            'custom_attributes', COALESCE(o.custom_attributes, '{}'::jsonb),
            'created_at', o.created_at,
            'updated_at', o.updated_at,
            'person_count', COALESCE(COUNT(p.id), 0)::int
        ) AS row_data
        FROM organizations o
        LEFT JOIN persons p ON p.organization_id = o.id
        WHERE (
            p_search IS NULL 
            OR p_search = '' 
            OR o.name ILIKE '%' || p_search || '%'
        )
        GROUP BY o.id
        ORDER BY o.id ASC
    ) sub;
    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_organizations(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 574 (class 1255 OID 99559)
-- Name: get_all_organizations(text, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_organizations(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result jsonb;
    v_rows jsonb;
    v_total integer;
BEGIN
    SELECT COUNT(*) INTO v_total
    FROM organizations o
    WHERE (
        p_search IS NULL 
        OR p_search = '' 
        OR o.name ILIKE '%' || p_search || '%'
    );

    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT jsonb_build_object(
            'id', o.id,
            'name', o.name,
            'address', o.address,
            'user_id', o.user_id,
            'custom_attributes', COALESCE(o.custom_attributes, '{}'::jsonb),
            'created_at', o.created_at,
            'updated_at', o.updated_at,
            'person_count', COALESCE(COUNT(p.id), 0)::int
        ) AS row_data
        FROM organizations o
        LEFT JOIN persons p ON p.organization_id = o.id
        WHERE (
            p_search IS NULL 
            OR p_search = '' 
            OR o.name ILIKE '%' || p_search || '%'
        )
        GROUP BY o.id
        ORDER BY o.id DESC
        LIMIT p_limit OFFSET p_offset
    ) sub;

    v_result := jsonb_build_object('rows', v_rows, 'total', v_total);
    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_organizations(p_search text, p_limit integer, p_offset integer) OWNER TO crm_saas_app;

--
-- TOC entry 558 (class 1255 OID 99560)
-- Name: get_all_persons(text, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_persons(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total INTEGER;
    v_rows JSONB;
BEGIN
    SELECT COUNT(*) INTO v_total
    FROM persons p
    LEFT JOIN organizations o ON p.organization_id = o.id
    WHERE (p_search IS NULL OR p_search = '' OR p.name ILIKE '%' || p_search || '%' OR p.job_title ILIKE '%' || p_search || '%' OR o.name ILIKE '%' || p_search || '%' OR p.emails::text ILIKE '%' || p_search || '%');

    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_rows
    FROM (
        SELECT jsonb_build_object(
            'id', p.id,
            'name', p.name,
            'emails', p.emails,
            'contact_numbers', p.contact_numbers,
            'organization_id', p.organization_id,
            'organization_name', o.name,
            'job_title', p.job_title,
            'user_id', p.user_id,
            'sales_owner_name', u.name,
            'custom_attributes', COALESCE(p.custom_attributes, '{}'::jsonb),
            'created_at', p.created_at,
            'updated_at', p.updated_at
        ) AS row_data
        FROM persons p
        LEFT JOIN organizations o ON p.organization_id = o.id
        LEFT JOIN users u ON p.user_id = u.id
        WHERE (p_search IS NULL OR p_search = '' OR p.name ILIKE '%' || p_search || '%' OR p.job_title ILIKE '%' || p_search || '%' OR o.name ILIKE '%' || p_search || '%' OR p.emails::text ILIKE '%' || p_search || '%')
        ORDER BY p.id DESC
        LIMIT p_limit OFFSET p_offset
    ) sub;

    RETURN jsonb_build_object('rows', v_rows, 'total', v_total);
END;
$$;


ALTER FUNCTION public.get_all_persons(p_search text, p_limit integer, p_offset integer) OWNER TO crm_saas_app;

--
-- TOC entry 547 (class 1255 OID 99561)
-- Name: get_all_pipelines(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_pipelines(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', p.id,
            'name', p.name,
            'rotten_days', p.rotten_days,
            'is_default', p.is_default,
            'created_at', p.created_at,
            'updated_at', p.updated_at,
            'stages', COALESCE((
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'id', s.id,
                        'name', s.name,
                        'code', s.code,
                        'probability', s.probability,
                        'sort_order', s.sort_order,
                        'lead_pipeline_id', s.lead_pipeline_id
                    ) ORDER BY s.sort_order ASC, s.id ASC
                )
                FROM lead_pipeline_stages s
                WHERE s.lead_pipeline_id = p.id
            ), '[]'::jsonb),
            'leads_count', COALESCE(COUNT(l.id), 0)::int
        ) AS row_data
        FROM lead_pipelines p
        LEFT JOIN leads l ON l.lead_pipeline_id = p.id
        WHERE (p_search IS NULL OR p_search = '' OR p.name ILIKE '%' || p_search || '%')
        GROUP BY p.id
        ORDER BY p.is_default DESC, p.id ASC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_pipelines(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 696 (class 1255 OID 120477)
-- Name: get_all_platform_role_ids(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_platform_role_ids() RETURNS TABLE(id bigint)
    LANGUAGE sql STABLE
    AS $$
      SELECT role.id FROM public.platform_roles role;
    $$;


ALTER FUNCTION public.get_all_platform_role_ids() OWNER TO crm_saas_app;

--
-- TOC entry 847 (class 1255 OID 99562)
-- Name: get_all_roles(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_roles(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
        v_result JSONB;
    BEGIN
        SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
        FROM (
            SELECT jsonb_build_object(
                'id', r.id,
                'name', r.name,
                'description', r.description,
                'permission_type', r.permission_type,
                'permissions', r.permissions,
                'parent_role_id', r.parent_role_id,
                'created_by', r.created_by,
                'created_at', r.created_at,
                'updated_at', r.updated_at,
                'user_count', COALESCE(COUNT(u.id), 0)::int
            ) AS row_data
            FROM roles r
            LEFT JOIN users u ON u.role_id = r.id
            WHERE (p_search IS NULL OR p_search = '' OR r.name ILIKE '%' || p_search || '%' OR r.description ILIKE '%' || p_search || '%')
            GROUP BY r.id
            ORDER BY r.id ASC
        ) sub;

        RETURN v_result;
    END;
    $$;


ALTER FUNCTION public.get_all_roles(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 656 (class 1255 OID 99563)
-- Name: get_all_sources(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_sources(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', s.id,
            'name', s.name,
            'created_at', s.created_at,
            'updated_at', s.updated_at
        ) AS row_data
        FROM lead_sources s
        WHERE (p_search IS NULL OR p_search = '' OR s.name ILIKE '%' || p_search || '%')
        ORDER BY s.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_sources(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 632 (class 1255 OID 99564)
-- Name: get_all_tags(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_tags(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', t.id,
            'name', t.name,
            'color', t.color,
            'user_id', t.user_id,
            'created_at', t.created_at,
            'updated_at', t.updated_at
        ) AS row_data
        FROM tags t
        WHERE (p_search IS NULL OR p_search = '' OR t.name ILIKE '%' || p_search || '%')
        ORDER BY t.name ASC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_tags(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 831 (class 1255 OID 99565)
-- Name: get_all_types(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_types(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', t.id,
            'name', t.name,
            'created_at', t.created_at,
            'updated_at', t.updated_at
        ) AS row_data
        FROM lead_types t
        WHERE (p_search IS NULL OR p_search = '' OR t.name ILIKE '%' || p_search || '%')
        ORDER BY t.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_types(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 694 (class 1255 OID 99566)
-- Name: get_all_users(text, boolean, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_users(p_search text DEFAULT NULL::text, p_status boolean DEFAULT NULL::boolean, p_role_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', u.id,
            'name', u.name,
            'email', u.email,
            'status', u.status,
            'view_permission', u.view_permission,
            'role_id', u.role_id,
            'role_name', r.name,
            'image', u.image,
            'created_at', u.created_at,
            'updated_at', u.updated_at,
            'groups', COALESCE((
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'id', g.id,
                        'name', g.name
                    )
                )
            FROM groups g
            INNER JOIN user_groups ug ON ug.group_id = g.id
            WHERE ug.user_id = u.id
            ), '[]'::jsonb),
            'group_ids', COALESCE((
                SELECT jsonb_agg(ug.group_id)
                FROM user_groups ug
                WHERE ug.user_id = u.id
            ), '[]'::jsonb)
        ) AS row_data
        FROM users u
        LEFT JOIN roles r ON u.role_id = r.id
        WHERE (p_search IS NULL OR p_search = '' OR u.name ILIKE '%' || p_search || '%' OR u.email ILIKE '%' || p_search || '%')
          AND (p_status IS NULL OR u.status = p_status)
          AND (p_role_id IS NULL OR u.role_id = p_role_id)
        ORDER BY u.id ASC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_users(p_search text, p_status boolean, p_role_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 690 (class 1255 OID 99567)
-- Name: get_all_warehouses(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_warehouses(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', w.id,
            'name', w.name,
            'description', w.description,
            'contact_name', w.contact_name,
            'contact_emails', w.contact_emails,
            'contact_numbers', w.contact_numbers,
            'contact_address', w.contact_address,
            'custom_attributes', COALESCE(w.custom_attributes, '{}'::jsonb),
            'created_at', w.created_at,
            'updated_at', w.updated_at,
            'location_count', COALESCE(COUNT(wl.id), 0)::int
        ) AS row_data
        FROM warehouses w
        LEFT JOIN warehouse_locations wl ON wl.warehouse_id = w.id
        WHERE (
            p_search IS NULL 
            OR p_search = '' 
            OR w.name ILIKE '%' || p_search || '%' 
            OR w.contact_name ILIKE '%' || p_search || '%'
            OR w.description ILIKE '%' || p_search || '%'
        )
        GROUP BY w.id
        ORDER BY w.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_warehouses(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 758 (class 1255 OID 99568)
-- Name: get_all_web_forms(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_web_forms(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', f.id,
            'form_id', f.form_id,
            'title', f.title,
            'description', f.description,
            'submit_button_label', f.submit_button_label,
            'submit_success_action', f.submit_success_action,
            'submit_success_content', f.submit_success_content,
            'create_lead', f.create_lead,
            'lead_pipeline_id', f.lead_pipeline_id,
            'lead_pipeline_name', lp.name,
            'background_color', f.background_color,
            'form_background_color', f.form_background_color,
            'form_title_color', f.form_title_color,
            'form_submit_button_color', f.form_submit_button_color,
            'attribute_label_color', f.attribute_label_color,
            'attributes', COALESCE((
                SELECT jsonb_agg(jsonb_build_object(
                    'id', wfa.id,
                    'attribute_id', wfa.attribute_id,
                    'attribute_code', a.code,
                    'attribute_name', a.name,
                    'attribute_type', a.type,
                    'name', COALESCE(wfa.name, a.name),
                    'placeholder', wfa.placeholder,
                    'is_required', wfa.is_required,
                    'is_hidden', wfa.is_hidden,
                    'sort_order', wfa.sort_order
                ) ORDER BY wfa.sort_order ASC)
                FROM web_form_attributes wfa
                LEFT JOIN attributes a ON wfa.attribute_id = a.id
                WHERE wfa.web_form_id = f.id
            ), '[]'::jsonb),
            'created_at', f.created_at,
            'updated_at', f.updated_at
        ) AS row_data
        FROM web_forms f
        LEFT JOIN lead_pipelines lp ON f.lead_pipeline_id = lp.id
        WHERE (p_search IS NULL OR p_search = '' OR f.title ILIKE '%' || p_search || '%' OR f.form_id ILIKE '%' || p_search || '%')
        ORDER BY f.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_web_forms(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 808 (class 1255 OID 99569)
-- Name: get_all_webhooks(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_webhooks(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', w.id,
            'name', w.name,
            'entity_type', w.entity_type,
            'description', w.description,
            'method', w.method,
            'end_point', w.end_point,
            'query_params', COALESCE(w.query_params, '[]'::jsonb),
            'headers', COALESCE(w.headers, '[]'::jsonb),
            'payload_type', w.payload_type,
            'raw_payload_type', w.raw_payload_type,
            'payload', w.payload,
            'created_at', w.created_at,
            'updated_at', w.updated_at
        ) AS row_data
        FROM webhooks w
        WHERE (p_search IS NULL OR p_search = '' OR w.name ILIKE '%' || p_search || '%' OR w.end_point ILIKE '%' || p_search || '%' OR w.entity_type ILIKE '%' || p_search || '%')
        ORDER BY w.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_webhooks(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 692 (class 1255 OID 99570)
-- Name: get_all_workflows(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_all_workflows(p_search text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', w.id,
            'name', w.name,
            'description', w.description,
            'entity_type', w.entity_type,
            'event', w.event,
            'condition_type', w.condition_type,
            'conditions', COALESCE(w.conditions, '[]'::jsonb),
            'actions', COALESCE(w.actions, '[]'::jsonb),
            'created_at', w.created_at,
            'updated_at', w.updated_at
        ) AS row_data
        FROM workflows w
        WHERE (p_search IS NULL OR p_search = '' OR w.name ILIKE '%' || p_search || '%' OR w.entity_type ILIKE '%' || p_search || '%')
        ORDER BY w.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_all_workflows(p_search text) OWNER TO crm_saas_app;

--
-- TOC entry 700 (class 1255 OID 99571)
-- Name: get_attribute(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_attribute(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', a.id,
        'code', a.code,
        'name', a.name,
        'type', a.type,
        'lookup_type', a.lookup_type,
        'entity_type', a.entity_type,
        'sort_order', a.sort_order,
        'validation', a.validation,
        'is_required', a.is_required,
        'is_unique', a.is_unique,
        'quick_add', a.quick_add,
        'is_user_defined', a.is_user_defined,
        'created_at', a.created_at,
        'updated_at', a.updated_at,
        'options', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', ao.id,
                    'name', ao.name,
                    'sort_order', ao.sort_order
                ) ORDER BY ao.sort_order ASC, ao.id ASC
            )
            FROM attribute_options ao
            WHERE ao.attribute_id = a.id
        ), '[]'::jsonb)
    ) INTO v_result
    FROM attributes a
    WHERE a.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_attribute(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 695 (class 1255 OID 99572)
-- Name: get_campaign(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_campaign(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', c.id,
        'name', c.name,
        'subject', c.subject,
        'status', c.status,
        'type', c.type,
        'mail_to', c.mail_to,
        'spooling', c.spooling,
        'marketing_template_id', c.marketing_template_id,
        'marketing_event_id', c.marketing_event_id,
        'template_name', t.name,
        'event_name', e.name,
        'created_at', c.created_at,
        'updated_at', c.updated_at
    ) INTO v_result
    FROM marketing_campaigns c
    LEFT JOIN email_templates t ON c.marketing_template_id = t.id
    LEFT JOIN marketing_events e ON c.marketing_event_id = e.id
    WHERE c.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_campaign(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 642 (class 1255 OID 99573)
-- Name: get_email_template(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_email_template(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', e.id,
        'name', e.name,
        'subject', e.subject,
        'content', e.content,
        'created_at', e.created_at,
        'updated_at', e.updated_at
    ) INTO v_result
    FROM email_templates e
    WHERE e.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_email_template(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 556 (class 1255 OID 99574)
-- Name: get_entity_tags(text, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_entity_tags(p_entity_type text, p_entity_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    IF p_entity_type = 'person' THEN
        SELECT COALESCE(jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'color', t.color)), '[]'::jsonb) INTO v_result
        FROM tags t JOIN person_tags et ON t.id = et.tag_id WHERE et.person_id = p_entity_id;
    ELSIF p_entity_type = 'organization' THEN
        SELECT COALESCE(jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'color', t.color)), '[]'::jsonb) INTO v_result
        FROM tags t JOIN organization_tags et ON t.id = et.tag_id WHERE et.organization_id = p_entity_id;
    ELSIF p_entity_type = 'product' THEN
        SELECT COALESCE(jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'color', t.color)), '[]'::jsonb) INTO v_result
        FROM tags t JOIN product_tags et ON t.id = et.tag_id WHERE et.product_id = p_entity_id;
    ELSE
        SELECT COALESCE(jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'color', t.color)), '[]'::jsonb) INTO v_result
        FROM tags t JOIN lead_tags et ON t.id = et.tag_id WHERE et.lead_id = p_entity_id;
    END IF;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_entity_tags(p_entity_type text, p_entity_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 820 (class 1255 OID 99575)
-- Name: get_event(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_event(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', e.id,
        'name', e.name,
        'description', e.description,
        'date', e.date,
        'created_at', e.created_at,
        'updated_at', e.updated_at
    ) INTO v_result
    FROM marketing_events e
    WHERE e.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_event(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 633 (class 1255 OID 129342)
-- Name: get_expiring_subscriptions(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_expiring_subscriptions(p_days_ahead integer DEFAULT 7) RETURNS TABLE(id bigint, name text, slug text, admin_email text, admin_name text, ends_at timestamp with time zone, days_left integer)
    LANGUAGE plpgsql
    AS $$
    BEGIN
      RETURN QUERY
      SELECT t.id::BIGINT,
             t.name::TEXT,
             t.slug::TEXT,
             u.email::TEXT AS admin_email,
             u.name::TEXT AS admin_name,
             s.ends_at::TIMESTAMPTZ,
             EXTRACT(DAY FROM (s.ends_at - NOW()))::INTEGER AS days_left
        FROM public.saas_tenants t
        JOIN public.platform_subscriptions s ON s.tenant_id = t.id AND s.status = 'active'
        JOIN LATERAL (
          SELECT u_sub.email, u_sub.name FROM public.users u_sub
           WHERE u_sub.tenant_id = t.id AND u_sub.status = true
           ORDER BY u_sub.id ASC LIMIT 1
        ) u ON TRUE
       WHERE s.ends_at IS NOT NULL
         AND s.ends_at <= NOW() + (p_days_ahead || ' days')::INTERVAL
       ORDER BY s.ends_at ASC;
    END;
    $$;


ALTER FUNCTION public.get_expiring_subscriptions(p_days_ahead integer) OWNER TO crm_saas_app;

--
-- TOC entry 409 (class 1259 OID 99576)
-- Name: google_contact_accounts; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.google_contact_accounts (
    id bigint NOT NULL,
    user_id integer NOT NULL,
    google_email character varying(255) NOT NULL,
    access_token text NOT NULL,
    refresh_token text,
    expires_at timestamp with time zone,
    scopes text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    expires_in integer DEFAULT 3600,
    token_type character varying(50) DEFAULT 'Bearer'::character varying,
    is_active boolean DEFAULT true,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.google_contact_accounts FORCE ROW LEVEL SECURITY;


ALTER TABLE public.google_contact_accounts OWNER TO crm_saas_app;

--
-- TOC entry 664 (class 1255 OID 99589)
-- Name: get_google_account(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_google_account(p_id integer) RETURNS SETOF public.google_contact_accounts
    LANGUAGE plpgsql
    AS $$
      BEGIN
          RETURN QUERY
          SELECT * FROM google_contact_accounts WHERE id = p_id AND is_active = TRUE;
      END;
      $$;


ALTER FUNCTION public.get_google_account(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 662 (class 1255 OID 99590)
-- Name: get_google_accounts(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_google_accounts(p_user_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', a.id,
            'user_id', a.user_id,
            'google_email', a.google_email,
            'is_active', a.is_active,
            'created_at', a.created_at,
            'updated_at', a.updated_at
        ) AS row_data
        FROM google_contact_accounts a
        WHERE a.user_id = p_user_id AND a.is_active = TRUE
        ORDER BY a.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_google_accounts(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 619 (class 1255 OID 99591)
-- Name: get_google_export_batches(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_google_export_batches(p_user_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT COALESCE(jsonb_agg(row_data), '[]'::jsonb) INTO v_result
    FROM (
        SELECT jsonb_build_object(
            'id', b.id,
            'user_id', b.user_id,
            'account_id', b.account_id,
            'google_email', a.google_email,
            'total_contacts', b.total_contacts,
            'exported_count', b.exported_count,
            'status', b.status,
            'details', b.details,
            'created_at', b.created_at
        ) AS row_data
        FROM contact_export_batches b
        LEFT JOIN google_contact_accounts a ON b.account_id = a.id
        WHERE (p_user_id IS NULL OR b.user_id = p_user_id)
        ORDER BY b.id DESC
    ) sub;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_google_export_batches(p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 713 (class 1255 OID 99592)
-- Name: get_group(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_group(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', g.id,
        'name', g.name,
        'description', g.description,
        'created_at', g.created_at,
        'updated_at', g.updated_at,
        'user_count', COALESCE((SELECT COUNT(*) FROM user_groups WHERE group_id = g.id), 0),
        'users', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', u.id,
                    'name', u.name,
                    'email', u.email
                )
            )
            FROM users u
            INNER JOIN user_groups ug ON ug.user_id = u.id
            WHERE ug.group_id = g.id
        ), '[]'::jsonb)
    ) INTO v_result
    FROM groups g
    WHERE g.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_group(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 848 (class 1255 OID 129340)
-- Name: get_or_create_tenant_admin_user_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_or_create_tenant_admin_user_for_impersonation(p_tenant_id bigint) RETURNS TABLE(id bigint, name text, email text, tenant_id bigint, role_id bigint, role_name text)
    LANGUAGE plpgsql
    AS $$
    DECLARE
      v_user RECORD;
      v_tenant RECORD;
      v_role_id BIGINT;
    BEGIN
      -- 1. Try to find existing admin or active user for the tenant
      SELECT u.id::BIGINT,
             u.name::TEXT,
             u.email::TEXT,
             u.tenant_id::BIGINT,
             u.role_id::BIGINT,
             r.name::TEXT AS role_name
        INTO v_user
        FROM public.users u
        LEFT JOIN public.roles r ON r.id = u.role_id
       WHERE u.tenant_id = p_tenant_id
       ORDER BY CASE WHEN LOWER(COALESCE(r.name, '')) IN ('admin', 'administrator') THEN 0 ELSE 1 END,
                CASE WHEN u.status = true THEN 0 ELSE 1 END,
                u.id ASC
       LIMIT 1;

      IF v_user.id IS NOT NULL THEN
        RETURN QUERY SELECT v_user.id, v_user.name, v_user.email, v_user.tenant_id, v_user.role_id, v_user.role_name;
        RETURN;
      END IF;

      -- 2. If no user exists, fetch tenant details to generate a fallback admin
      SELECT t.id, t.name, t.slug INTO v_tenant
        FROM public.saas_tenants t
       WHERE t.id = p_tenant_id;

      IF NOT FOUND THEN
        RETURN;
      END IF;

      -- 3. Check or create Administrator role
      SELECT r.id INTO v_role_id
        FROM public.roles r
       WHERE r.tenant_id = p_tenant_id
         AND LOWER(r.name) IN ('admin', 'administrator')
       LIMIT 1;

      IF v_role_id IS NULL THEN
        INSERT INTO public.roles (name, description, permission_type, tenant_id)
        VALUES ('Administrator', 'Full system access', 'all', p_tenant_id)
        RETURNING roles.id INTO v_role_id;
      END IF;

      -- 4. Create fallback administrator user
      RETURN QUERY
      INSERT INTO public.users (name, email, password, tenant_id, role_id, status)
      VALUES (
        COALESCE(v_tenant.name, 'Tenant') || ' Administrator',
        'admin@' || COALESCE(v_tenant.slug, 'crm') || '.localhost',
        'managed_tenant_sso',
        p_tenant_id,
        v_role_id,
        true
      )
      RETURNING users.id::BIGINT, users.name::TEXT, users.email::TEXT, users.tenant_id::BIGINT, users.role_id::BIGINT, 'admin'::TEXT AS role_name;
    END;
    $$;


ALTER FUNCTION public.get_or_create_tenant_admin_user_for_impersonation(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 537 (class 1255 OID 99593)
-- Name: get_organization(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_organization(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result jsonb;
BEGIN
    SELECT row_to_json(o)::jsonb INTO v_result
    FROM organizations o
    WHERE o.id = p_id;
    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_organization(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 835 (class 1255 OID 99594)
-- Name: get_person(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_person(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', p.id,
        'name', p.name,
        'emails', p.emails,
        'contact_numbers', p.contact_numbers,
        'organization_id', p.organization_id,
        'organization_name', o.name,
        'job_title', p.job_title,
        'user_id', p.user_id,
        'sales_owner_name', u.name,
        'custom_attributes', COALESCE(p.custom_attributes, '{}'::jsonb),
        'created_at', p.created_at,
        'updated_at', p.updated_at,
        'activities', COALESCE((
            SELECT jsonb_agg(a.*)
            FROM activities a
            INNER JOIN activity_participants ap ON ap.activity_id = a.id
            WHERE ap.person_id = p.id
        ), '[]'::jsonb),
        'leads', COALESCE((
            SELECT jsonb_agg(l.*)
            FROM leads l
            WHERE l.person_id = p.id
        ), '[]'::jsonb)
    ) INTO v_result
    FROM persons p
    LEFT JOIN organizations o ON p.organization_id = o.id
    LEFT JOIN users u ON p.user_id = u.id
    WHERE p.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_person(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 733 (class 1255 OID 99595)
-- Name: get_pipeline(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_pipeline(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', p.id,
        'name', p.name,
        'rotten_days', p.rotten_days,
        'is_default', p.is_default,
        'created_at', p.created_at,
        'updated_at', p.updated_at,
        'stages', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', s.id,
                    'name', s.name,
                    'code', s.code,
                    'probability', s.probability,
                    'sort_order', s.sort_order,
                    'lead_pipeline_id', s.lead_pipeline_id
                ) ORDER BY s.sort_order ASC, s.id ASC
            )
            FROM lead_pipeline_stages s
            WHERE s.lead_pipeline_id = p.id
        ), '[]'::jsonb),
        'leads_count', COALESCE((SELECT COUNT(*) FROM leads WHERE lead_pipeline_id = p.id), 0)
    ) INTO v_result
    FROM lead_pipelines p
    WHERE p.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_pipeline(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 659 (class 1255 OID 120476)
-- Name: get_platform_role_descendant_ids(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_platform_role_descendant_ids(p_platform_role_id bigint) RETURNS TABLE(id bigint)
    LANGUAGE sql STABLE
    AS $$
      WITH RECURSIVE descendants(id) AS (
        SELECT role.id FROM public.platform_roles role WHERE role.id = p_platform_role_id
        UNION
        SELECT child.id
          FROM public.platform_roles child
          JOIN descendants parent ON child.parent_role_id = parent.id
      )
      SELECT descendants.id FROM descendants;
    $$;


ALTER FUNCTION public.get_platform_role_descendant_ids(p_platform_role_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 838 (class 1255 OID 129341)
-- Name: get_platform_sidebar_counts(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_platform_sidebar_counts() RETURNS TABLE(organizations integer, subscriptions integer, payments integer, demos integer, notifications integer)
    LANGUAGE plpgsql
    AS $$
    BEGIN
      RETURN QUERY
      SELECT
        (SELECT COUNT(*)::INTEGER FROM public.saas_tenants),
        (SELECT COUNT(*)::INTEGER FROM public.platform_subscriptions WHERE status IN ('pending', 'trialing')),
        (SELECT COUNT(*)::INTEGER FROM public.platform_payments WHERE status = 'pending'),
        (SELECT COUNT(*)::INTEGER FROM public.platform_demo_requests WHERE status = 'new'),
        (SELECT COUNT(*)::INTEGER FROM public.platform_notifications WHERE is_read = FALSE);
    END;
    $$;


ALTER FUNCTION public.get_platform_sidebar_counts() OWNER TO crm_saas_app;

--
-- TOC entry 667 (class 1255 OID 99596)
-- Name: get_role(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_role(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
        v_result JSONB;
    BEGIN
        SELECT jsonb_build_object(
            'id', r.id,
            'name', r.name,
            'description', r.description,
            'permission_type', r.permission_type,
            'permissions', r.permissions,
            'parent_role_id', r.parent_role_id,
            'created_by', r.created_by,
            'created_at', r.created_at,
            'updated_at', r.updated_at,
            'user_count', COALESCE((SELECT COUNT(*) FROM users WHERE role_id = r.id), 0)
        ) INTO v_result
        FROM roles r
        WHERE r.id = p_id;

        RETURN v_result;
    END;
    $$;


ALTER FUNCTION public.get_role(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 655 (class 1255 OID 120485)
-- Name: get_saas_tenant(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_saas_tenant(p_tenant_id bigint) RETURNS jsonb
    LANGUAGE sql STABLE
    AS $$
      SELECT to_jsonb(tenant)
        FROM public.saas_tenants tenant
       WHERE tenant.id = p_tenant_id;
    $$;


ALTER FUNCTION public.get_saas_tenant(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 763 (class 1255 OID 129338)
-- Name: get_saas_tenant_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_saas_tenant_for_impersonation(p_tenant_id bigint) RETURNS TABLE(id bigint, name text, slug text, domain text, status text, settings jsonb, subscription_expiry_date timestamp with time zone)
    LANGUAGE plpgsql
    AS $$
    BEGIN
      RETURN QUERY
      SELECT t.id,
             t.name::TEXT,
             t.slug::TEXT,
             t.domain::TEXT,
             t.status::TEXT,
             t.settings,
             COALESCE(sub.ends_at, (t.settings->>'subscription_expiry_date')::timestamptz) AS subscription_expiry_date
        FROM public.saas_tenants t
        LEFT JOIN (
          SELECT DISTINCT ON (ps.tenant_id) ps.tenant_id, ps.ends_at
            FROM public.platform_subscriptions ps
           ORDER BY ps.tenant_id, ps.id DESC
        ) sub ON sub.tenant_id = t.id
       WHERE t.id = p_tenant_id;
    END;
    $$;


ALTER FUNCTION public.get_saas_tenant_for_impersonation(p_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 747 (class 1255 OID 99597)
-- Name: get_source(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_source(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', s.id,
        'name', s.name,
        'created_at', s.created_at,
        'updated_at', s.updated_at
    ) INTO v_result
    FROM lead_sources s
    WHERE s.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_source(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 773 (class 1255 OID 120488)
-- Name: get_super_admin_metrics(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_super_admin_metrics() RETURNS TABLE(total_tenants integer, active_tenants integer, total_users integer, total_leads integer)
    LANGUAGE sql STABLE
    AS $$
      SELECT (SELECT COUNT(*)::INTEGER FROM public.saas_tenants),
             (SELECT COUNT(*)::INTEGER FROM public.saas_tenants WHERE status = 'active'),
             (SELECT COUNT(*)::INTEGER FROM public.users),
             (SELECT COUNT(*)::INTEGER FROM public.leads);
    $$;


ALTER FUNCTION public.get_super_admin_metrics() OWNER TO crm_saas_app;

--
-- TOC entry 603 (class 1255 OID 99598)
-- Name: get_tag(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_tag(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', t.id,
        'name', t.name,
        'color', t.color,
        'user_id', t.user_id,
        'created_at', t.created_at,
        'updated_at', t.updated_at
    ) INTO v_result
    FROM tags t
    WHERE t.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_tag(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 832 (class 1255 OID 99599)
-- Name: get_type(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_type(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', t.id,
        'name', t.name,
        'created_at', t.created_at,
        'updated_at', t.updated_at
    ) INTO v_result
    FROM lead_types t
    WHERE t.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_type(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 787 (class 1255 OID 99600)
-- Name: get_user(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_user(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', u.id,
        'name', u.name,
        'email', u.email,
        'status', u.status,
        'view_permission', u.view_permission,
        'role_id', u.role_id,
        'role_name', r.name,
        'image', u.image,
        'created_at', u.created_at,
        'updated_at', u.updated_at,
        'groups', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', g.id,
                    'name', g.name
                )
            )
            FROM groups g
            INNER JOIN user_groups ug ON ug.group_id = g.id
            WHERE ug.user_id = u.id
        ), '[]'::jsonb),
        'group_ids', COALESCE((
            SELECT jsonb_agg(ug.group_id)
            FROM user_groups ug
            WHERE ug.user_id = u.id
        ), '[]'::jsonb)
    ) INTO v_result
    FROM users u
    LEFT JOIN roles r ON u.role_id = r.id
    WHERE u.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_user(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 729 (class 1255 OID 129339)
-- Name: get_user_for_impersonation(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_user_for_impersonation(p_user_id bigint) RETURNS TABLE(id bigint, name text, email text, tenant_id bigint, tenant_slug text, tenant_name text, tenant_status text, subscription_expiry_date timestamp with time zone, role_id bigint, role_name text)
    LANGUAGE plpgsql
    AS $$
    BEGIN
      RETURN QUERY
      SELECT u.id::BIGINT,
             u.name::TEXT,
             u.email::TEXT,
             u.tenant_id::BIGINT,
             t.slug::TEXT AS tenant_slug,
             t.name::TEXT AS tenant_name,
             t.status::TEXT AS tenant_status,
             COALESCE(sub.ends_at, (t.settings->>'subscription_expiry_date')::timestamptz) AS subscription_expiry_date,
             u.role_id::BIGINT,
             r.name::TEXT AS role_name
        FROM public.users u
        LEFT JOIN public.saas_tenants t ON t.id = u.tenant_id
        LEFT JOIN (
          SELECT DISTINCT ON (ps.tenant_id) ps.tenant_id, ps.ends_at
            FROM public.platform_subscriptions ps
           ORDER BY ps.tenant_id, ps.id DESC
        ) sub ON sub.tenant_id = t.id
        LEFT JOIN public.roles r ON r.id = u.role_id
       WHERE u.id = p_user_id;
    END;
    $$;


ALTER FUNCTION public.get_user_for_impersonation(p_user_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 767 (class 1255 OID 99601)
-- Name: get_warehouse(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_warehouse(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', w.id,
        'name', w.name,
        'description', w.description,
        'contact_name', w.contact_name,
        'contact_emails', w.contact_emails,
        'contact_numbers', w.contact_numbers,
        'contact_address', w.contact_address,
        'custom_attributes', COALESCE(w.custom_attributes, '{}'::jsonb),
        'created_at', w.created_at,
        'updated_at', w.updated_at,
        'locations', COALESCE((
            SELECT jsonb_agg(
                jsonb_build_object(
                    'id', wl.id,
                    'name', wl.name,
                    'created_at', wl.created_at
                ) ORDER BY wl.id ASC
            )
            FROM warehouse_locations wl
            WHERE wl.warehouse_id = w.id
        ), '[]'::jsonb),
        'location_count', COALESCE((SELECT COUNT(*) FROM warehouse_locations wl WHERE wl.warehouse_id = w.id), 0)
    ) INTO v_result
    FROM warehouses w
    WHERE w.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_warehouse(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 566 (class 1255 OID 99602)
-- Name: get_web_form(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_web_form(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', f.id,
        'form_id', f.form_id,
        'title', f.title,
        'description', f.description,
        'submit_button_label', f.submit_button_label,
        'submit_success_action', f.submit_success_action,
        'submit_success_content', f.submit_success_content,
        'create_lead', f.create_lead,
        'lead_pipeline_id', f.lead_pipeline_id,
        'lead_pipeline_name', lp.name,
        'background_color', f.background_color,
        'form_background_color', f.form_background_color,
        'form_title_color', f.form_title_color,
        'form_submit_button_color', f.form_submit_button_color,
        'attribute_label_color', f.attribute_label_color,
        'attributes', COALESCE((
            SELECT jsonb_agg(jsonb_build_object(
                'id', wfa.id,
                'attribute_id', wfa.attribute_id,
                'attribute_code', a.code,
                'attribute_name', a.name,
                'attribute_type', a.type,
                'name', COALESCE(wfa.name, a.name),
                'placeholder', wfa.placeholder,
                'is_required', wfa.is_required,
                'is_hidden', wfa.is_hidden,
                'sort_order', wfa.sort_order
            ) ORDER BY wfa.sort_order ASC)
            FROM web_form_attributes wfa
            LEFT JOIN attributes a ON wfa.attribute_id = a.id
            WHERE wfa.web_form_id = f.id
        ), '[]'::jsonb),
        'created_at', f.created_at,
        'updated_at', f.updated_at
    ) INTO v_result
    FROM web_forms f
    LEFT JOIN lead_pipelines lp ON f.lead_pipeline_id = lp.id
    WHERE f.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_web_form(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 630 (class 1255 OID 99603)
-- Name: get_web_form_by_form_id(character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_web_form_by_form_id(p_form_id character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', f.id,
        'form_id', f.form_id,
        'title', f.title,
        'description', f.description,
        'submit_button_label', f.submit_button_label,
        'submit_success_action', f.submit_success_action,
        'submit_success_content', f.submit_success_content,
        'create_lead', f.create_lead,
        'lead_pipeline_id', f.lead_pipeline_id,
        'lead_pipeline_name', lp.name,
        'background_color', f.background_color,
        'form_background_color', f.form_background_color,
        'form_title_color', f.form_title_color,
        'form_submit_button_color', f.form_submit_button_color,
        'attribute_label_color', f.attribute_label_color,
        'attributes', COALESCE((
            SELECT jsonb_agg(jsonb_build_object(
                'id', wfa.id,
                'attribute_id', wfa.attribute_id,
                'attribute_code', a.code,
                'attribute_name', a.name,
                'attribute_type', a.type,
                'name', COALESCE(wfa.name, a.name),
                'placeholder', wfa.placeholder,
                'is_required', wfa.is_required,
                'is_hidden', wfa.is_hidden,
                'sort_order', wfa.sort_order
            ) ORDER BY wfa.sort_order ASC)
            FROM web_form_attributes wfa
            LEFT JOIN attributes a ON wfa.attribute_id = a.id
            WHERE wfa.web_form_id = f.id
        ), '[]'::jsonb),
        'created_at', f.created_at,
        'updated_at', f.updated_at
    ) INTO v_result
    FROM web_forms f
    LEFT JOIN lead_pipelines lp ON f.lead_pipeline_id = lp.id
    WHERE f.form_id = p_form_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_web_form_by_form_id(p_form_id character varying) OWNER TO crm_saas_app;

--
-- TOC entry 410 (class 1259 OID 99604)
-- Name: web_form_submissions; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.web_form_submissions (
    id integer NOT NULL,
    web_form_id integer,
    form_id character varying(255) NOT NULL,
    form_title character varying(255),
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.web_form_submissions FORCE ROW LEVEL SECURITY;


ALTER TABLE public.web_form_submissions OWNER TO crm_saas_app;

--
-- TOC entry 577 (class 1255 OID 99615)
-- Name: get_web_form_submissions(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_web_form_submissions(p_web_form_id integer DEFAULT NULL::integer) RETURNS SETOF public.web_form_submissions
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      BEGIN
          IF p_web_form_id IS NOT NULL AND p_web_form_id > 0 THEN
              RETURN QUERY 
              SELECT * FROM web_form_submissions 
              WHERE web_form_id = p_web_form_id 
              ORDER BY id DESC;
          ELSE
              RETURN QUERY 
              SELECT * FROM web_form_submissions 
              ORDER BY id DESC 
              LIMIT 200;
          END IF;
      END;
      $$;


ALTER FUNCTION public.get_web_form_submissions(p_web_form_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 735 (class 1255 OID 99616)
-- Name: get_webhook(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_webhook(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', w.id,
        'name', w.name,
        'entity_type', w.entity_type,
        'description', w.description,
        'method', w.method,
        'end_point', w.end_point,
        'query_params', COALESCE(w.query_params, '[]'::jsonb),
        'headers', COALESCE(w.headers, '[]'::jsonb),
        'payload_type', w.payload_type,
        'raw_payload_type', w.raw_payload_type,
        'payload', w.payload,
        'created_at', w.created_at,
        'updated_at', w.updated_at
    ) INTO v_result
    FROM webhooks w
    WHERE w.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_webhook(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 697 (class 1255 OID 99617)
-- Name: get_workflow(integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.get_workflow(p_id integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'id', w.id,
        'name', w.name,
        'description', w.description,
        'entity_type', w.entity_type,
        'event', w.event,
        'condition_type', w.condition_type,
        'conditions', COALESCE(w.conditions, '[]'::jsonb),
        'actions', COALESCE(w.actions, '[]'::jsonb),
        'created_at', w.created_at,
        'updated_at', w.updated_at
    ) INTO v_result
    FROM workflows w
    WHERE w.id = p_id;

    RETURN v_result;
END;
$$;


ALTER FUNCTION public.get_workflow(p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 810 (class 1255 OID 120482)
-- Name: list_saas_tenants_with_stats(); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.list_saas_tenants_with_stats() RETURNS TABLE(id bigint, name text, slug text, domain text, status text, plan text, logo_url text, settings jsonb, created_at timestamp with time zone, updated_at timestamp with time zone, user_count integer, lead_count integer)
    LANGUAGE sql STABLE
    AS $$
      SELECT tenant.id::BIGINT,
             tenant.name::TEXT,
             tenant.slug::TEXT,
             tenant.domain::TEXT,
             tenant.status::TEXT,
             tenant.plan::TEXT,
             tenant.logo_url::TEXT,
             tenant.settings::JSONB,
             tenant.created_at::TIMESTAMPTZ,
             tenant.updated_at::TIMESTAMPTZ,
             COALESCE(users.user_count, 0)::INTEGER,
             COALESCE(leads.lead_count, 0)::INTEGER
        FROM public.saas_tenants tenant
        LEFT JOIN (
          SELECT app_user.tenant_id, COUNT(*)::INTEGER AS user_count
            FROM public.users app_user
           GROUP BY app_user.tenant_id
        ) users ON users.tenant_id = tenant.id
        LEFT JOIN (
          SELECT lead.tenant_id, COUNT(*)::INTEGER AS lead_count
            FROM public.leads lead
           GROUP BY lead.tenant_id
        ) leads ON leads.tenant_id = tenant.id
       ORDER BY tenant.id DESC;
    $$;


ALTER FUNCTION public.list_saas_tenants_with_stats() OWNER TO crm_saas_app;

--
-- TOC entry 560 (class 1255 OID 120478)
-- Name: load_super_admin_access(bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.load_super_admin_access(p_admin_id bigint) RETURNS TABLE(id bigint, name text, email text, status text, platform_role_id bigint, is_platform_owner boolean, role_name text)
    LANGUAGE sql STABLE
    AS $$
      SELECT admin.id::BIGINT,
             admin.name::TEXT,
             admin.email::TEXT,
             admin.status::TEXT,
             admin.platform_role_id::BIGINT,
             (admin.is_platform_owner OR LOWER(admin.email) = 'superadmin@crm.com'),
             role.name::TEXT
        FROM public.saas_super_admins admin
        LEFT JOIN public.platform_roles role ON role.id = admin.platform_role_id
       WHERE admin.id = p_admin_id;
    $$;


ALTER FUNCTION public.load_super_admin_access(p_admin_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 742 (class 1255 OID 120489)
-- Name: provision_saas_tenant(jsonb, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.provision_saas_tenant(p_tenant jsonb, p_admin jsonb, p_trial_subscription jsonb DEFAULT NULL::jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      tenant_row public.saas_tenants%ROWTYPE;
      admin_user_row RECORD;
      provisioned_tenant_id public.saas_tenants.id%TYPE;
      admin_role_id public.roles.id%TYPE;
      pipeline_id public.lead_pipelines.id%TYPE;
    BEGIN
      INSERT INTO public.saas_tenants (name, slug, plan, status, logo_url, settings)
      VALUES (
        p_tenant->>'name',
        p_tenant->>'slug',
        COALESCE(p_tenant->>'plan', 'pro'),
        'active',
        NULLIF(p_tenant->>'logo_url', ''),
        p_tenant->'settings'
      )
      RETURNING * INTO tenant_row;
      provisioned_tenant_id := tenant_row.id;

      IF p_trial_subscription IS NOT NULL AND p_trial_subscription <> 'null'::JSONB THEN
        INSERT INTO public.platform_subscriptions
          (tenant_id, pricing_tier_id, status, starts_at, ends_at, auto_renew, notes)
        VALUES (
          provisioned_tenant_id,
          NULLIF(p_trial_subscription->>'pricing_tier_id', '')::BIGINT,
          'trialing',
          NOW(),
          (p_trial_subscription->>'ends_at')::TIMESTAMPTZ,
          FALSE,
          'Activated from a demo request'
        );
      END IF;

      PERFORM set_config('app.current_tenant_id', provisioned_tenant_id::TEXT, TRUE);
      PERFORM set_config('app.is_super_admin', 'true', TRUE);

      INSERT INTO public.roles (name, description, permission_type, tenant_id)
      VALUES ('Administrator', 'Full system access', 'all', provisioned_tenant_id)
      RETURNING id INTO admin_role_id;

      INSERT INTO public.users (name, email, password, status, role_id, tenant_id)
      VALUES (
        p_admin->>'name',
        LOWER(p_admin->>'email'),
        p_admin->>'password_hash',
        TRUE,
        admin_role_id,
        provisioned_tenant_id
      )
      RETURNING id, name, email, role_id, tenant_id INTO admin_user_row;

      INSERT INTO public.lead_pipelines (name, is_default, rotten_days, tenant_id)
      VALUES ('Default Pipeline', TRUE, 30, provisioned_tenant_id)
      RETURNING id INTO pipeline_id;

      INSERT INTO public.lead_pipeline_stages
        (lead_pipeline_id, code, name, probability, sort_order, tenant_id)
      VALUES
        (pipeline_id, 'new', 'New Lead', 10, 1, provisioned_tenant_id),
        (pipeline_id, 'contacted', 'Contacted', 30, 2, provisioned_tenant_id),
        (pipeline_id, 'proposal', 'Proposal Sent', 60, 3, provisioned_tenant_id),
        (pipeline_id, 'negotiation', 'Negotiation', 80, 4, provisioned_tenant_id),
        (pipeline_id, 'won', 'Won', 100, 5, provisioned_tenant_id),
        (pipeline_id, 'lost', 'Lost', 0, 6, provisioned_tenant_id);

      INSERT INTO public.lead_sources (name, tenant_id)
      SELECT source.name, provisioned_tenant_id
        FROM unnest(ARRAY['Website Form', 'Direct Call', 'Email Campaign', 'Referral', 'Social Media']) AS source(name)
      ON CONFLICT DO NOTHING;

      INSERT INTO public.lead_types (name, tenant_id)
      SELECT lead_type.name, provisioned_tenant_id
        FROM unnest(ARRAY['New Business', 'Existing Customer Upgrade', 'Partnership']) AS lead_type(name)
      ON CONFLICT DO NOTHING;

      RETURN jsonb_build_object(
        'tenant', to_jsonb(tenant_row),
        'adminUser', to_jsonb(admin_user_row)
      );
    END;
    $$;


ALTER FUNCTION public.provision_saas_tenant(p_tenant jsonb, p_admin jsonb, p_trial_subscription jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 779 (class 1255 OID 120475)
-- Name: resolve_platform_role_permissions(bigint, text[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.resolve_platform_role_permissions(p_platform_role_id bigint, p_all_permissions text[]) RETURNS text[]
    LANGUAGE sql STABLE
    AS $$
      WITH RECURSIVE role_hierarchy AS (
        SELECT id, parent_role_id, permission_type, permissions
          FROM public.platform_roles
         WHERE id = p_platform_role_id
        UNION
        SELECT parent.id, parent.parent_role_id, parent.permission_type, parent.permissions
          FROM public.platform_roles parent
          JOIN role_hierarchy child ON child.parent_role_id = parent.id
      ),
      permission_rows AS (
        SELECT permission_value.permission
          FROM role_hierarchy role
          CROSS JOIN LATERAL (
          SELECT jsonb_array_elements_text(
            CASE WHEN jsonb_typeof(role.permissions) = 'array'
              THEN role.permissions ELSE '[]'::JSONB END
          ) AS permission
          UNION ALL
          SELECT permission.key
            FROM jsonb_each(
              CASE WHEN jsonb_typeof(role.permissions) = 'object'
                THEN role.permissions ELSE '{}'::JSONB END
            ) permission
           WHERE permission.value = 'true'::jsonb
          ) permission_value
      )
      SELECT CASE
        WHEN EXISTS (SELECT 1 FROM role_hierarchy WHERE permission_type = 'all')
          THEN COALESCE(p_all_permissions, ARRAY[]::TEXT[])
        ELSE ARRAY(
          SELECT DISTINCT permission
            FROM permission_rows
           WHERE permission = ANY(COALESCE(p_all_permissions, ARRAY[]::TEXT[]))
           ORDER BY permission
        )
      END;
    $$;


ALTER FUNCTION public.resolve_platform_role_permissions(p_platform_role_id bigint, p_all_permissions text[]) OWNER TO crm_saas_app;

--
-- TOC entry 546 (class 1255 OID 120484)
-- Name: saas_tenant_slug_conflicts(text, bigint); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.saas_tenant_slug_conflicts(p_slug text, p_exclude_tenant_id bigint) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
      SELECT EXISTS (
        SELECT 1
          FROM public.saas_tenants tenant
         WHERE tenant.slug = p_slug
           AND tenant.id <> p_exclude_tenant_id
      );
    $$;


ALTER FUNCTION public.saas_tenant_slug_conflicts(p_slug text, p_exclude_tenant_id bigint) OWNER TO crm_saas_app;

--
-- TOC entry 811 (class 1255 OID 120483)
-- Name: saas_tenant_slug_exists(text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.saas_tenant_slug_exists(p_slug text) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
      SELECT EXISTS (
        SELECT 1 FROM public.saas_tenants tenant WHERE tenant.slug = p_slug
      );
    $$;


ALTER FUNCTION public.saas_tenant_slug_exists(p_slug text) OWNER TO crm_saas_app;

--
-- TOC entry 654 (class 1255 OID 99618)
-- Name: save_attribute(character varying, character varying, character varying, character varying, character varying, boolean, boolean, character varying, integer, jsonb, integer, boolean, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_attribute(p_code character varying, p_name character varying, p_type character varying, p_entity_type character varying, p_lookup_type character varying DEFAULT NULL::character varying, p_is_required boolean DEFAULT false, p_is_unique boolean DEFAULT false, p_validation character varying DEFAULT NULL::character varying, p_id integer DEFAULT NULL::integer, p_options jsonb DEFAULT NULL::jsonb, p_sort_order integer DEFAULT 0, p_quick_add boolean DEFAULT false, p_is_user_defined boolean DEFAULT true) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_attr_id INTEGER;
    v_opt RECORD;
    v_opt_name TEXT;
    v_opt_sort INTEGER;
    v_idx INTEGER := 0;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing attribute
        UPDATE attributes
        SET code = COALESCE(p_code, code),
            name = COALESCE(p_name, name),
            type = COALESCE(p_type, type),
            entity_type = COALESCE(p_entity_type, entity_type),
            lookup_type = p_lookup_type,
            is_required = COALESCE(p_is_required, is_required),
            is_unique = COALESCE(p_is_unique, is_unique),
            validation = p_validation,
            sort_order = COALESCE(p_sort_order, sort_order),
            quick_add = COALESCE(p_quick_add, quick_add),
            is_user_defined = COALESCE(p_is_user_defined, is_user_defined),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_attr_id;

        IF v_attr_id IS NULL THEN
            RAISE EXCEPTION 'Attribute with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new attribute
        INSERT INTO attributes (
            code, name, type, entity_type, lookup_type, is_required, is_unique, validation, sort_order, quick_add, is_user_defined, created_at, updated_at
        )
        VALUES (
            p_code, p_name, p_type, p_entity_type, p_lookup_type, COALESCE(p_is_required, FALSE), COALESCE(p_is_unique, FALSE), p_validation, COALESCE(p_sort_order, 0), COALESCE(p_quick_add, FALSE), COALESCE(p_is_user_defined, TRUE), NOW(), NOW()
        )
        RETURNING id INTO v_attr_id;
    END IF;

    -- Sync options if provided
    IF p_options IS NOT NULL AND jsonb_typeof(p_options) = 'array' THEN
        DELETE FROM attribute_options WHERE attribute_id = v_attr_id;
        FOR v_opt IN SELECT * FROM jsonb_array_elements(p_options)
        LOOP
            v_idx := v_idx + 1;
            IF jsonb_typeof(v_opt.value) = 'string' THEN
                v_opt_name := TRIM(v_opt.value #>> '{}');
                v_opt_sort := v_idx;
            ELSIF jsonb_typeof(v_opt.value) = 'object' THEN
                v_opt_name := TRIM(v_opt.value ->> 'name');
                v_opt_sort := COALESCE((v_opt.value ->> 'sort_order')::INTEGER, v_idx);
            ELSE
                v_opt_name := NULL;
                v_opt_sort := v_idx;
            END IF;

            IF v_opt_name IS NOT NULL AND v_opt_name != '' THEN
                INSERT INTO attribute_options (attribute_id, name, sort_order)
                VALUES (v_attr_id, v_opt_name, v_opt_sort);
            END IF;
        END LOOP;
    END IF;

    RETURN get_attribute(v_attr_id);
END;
$$;


ALTER FUNCTION public.save_attribute(p_code character varying, p_name character varying, p_type character varying, p_entity_type character varying, p_lookup_type character varying, p_is_required boolean, p_is_unique boolean, p_validation character varying, p_id integer, p_options jsonb, p_sort_order integer, p_quick_add boolean, p_is_user_defined boolean) OWNER TO crm_saas_app;

--
-- TOC entry 732 (class 1255 OID 99619)
-- Name: save_campaign(character varying, character varying, boolean, character varying, character varying, character varying, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_campaign(p_name character varying, p_subject character varying, p_status boolean, p_type character varying, p_mail_to character varying, p_spooling character varying, p_marketing_template_id integer, p_marketing_event_id integer, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE marketing_campaigns
        SET name = COALESCE(p_name, name),
            subject = COALESCE(p_subject, subject),
            status = COALESCE(p_status, status),
            type = COALESCE(p_type, type),
            mail_to = COALESCE(p_mail_to, mail_to),
            spooling = COALESCE(p_spooling, spooling),
            marketing_template_id = p_marketing_template_id,
            marketing_event_id = p_marketing_event_id,
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Campaign with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO marketing_campaigns (
            name, subject, status, type, mail_to, spooling, marketing_template_id, marketing_event_id, created_at, updated_at
        )
        VALUES (
            p_name, p_subject, COALESCE(p_status, false), COALESCE(p_type, 'general'), COALESCE(p_mail_to, 'leads'),
            p_spooling, p_marketing_template_id, p_marketing_event_id, NOW(), NOW()
        )
        RETURNING id INTO v_id;
    END IF;

    RETURN get_campaign(v_id);
END;
$$;


ALTER FUNCTION public.save_campaign(p_name character varying, p_subject character varying, p_status boolean, p_type character varying, p_mail_to character varying, p_spooling character varying, p_marketing_template_id integer, p_marketing_event_id integer, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 641 (class 1255 OID 99620)
-- Name: save_email_template(character varying, character varying, text, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_email_template(p_name character varying, p_subject character varying, p_content text, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE email_templates
        SET name = COALESCE(p_name, name),
            subject = COALESCE(p_subject, subject),
            content = COALESCE(p_content, content),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Email template with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO email_templates (name, subject, content, created_at, updated_at)
        VALUES (p_name, p_subject, p_content, NOW(), NOW())
        RETURNING id INTO v_id;
    END IF;

    RETURN get_email_template(v_id);
END;
$$;


ALTER FUNCTION public.save_email_template(p_name character varying, p_subject character varying, p_content text, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 760 (class 1255 OID 99621)
-- Name: save_entity_tags(text, integer, integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_entity_tags(p_entity_type text, p_entity_id integer, p_tag_ids integer[]) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_tid INTEGER;
BEGIN
    IF p_entity_type = 'person' THEN
        DELETE FROM person_tags WHERE person_id = p_entity_id;
        IF p_tag_ids IS NOT NULL AND array_length(p_tag_ids, 1) > 0 THEN
            FOREACH v_tid IN ARRAY p_tag_ids LOOP
                IF v_tid IS NOT NULL THEN
                    INSERT INTO person_tags (person_id, tag_id) VALUES (p_entity_id, v_tid) ON CONFLICT DO NOTHING;
                END IF;
            END LOOP;
        END IF;
    ELSIF p_entity_type = 'organization' THEN
        DELETE FROM organization_tags WHERE organization_id = p_entity_id;
        IF p_tag_ids IS NOT NULL AND array_length(p_tag_ids, 1) > 0 THEN
            FOREACH v_tid IN ARRAY p_tag_ids LOOP
                IF v_tid IS NOT NULL THEN
                    INSERT INTO organization_tags (organization_id, tag_id) VALUES (p_entity_id, v_tid) ON CONFLICT DO NOTHING;
                END IF;
            END LOOP;
        END IF;
    ELSIF p_entity_type = 'product' THEN
        DELETE FROM product_tags WHERE product_id = p_entity_id;
        IF p_tag_ids IS NOT NULL AND array_length(p_tag_ids, 1) > 0 THEN
            FOREACH v_tid IN ARRAY p_tag_ids LOOP
                IF v_tid IS NOT NULL THEN
                    INSERT INTO product_tags (product_id, tag_id) VALUES (p_entity_id, v_tid) ON CONFLICT DO NOTHING;
                END IF;
            END LOOP;
        END IF;
    ELSE
        DELETE FROM lead_tags WHERE lead_id = p_entity_id;
        IF p_tag_ids IS NOT NULL AND array_length(p_tag_ids, 1) > 0 THEN
            FOREACH v_tid IN ARRAY p_tag_ids LOOP
                IF v_tid IS NOT NULL THEN
                    INSERT INTO lead_tags (lead_id, tag_id) VALUES (p_entity_id, v_tid) ON CONFLICT DO NOTHING;
                END IF;
            END LOOP;
        END IF;
    END IF;

    RETURN get_entity_tags(p_entity_type, p_entity_id);
END;
$$;


ALTER FUNCTION public.save_entity_tags(p_entity_type text, p_entity_id integer, p_tag_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 589 (class 1255 OID 99622)
-- Name: save_event(character varying, character varying, date, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_event(p_name character varying, p_description character varying, p_date date, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE marketing_events
        SET name = COALESCE(p_name, name),
            description = COALESCE(p_description, description),
            date = COALESCE(p_date, date),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Event with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO marketing_events (name, description, date, created_at, updated_at)
        VALUES (p_name, p_description, p_date, NOW(), NOW())
        RETURNING id INTO v_id;
    END IF;

    RETURN get_event(v_id);
END;
$$;


ALTER FUNCTION public.save_event(p_name character varying, p_description character varying, p_date date, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 776 (class 1255 OID 99623)
-- Name: save_google_account(integer, character varying, text, text, integer, character varying); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_google_account(p_user_id integer, p_google_email character varying, p_access_token text, p_refresh_token text, p_expires_in integer, p_token_type character varying) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO google_contact_accounts (user_id, google_email, access_token, refresh_token, expires_in, token_type, is_active, created_at, updated_at)
    VALUES (p_user_id, p_google_email, p_access_token, p_refresh_token, COALESCE(p_expires_in, 3600), COALESCE(p_token_type, 'Bearer'), TRUE, NOW(), NOW())
    ON CONFLICT (id) DO UPDATE
    SET access_token = EXCLUDED.access_token,
        refresh_token = COALESCE(EXCLUDED.refresh_token, google_contact_accounts.refresh_token),
        is_active = TRUE,
        updated_at = NOW()
    RETURNING id INTO v_id;

    RETURN (SELECT jsonb_build_object('id', v_id, 'google_email', p_google_email, 'is_active', true));
END;
$$;


ALTER FUNCTION public.save_google_account(p_user_id integer, p_google_email character varying, p_access_token text, p_refresh_token text, p_expires_in integer, p_token_type character varying) OWNER TO crm_saas_app;

--
-- TOC entry 591 (class 1255 OID 99624)
-- Name: save_group(character varying, character varying, integer, integer[]); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_group(p_name character varying, p_description character varying DEFAULT NULL::character varying, p_id integer DEFAULT NULL::integer, p_user_ids integer[] DEFAULT NULL::integer[]) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_group_id INTEGER;
    v_result JSONB;
    v_user_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing group
        UPDATE groups
        SET name = COALESCE(p_name, name),
            description = p_description,
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_group_id;

        IF v_group_id IS NULL THEN
            RAISE EXCEPTION 'Group with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new group
        INSERT INTO groups (name, description, created_at, updated_at)
        VALUES (p_name, p_description, NOW(), NOW())
        RETURNING id INTO v_group_id;
    END IF;

    -- Sync user group associations if user_ids array is provided
    IF p_user_ids IS NOT NULL THEN
        DELETE FROM user_groups WHERE group_id = v_group_id;
        FOREACH v_user_id IN ARRAY p_user_ids
        LOOP
            INSERT INTO user_groups (group_id, user_id) VALUES (v_group_id, v_user_id);
        END LOOP;
    END IF;

    RETURN get_group(v_group_id);
END;
$$;


ALTER FUNCTION public.save_group(p_name character varying, p_description character varying, p_id integer, p_user_ids integer[]) OWNER TO crm_saas_app;

--
-- TOC entry 716 (class 1255 OID 99625)
-- Name: save_import_record(character varying, character varying, character varying, jsonb, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO imports (type, action, state, summary, error_file, created_at, updated_at)
    VALUES (p_type, p_action, COALESCE(p_state, 'completed'), COALESCE(p_summary, '{}'::jsonb), p_error_file, NOW(), NOW())
    RETURNING id INTO v_id;

    RETURN (SELECT jsonb_build_object('id', v_id, 'state', p_state));
END;
$$;


ALTER FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text) OWNER TO crm_saas_app;

--
-- TOC entry 704 (class 1255 OID 99626)
-- Name: save_import_record(character varying, character varying, character varying, jsonb, text, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text DEFAULT NULL::text, p_validation_strategy character varying DEFAULT 'stop_on_errors'::character varying, p_allowed_errors integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO imports (type, action, validation_strategy, allowed_errors, state, summary, error_file, created_at, updated_at)
    VALUES (
        p_type, 
        p_action, 
        COALESCE(p_validation_strategy, 'stop_on_errors'), 
        COALESCE(p_allowed_errors, 0), 
        COALESCE(p_state, 'completed'), 
        COALESCE(p_summary, '{}'::jsonb), 
        p_error_file, 
        NOW(), 
        NOW()
    )
    RETURNING id INTO v_id;

    RETURN (SELECT jsonb_build_object('id', v_id, 'state', p_state));
END;
$$;


ALTER FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text, p_validation_strategy character varying, p_allowed_errors integer) OWNER TO crm_saas_app;

--
-- TOC entry 658 (class 1255 OID 99627)
-- Name: save_import_record(character varying, character varying, character varying, jsonb, text, character varying, integer, character varying, boolean); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text DEFAULT NULL::text, p_validation_strategy character varying DEFAULT 'stop_on_errors'::character varying, p_allowed_errors integer DEFAULT 0, p_field_separator character varying DEFAULT ','::character varying, p_process_in_queue boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO imports (type, action, validation_strategy, allowed_errors, field_separator, process_in_queue, state, summary, error_file, created_at, updated_at)
    VALUES (
        p_type, 
        p_action, 
        COALESCE(p_validation_strategy, 'stop_on_errors'), 
        COALESCE(p_allowed_errors, 0), 
        COALESCE(p_field_separator, ','),
        COALESCE(p_process_in_queue, false),
        COALESCE(p_state, 'completed'), 
        COALESCE(p_summary, '{}'::jsonb), 
        p_error_file, 
        NOW(), 
        NOW()
    )
    RETURNING id INTO v_id;

    RETURN (SELECT jsonb_build_object('id', v_id, 'state', p_state));
END;
$$;


ALTER FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text, p_validation_strategy character varying, p_allowed_errors integer, p_field_separator character varying, p_process_in_queue boolean) OWNER TO crm_saas_app;

--
-- TOC entry 670 (class 1255 OID 99628)
-- Name: save_import_record(character varying, character varying, character varying, jsonb, text, character varying, integer, character varying, boolean, text, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text DEFAULT NULL::text, p_validation_strategy character varying DEFAULT 'stop_on_errors'::character varying, p_allowed_errors integer DEFAULT 0, p_field_separator character varying DEFAULT ','::character varying, p_process_in_queue boolean DEFAULT false, p_file_path text DEFAULT ''::text, p_file_name text DEFAULT ''::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id INTEGER;
          v_tenant_id INTEGER;
      BEGIN
          v_tenant_id := COALESCE(NULLIF(current_setting('app.current_tenant_id', true), '')::integer, 1);

          INSERT INTO imports (
              type, action, validation_strategy, allowed_errors, field_separator, process_in_queue, state, summary, error_file, file_path, file_name, tenant_id, created_at, updated_at
          )
          VALUES (
              p_type, 
              p_action, 
              COALESCE(p_validation_strategy, 'stop_on_errors'), 
              COALESCE(p_allowed_errors, 0), 
              COALESCE(p_field_separator, ','),
              COALESCE(p_process_in_queue, false),
              COALESCE(p_state, 'completed'), 
              COALESCE(p_summary, '{}'::jsonb), 
              COALESCE(p_error_file, ''),
              COALESCE(p_file_path, ''),
              COALESCE(p_file_name, p_type || '_import.csv'),
              v_tenant_id,
              NOW(), 
              NOW()
          )
          RETURNING id INTO v_id;

          RETURN (SELECT jsonb_build_object('id', v_id, 'state', p_state));
      END;
      $$;


ALTER FUNCTION public.save_import_record(p_type character varying, p_action character varying, p_state character varying, p_summary jsonb, p_error_file text, p_validation_strategy character varying, p_allowed_errors integer, p_field_separator character varying, p_process_in_queue boolean, p_file_path text, p_file_name text) OWNER TO crm_saas_app;

--
-- TOC entry 551 (class 1255 OID 99629)
-- Name: save_organization(character varying, jsonb, integer, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_organization(p_name character varying, p_address jsonb DEFAULT NULL::jsonb, p_user_id integer DEFAULT NULL::integer, p_custom_attributes jsonb DEFAULT '{}'::jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_org_id integer;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE organizations
        SET name = COALESCE(p_name, name),
            address = COALESCE(p_address, address),
            user_id = COALESCE(p_user_id, user_id),
            custom_attributes = COALESCE(p_custom_attributes, custom_attributes),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_org_id;

        IF v_org_id IS NULL THEN
            RAISE EXCEPTION 'Organization with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO organizations (name, address, user_id, custom_attributes, created_at, updated_at)
        VALUES (p_name, p_address, p_user_id, COALESCE(p_custom_attributes, '{}'::jsonb), NOW(), NOW())
        RETURNING id INTO v_org_id;
    END IF;

    RETURN get_organization(v_org_id);
END;
$$;


ALTER FUNCTION public.save_organization(p_name character varying, p_address jsonb, p_user_id integer, p_custom_attributes jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 839 (class 1255 OID 99630)
-- Name: save_person(character varying, jsonb, jsonb, integer, character varying, integer, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_person(p_name character varying, p_emails jsonb DEFAULT '[]'::jsonb, p_contact_numbers jsonb DEFAULT '[]'::jsonb, p_organization_id integer DEFAULT NULL::integer, p_job_title character varying DEFAULT NULL::character varying, p_user_id integer DEFAULT NULL::integer, p_custom_attributes jsonb DEFAULT '{}'::jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE persons
        SET name = COALESCE(p_name, name),
            emails = COALESCE(p_emails, emails),
            contact_numbers = COALESCE(p_contact_numbers, contact_numbers),
            organization_id = p_organization_id,
            job_title = p_job_title,
            user_id = p_user_id,
            custom_attributes = COALESCE(p_custom_attributes, custom_attributes),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Person with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO persons (
            name, emails, contact_numbers, organization_id, job_title, user_id, custom_attributes, created_at, updated_at
        )
        VALUES (
            p_name, COALESCE(p_emails, '[]'::jsonb), COALESCE(p_contact_numbers, '[]'::jsonb),
            p_organization_id, p_job_title, p_user_id, COALESCE(p_custom_attributes, '{}'::jsonb), NOW(), NOW()
        )
        RETURNING id INTO v_id;
    END IF;

    RETURN get_person(v_id);
END;
$$;


ALTER FUNCTION public.save_person(p_name character varying, p_emails jsonb, p_contact_numbers jsonb, p_organization_id integer, p_job_title character varying, p_user_id integer, p_custom_attributes jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 805 (class 1255 OID 99631)
-- Name: save_pipeline(character varying, integer, boolean, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_pipeline(p_name character varying, p_rotten_days integer DEFAULT 30, p_is_default boolean DEFAULT false, p_stages jsonb DEFAULT '[]'::jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
      DECLARE
          v_pipeline_id INTEGER;
          v_stage JSONB;
          v_stage_id INTEGER;
          v_stage_ids INTEGER[] := ARRAY[]::INTEGER[];
          v_sort_order INTEGER := 1;
          v_base_code TEXT;
          v_final_code TEXT;
          v_seq INTEGER;
      BEGIN
          IF p_is_default IS TRUE THEN
              UPDATE lead_pipelines SET is_default = FALSE WHERE id != COALESCE(p_id, -1);
          END IF;

          IF p_id IS NOT NULL AND p_id > 0 THEN
              -- Edit existing pipeline
              UPDATE lead_pipelines
              SET name = COALESCE(p_name, name),
                  rotten_days = COALESCE(p_rotten_days, rotten_days),
                  is_default = COALESCE(p_is_default, is_default),
                  updated_at = NOW()
              WHERE id = p_id
              RETURNING id INTO v_pipeline_id;

              IF v_pipeline_id IS NULL THEN
                  RAISE EXCEPTION 'Pipeline with ID % not found', p_id;
              END IF;
          ELSE
              -- Add new pipeline
              INSERT INTO lead_pipelines (name, rotten_days, is_default, created_at, updated_at)
              VALUES (p_name, COALESCE(p_rotten_days, 30), COALESCE(p_is_default, FALSE), NOW(), NOW())
              RETURNING id INTO v_pipeline_id;
          END IF;

          -- Sync stages if JSON array provided
          IF p_stages IS NOT NULL AND jsonb_array_length(p_stages) > 0 THEN
              FOR v_stage IN SELECT * FROM jsonb_array_elements(p_stages)
              LOOP
                  -- Derive clean base code from stage name or provided code
                  v_base_code := LOWER(REGEXP_REPLACE(COALESCE(NULLIF(v_stage->>'name', ''), 'stage'), '[^a-zA-Z0-9]', '_', 'g'));
                  v_base_code := REGEXP_REPLACE(v_base_code, '_+', '_', 'g');
                  v_base_code := TRIM(BOTH '_' FROM v_base_code);
                  IF v_base_code = '' THEN
                      v_base_code := 'stage';
                  END IF;

                  -- Ensure code is unique within this pipeline (handling duplicates gracefully)
                  v_final_code := v_base_code;
                  v_seq := 1;
                  WHILE EXISTS (
                      SELECT 1 FROM lead_pipeline_stages 
                      WHERE lead_pipeline_id = v_pipeline_id 
                        AND code = v_final_code 
                        AND ((v_stage->>'id') IS NULL OR id != (v_stage->>'id')::INTEGER)
                  ) LOOP
                      v_seq := v_seq + 1;
                      v_final_code := v_base_code || '_' || v_seq;
                  END LOOP;

                  IF (v_stage->>'id') IS NOT NULL AND (v_stage->>'id')::INTEGER > 0 THEN
                      UPDATE lead_pipeline_stages
                      SET name = v_stage->>'name',
                          code = v_final_code,
                          probability = COALESCE((v_stage->>'probability')::INTEGER, 0),
                          sort_order = COALESCE((v_stage->>'sort_order')::INTEGER, v_sort_order)
                      WHERE id = (v_stage->>'id')::INTEGER AND lead_pipeline_id = v_pipeline_id
                      RETURNING id INTO v_stage_id;
                      
                      v_stage_ids := array_append(v_stage_ids, v_stage_id);
                  ELSE
                      INSERT INTO lead_pipeline_stages (lead_pipeline_id, name, code, probability, sort_order)
                      VALUES (
                          v_pipeline_id,
                          v_stage->>'name',
                          v_final_code,
                          COALESCE((v_stage->>'probability')::INTEGER, 0),
                          COALESCE((v_stage->>'sort_order')::INTEGER, v_sort_order)
                      )
                      RETURNING id INTO v_stage_id;
                      
                      v_stage_ids := array_append(v_stage_ids, v_stage_id);
                  END IF;
                  v_sort_order := v_sort_order + 1;
              END LOOP;

              -- Remove deleted stages
              IF array_length(v_stage_ids, 1) > 0 THEN
                  DELETE FROM lead_pipeline_stages
                  WHERE lead_pipeline_id = v_pipeline_id AND id != ALL(v_stage_ids);
              END IF;
          END IF;

          RETURN get_pipeline(v_pipeline_id);
      END;
      $$;


ALTER FUNCTION public.save_pipeline(p_name character varying, p_rotten_days integer, p_is_default boolean, p_stages jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 845 (class 1255 OID 99632)
-- Name: save_role(character varying, character varying, character varying, jsonb, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_role(p_name character varying, p_description character varying DEFAULT NULL::character varying, p_permission_type character varying DEFAULT 'all'::character varying, p_permissions jsonb DEFAULT NULL::jsonb, p_created_by integer DEFAULT NULL::integer, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_role_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing role
        UPDATE roles
        SET name = COALESCE(p_name, name),
            description = p_description,
            permission_type = COALESCE(p_permission_type, permission_type),
            permissions = p_permissions,
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_role_id;

        IF v_role_id IS NULL THEN
            RAISE EXCEPTION 'Role with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new role
        INSERT INTO roles (name, description, permission_type, permissions, created_by, created_at, updated_at)
        VALUES (p_name, p_description, COALESCE(p_permission_type, 'all'), p_permissions, p_created_by, NOW(), NOW())
        RETURNING id INTO v_role_id;
    END IF;

    RETURN get_role(v_role_id);
END;
$$;


ALTER FUNCTION public.save_role(p_name character varying, p_description character varying, p_permission_type character varying, p_permissions jsonb, p_created_by integer, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 799 (class 1255 OID 99633)
-- Name: save_role(character varying, character varying, character varying, jsonb, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_role(p_name character varying, p_description character varying DEFAULT NULL::character varying, p_permission_type character varying DEFAULT 'all'::character varying, p_permissions jsonb DEFAULT NULL::jsonb, p_created_by integer DEFAULT NULL::integer, p_id integer DEFAULT NULL::integer, p_parent_role_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_role_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing role
        UPDATE roles
        SET name = COALESCE(p_name, name),
            description = p_description,
            permission_type = COALESCE(p_permission_type, permission_type),
            permissions = p_permissions,
            parent_role_id = p_parent_role_id,
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_role_id;

        IF v_role_id IS NULL THEN
            RAISE EXCEPTION 'Role with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new role
        INSERT INTO roles (name, description, permission_type, permissions, created_by, parent_role_id, created_at, updated_at)
        VALUES (p_name, p_description, COALESCE(p_permission_type, 'all'), p_permissions, p_created_by, p_parent_role_id, NOW(), NOW())
        RETURNING id INTO v_role_id;
    END IF;

    RETURN get_role(v_role_id);
END;
$$;


ALTER FUNCTION public.save_role(p_name character varying, p_description character varying, p_permission_type character varying, p_permissions jsonb, p_created_by integer, p_id integer, p_parent_role_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 647 (class 1255 OID 99634)
-- Name: save_source(character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_source(p_name character varying, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_source_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing source
        UPDATE lead_sources
        SET name = COALESCE(p_name, name),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_source_id;

        IF v_source_id IS NULL THEN
            RAISE EXCEPTION 'Source with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new source
        INSERT INTO lead_sources (name, created_at, updated_at)
        VALUES (p_name, NOW(), NOW())
        RETURNING id INTO v_source_id;
    END IF;

    RETURN get_source(v_source_id);
END;
$$;


ALTER FUNCTION public.save_source(p_name character varying, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 725 (class 1255 OID 99635)
-- Name: save_tag(character varying, character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_tag(p_name character varying, p_color character varying DEFAULT '#0088cc'::character varying, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE tags
        SET name = COALESCE(p_name, name),
            color = COALESCE(p_color, color),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Tag with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO tags (name, color, created_at, updated_at)
        VALUES (p_name, COALESCE(p_color, '#0088cc'), NOW(), NOW())
        RETURNING id INTO v_id;
    END IF;

    RETURN get_tag(v_id);
END;
$$;


ALTER FUNCTION public.save_tag(p_name character varying, p_color character varying, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 621 (class 1255 OID 99636)
-- Name: save_tag(character varying, character varying, integer, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_tag(p_name character varying, p_color character varying DEFAULT '#0088cc'::character varying, p_id integer DEFAULT NULL::integer, p_user_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE tags
        SET name = COALESCE(p_name, name),
            color = COALESCE(p_color, color),
            user_id = COALESCE(p_user_id, user_id),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Tag with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO tags (name, color, user_id, created_at, updated_at)
        VALUES (p_name, COALESCE(p_color, '#0088cc'), p_user_id, NOW(), NOW())
        RETURNING id INTO v_id;
    END IF;

    RETURN get_tag(v_id);
END;
$$;


ALTER FUNCTION public.save_tag(p_name character varying, p_color character varying, p_id integer, p_user_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 645 (class 1255 OID 99637)
-- Name: save_type(character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_type(p_name character varying, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_type_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing type
        UPDATE lead_types
        SET name = COALESCE(p_name, name),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_type_id;

        IF v_type_id IS NULL THEN
            RAISE EXCEPTION 'Type with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new type
        INSERT INTO lead_types (name, created_at, updated_at)
        VALUES (p_name, NOW(), NOW())
        RETURNING id INTO v_type_id;
    END IF;

    RETURN get_type(v_type_id);
END;
$$;


ALTER FUNCTION public.save_type(p_name character varying, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 657 (class 1255 OID 99638)
-- Name: save_user(character varying, character varying, character varying, boolean, character varying, integer, integer[], character varying, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_user(p_name character varying, p_email character varying, p_password character varying DEFAULT NULL::character varying, p_status boolean DEFAULT true, p_view_permission character varying DEFAULT 'global'::character varying, p_role_id integer DEFAULT 1, p_group_ids integer[] DEFAULT NULL::integer[], p_image character varying DEFAULT NULL::character varying, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_user_id INTEGER;
    v_group_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing user
        UPDATE users
        SET name = COALESCE(p_name, name),
            email = COALESCE(p_email, email),
            password = CASE WHEN p_password IS NOT NULL AND p_password != '' THEN p_password ELSE password END,
            status = COALESCE(p_status, status),
            view_permission = COALESCE(p_view_permission, view_permission),
            role_id = COALESCE(p_role_id, role_id),
            image = COALESCE(p_image, image),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_user_id;

        IF v_user_id IS NULL THEN
            RAISE EXCEPTION 'User with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new user
        INSERT INTO users (name, email, password, status, view_permission, role_id, image, created_at, updated_at)
        VALUES (p_name, p_email, p_password, COALESCE(p_status, TRUE), COALESCE(p_view_permission, 'global'), COALESCE(p_role_id, 1), p_image, NOW(), NOW())
        RETURNING id INTO v_user_id;
    END IF;

    -- Sync groups if provided
    IF p_group_ids IS NOT NULL THEN
        DELETE FROM user_groups WHERE user_id = v_user_id;
        FOREACH v_group_id IN ARRAY p_group_ids
        LOOP
            INSERT INTO user_groups (group_id, user_id) VALUES (v_group_id, v_user_id);
        END LOOP;
    END IF;

    RETURN get_user(v_user_id);
END;
$$;


ALTER FUNCTION public.save_user(p_name character varying, p_email character varying, p_password character varying, p_status boolean, p_view_permission character varying, p_role_id integer, p_group_ids integer[], p_image character varying, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 830 (class 1255 OID 99639)
-- Name: save_warehouse(character varying, text, character varying, jsonb, jsonb, jsonb, integer, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_warehouse(p_name character varying, p_description text DEFAULT NULL::text, p_contact_name character varying DEFAULT ''::character varying, p_contact_emails jsonb DEFAULT '[]'::jsonb, p_contact_numbers jsonb DEFAULT '[]'::jsonb, p_contact_address jsonb DEFAULT '{}'::jsonb, p_id integer DEFAULT NULL::integer, p_locations jsonb DEFAULT NULL::jsonb, p_custom_attributes jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_warehouse_id INTEGER;
    v_loc RECORD;
    v_loc_name TEXT;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        -- Edit existing warehouse
        UPDATE warehouses
        SET name = COALESCE(p_name, name),
            description = p_description,
            contact_name = COALESCE(p_contact_name, contact_name),
            contact_emails = COALESCE(p_contact_emails, contact_emails),
            contact_numbers = COALESCE(p_contact_numbers, contact_numbers),
            contact_address = COALESCE(p_contact_address, contact_address),
            custom_attributes = COALESCE(p_custom_attributes, custom_attributes),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_warehouse_id;

        IF v_warehouse_id IS NULL THEN
            RAISE EXCEPTION 'Warehouse with ID % not found', p_id;
        END IF;
    ELSE
        -- Add new warehouse
        INSERT INTO warehouses (
            name, description, contact_name, contact_emails, contact_numbers, contact_address, custom_attributes, created_at, updated_at
        )
        VALUES (
            p_name, p_description, p_contact_name, COALESCE(p_contact_emails, '[]'::jsonb), COALESCE(p_contact_numbers, '[]'::jsonb), COALESCE(p_contact_address, '{}'::jsonb), COALESCE(p_custom_attributes, '{}'::jsonb), NOW(), NOW()
        )
        RETURNING id INTO v_warehouse_id;
    END IF;

    -- Sync locations if provided
    IF p_locations IS NOT NULL AND jsonb_typeof(p_locations) = 'array' THEN
        DELETE FROM warehouse_locations WHERE warehouse_id = v_warehouse_id;
        FOR v_loc IN SELECT * FROM jsonb_array_elements(p_locations)
        LOOP
            IF jsonb_typeof(v_loc.value) = 'string' THEN
                v_loc_name := TRIM(v_loc.value #>> '{}');
            ELSIF jsonb_typeof(v_loc.value) = 'object' THEN
                v_loc_name := TRIM(v_loc.value ->> 'name');
            ELSE
                v_loc_name := NULL;
            END IF;

            IF v_loc_name IS NOT NULL AND v_loc_name != '' THEN
                IF NOT EXISTS (SELECT 1 FROM warehouse_locations WHERE warehouse_id = v_warehouse_id AND name = v_loc_name) THEN
                    INSERT INTO warehouse_locations (warehouse_id, name, created_at, updated_at)
                    VALUES (v_warehouse_id, v_loc_name, NOW(), NOW());
                END IF;
            END IF;
        END LOOP;
    END IF;

    RETURN get_warehouse(v_warehouse_id);
END;
$$;


ALTER FUNCTION public.save_warehouse(p_name character varying, p_description text, p_contact_name character varying, p_contact_emails jsonb, p_contact_numbers jsonb, p_contact_address jsonb, p_id integer, p_locations jsonb, p_custom_attributes jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 663 (class 1255 OID 99640)
-- Name: save_web_form(character varying, character varying, text, character varying, character varying, text, boolean, integer, character varying, character varying, character varying, character varying, character varying, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_web_form(p_form_id character varying, p_title character varying, p_description text, p_submit_button_label character varying, p_submit_success_action character varying, p_submit_success_content text, p_create_lead boolean, p_lead_pipeline_id integer, p_background_color character varying, p_form_background_color character varying, p_form_title_color character varying, p_form_submit_button_color character varying, p_attribute_label_color character varying, p_attributes jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
    v_attr JSONB;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE web_forms
        SET form_id = COALESCE(p_form_id, form_id),
            title = COALESCE(p_title, title),
            description = COALESCE(p_description, description),
            submit_button_label = COALESCE(p_submit_button_label, submit_button_label),
            submit_success_action = COALESCE(p_submit_success_action, submit_success_action),
            submit_success_content = COALESCE(p_submit_success_content, submit_success_content),
            create_lead = COALESCE(p_create_lead, create_lead),
            lead_pipeline_id = p_lead_pipeline_id,
            background_color = COALESCE(p_background_color, background_color),
            form_background_color = COALESCE(p_form_background_color, form_background_color),
            form_title_color = COALESCE(p_form_title_color, form_title_color),
            form_submit_button_color = COALESCE(p_form_submit_button_color, form_submit_button_color),
            attribute_label_color = COALESCE(p_attribute_label_color, attribute_label_color),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Web form with ID % not found', p_id;
        END IF;

        DELETE FROM web_form_attributes WHERE web_form_id = v_id;
    ELSE
        INSERT INTO web_forms (
            form_id, title, description, submit_button_label, submit_success_action, submit_success_content,
            create_lead, lead_pipeline_id, background_color, form_background_color, form_title_color,
            form_submit_button_color, attribute_label_color, created_at, updated_at
        )
        VALUES (
            p_form_id, p_title, p_description, COALESCE(p_submit_button_label, 'Submit'),
            COALESCE(p_submit_success_action, 'message'), COALESCE(p_submit_success_content, 'Thank you for your submission.'),
            COALESCE(p_create_lead, false), p_lead_pipeline_id,
            COALESCE(p_background_color, '#ffffff'), COALESCE(p_form_background_color, '#ffffff'),
            COALESCE(p_form_title_color, '#1e293b'), COALESCE(p_form_submit_button_color, '#0088cc'),
            COALESCE(p_attribute_label_color, '#475569'), NOW(), NOW()
        )
        RETURNING id INTO v_id;
    END IF;

    IF p_attributes IS NOT NULL AND jsonb_typeof(p_attributes) = 'array' THEN
        FOR v_attr IN SELECT * FROM jsonb_array_elements(p_attributes)
        LOOP
            INSERT INTO web_form_attributes (
                web_form_id, attribute_id, name, placeholder, is_required, is_hidden, sort_order
            )
            VALUES (
                v_id,
                (v_attr->>'attribute_id')::INTEGER,
                v_attr->>'name',
                v_attr->>'placeholder',
                COALESCE((v_attr->>'is_required')::BOOLEAN, false),
                COALESCE((v_attr->>'is_hidden')::BOOLEAN, false),
                COALESCE((v_attr->>'sort_order')::INTEGER, 0)
            );
        END LOOP;
    END IF;

    RETURN get_web_form(v_id);
END;
$$;


ALTER FUNCTION public.save_web_form(p_form_id character varying, p_title character varying, p_description text, p_submit_button_label character varying, p_submit_success_action character varying, p_submit_success_content text, p_create_lead boolean, p_lead_pipeline_id integer, p_background_color character varying, p_form_background_color character varying, p_form_title_color character varying, p_form_submit_button_color character varying, p_attribute_label_color character varying, p_attributes jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 812 (class 1255 OID 99641)
-- Name: save_web_form_submission(integer, character varying, character varying, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_web_form_submission(p_web_form_id integer, p_form_id character varying, p_form_title character varying, p_data jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    AS $$
      DECLARE
          v_id INT;
      BEGIN
          INSERT INTO web_form_submissions (web_form_id, form_id, form_title, data, created_at)
          VALUES (p_web_form_id, p_form_id, p_form_title, p_data, NOW())
          RETURNING id INTO v_id;

          RETURN v_id;
      END;
      $$;


ALTER FUNCTION public.save_web_form_submission(p_web_form_id integer, p_form_id character varying, p_form_title character varying, p_data jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 717 (class 1255 OID 99642)
-- Name: save_webhook(character varying, character varying, text, character varying, text, jsonb, jsonb, character varying, character varying, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_webhook(p_name character varying, p_entity_type character varying, p_description text, p_method character varying, p_end_point text, p_query_params jsonb, p_headers jsonb, p_payload_type character varying, p_raw_payload_type character varying, p_payload jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE webhooks
        SET name = COALESCE(p_name, name),
            entity_type = COALESCE(p_entity_type, entity_type),
            description = COALESCE(p_description, description),
            method = COALESCE(p_method, method),
            end_point = COALESCE(p_end_point, end_point),
            query_params = COALESCE(p_query_params, query_params),
            headers = COALESCE(p_headers, headers),
            payload_type = COALESCE(p_payload_type, payload_type),
            raw_payload_type = COALESCE(p_raw_payload_type, raw_payload_type),
            payload = COALESCE(p_payload, payload),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Webhook with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO webhooks (
            name, entity_type, description, method, end_point, query_params, headers, payload_type, raw_payload_type, payload, created_at, updated_at
        )
        VALUES (
            p_name, p_entity_type, p_description, COALESCE(p_method, 'POST'), p_end_point,
            COALESCE(p_query_params, '[]'::jsonb), COALESCE(p_headers, '[]'::jsonb),
            COALESCE(p_payload_type, 'default'), COALESCE(p_raw_payload_type, 'json'), p_payload, NOW(), NOW()
        )
        RETURNING id INTO v_id;
    END IF;

    RETURN get_webhook(v_id);
END;
$$;


ALTER FUNCTION public.save_webhook(p_name character varying, p_entity_type character varying, p_description text, p_method character varying, p_end_point text, p_query_params jsonb, p_headers jsonb, p_payload_type character varying, p_raw_payload_type character varying, p_payload jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 691 (class 1255 OID 99643)
-- Name: save_workflow(character varying, text, character varying, character varying, character varying, jsonb, jsonb, integer); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.save_workflow(p_name character varying, p_description text, p_entity_type character varying, p_event character varying, p_condition_type character varying, p_conditions jsonb, p_actions jsonb, p_id integer DEFAULT NULL::integer) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_id IS NOT NULL AND p_id > 0 THEN
        UPDATE workflows
        SET name = COALESCE(p_name, name),
            description = COALESCE(p_description, description),
            entity_type = COALESCE(p_entity_type, entity_type),
            event = COALESCE(p_event, event),
            condition_type = COALESCE(p_condition_type, condition_type),
            conditions = COALESCE(p_conditions, conditions),
            actions = COALESCE(p_actions, actions),
            updated_at = NOW()
        WHERE id = p_id
        RETURNING id INTO v_id;

        IF v_id IS NULL THEN
            RAISE EXCEPTION 'Workflow with ID % not found', p_id;
        END IF;
    ELSE
        INSERT INTO workflows (
            name, description, entity_type, event, condition_type, conditions, actions, created_at, updated_at
        )
        VALUES (
            p_name, p_description, p_entity_type, p_event, COALESCE(p_condition_type, 'and'),
            COALESCE(p_conditions, '[]'::jsonb), COALESCE(p_actions, '[]'::jsonb), NOW(), NOW()
        )
        RETURNING id INTO v_id;
    END IF;

    RETURN get_workflow(v_id);
END;
$$;


ALTER FUNCTION public.save_workflow(p_name character varying, p_description text, p_entity_type character varying, p_event character varying, p_condition_type character varying, p_conditions jsonb, p_actions jsonb, p_id integer) OWNER TO crm_saas_app;

--
-- TOC entry 803 (class 1255 OID 120486)
-- Name: update_saas_tenant(bigint, jsonb, jsonb); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.update_saas_tenant(p_tenant_id bigint, p_tenant jsonb, p_admin jsonb DEFAULT NULL::jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    AS $$
    DECLARE
      tenant_row public.saas_tenants%ROWTYPE;
    BEGIN
      PERFORM set_config('app.current_tenant_id', p_tenant_id::TEXT, TRUE);
      PERFORM set_config('app.is_super_admin', 'true', TRUE);

      UPDATE public.saas_tenants tenant
         SET name = p_tenant->>'name',
             slug = p_tenant->>'slug',
             plan = p_tenant->>'plan',
             status = p_tenant->>'status',
             logo_url = NULLIF(p_tenant->>'logo_url', ''),
             settings = p_tenant->'settings',
             updated_at = NOW()
       WHERE tenant.id = p_tenant_id
       RETURNING tenant.* INTO tenant_row;

      IF NOT FOUND THEN
        RETURN NULL;
      END IF;

      IF p_admin IS NOT NULL THEN
        UPDATE public.users app_user
           SET name = COALESCE(NULLIF(p_admin->>'name', ''), app_user.name),
               email = COALESCE(NULLIF(p_admin->>'email', ''), app_user.email),
               password = COALESCE(NULLIF(p_admin->>'password_hash', ''), app_user.password)
         WHERE app_user.id = (
           SELECT primary_user.id
             FROM public.users primary_user
            WHERE primary_user.tenant_id = p_tenant_id
            ORDER BY primary_user.id ASC
            LIMIT 1
         );
      END IF;

      RETURN to_jsonb(tenant_row);
    END;
    $$;


ALTER FUNCTION public.update_saas_tenant(p_tenant_id bigint, p_tenant jsonb, p_admin jsonb) OWNER TO crm_saas_app;

--
-- TOC entry 550 (class 1255 OID 120487)
-- Name: update_saas_tenant_status(bigint, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.update_saas_tenant_status(p_tenant_id bigint, p_status text) RETURNS jsonb
    LANGUAGE sql
    AS $$
      UPDATE public.saas_tenants tenant
         SET status = p_status,
             updated_at = NOW()
       WHERE tenant.id = p_tenant_id
       RETURNING to_jsonb(tenant);
    $$;


ALTER FUNCTION public.update_saas_tenant_status(p_tenant_id bigint, p_status text) OWNER TO crm_saas_app;

--
-- TOC entry 660 (class 1255 OID 129344)
-- Name: update_user_password(bigint, text); Type: FUNCTION; Schema: public; Owner: crm_saas_app
--

CREATE FUNCTION public.update_user_password(p_user_id bigint, p_password_hash text) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
    BEGIN
      UPDATE public.users
         SET password = p_password_hash,
             updated_at = NOW()
       WHERE id = p_user_id;
      RETURN FOUND;
    END;
    $$;


ALTER FUNCTION public.update_user_password(p_user_id bigint, p_password_hash text) OWNER TO crm_saas_app;

--
-- TOC entry 411 (class 1259 OID 99644)
-- Name: activities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.activities (
    id integer NOT NULL,
    title character varying(255) DEFAULT NULL::character varying,
    type character varying(255) NOT NULL,
    comment text,
    additional jsonb,
    schedule_from timestamp with time zone,
    schedule_to timestamp with time zone,
    is_done boolean DEFAULT false NOT NULL,
    user_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    location character varying(255) DEFAULT NULL::character varying,
    completed_at timestamp with time zone,
    next_follow_up_at timestamp with time zone,
    outcome character varying(100),
    reminder_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.activities FORCE ROW LEVEL SECURITY;


ALTER TABLE public.activities OWNER TO crm_saas_app;

--
-- TOC entry 412 (class 1259 OID 99656)
-- Name: activities_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.activities_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.activities_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5273 (class 0 OID 0)
-- Dependencies: 412
-- Name: activities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.activities_id_seq OWNED BY public.activities.id;


--
-- TOC entry 413 (class 1259 OID 99657)
-- Name: activity_files; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.activity_files (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    path character varying(255) NOT NULL,
    activity_id integer NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.activity_files FORCE ROW LEVEL SECURITY;


ALTER TABLE public.activity_files OWNER TO crm_saas_app;

--
-- TOC entry 414 (class 1259 OID 99667)
-- Name: activity_files_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.activity_files_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.activity_files_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5274 (class 0 OID 0)
-- Dependencies: 414
-- Name: activity_files_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.activity_files_id_seq OWNED BY public.activity_files.id;


--
-- TOC entry 415 (class 1259 OID 99668)
-- Name: activity_participants; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.activity_participants (
    id integer NOT NULL,
    activity_id integer NOT NULL,
    user_id integer,
    person_id integer,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.activity_participants FORCE ROW LEVEL SECURITY;


ALTER TABLE public.activity_participants OWNER TO crm_saas_app;

--
-- TOC entry 416 (class 1259 OID 99674)
-- Name: activity_participants_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.activity_participants_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.activity_participants_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5275 (class 0 OID 0)
-- Dependencies: 416
-- Name: activity_participants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.activity_participants_id_seq OWNED BY public.activity_participants.id;


--
-- TOC entry 417 (class 1259 OID 99675)
-- Name: attribute_options; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.attribute_options (
    id integer NOT NULL,
    name character varying(255) DEFAULT NULL::character varying,
    sort_order integer,
    attribute_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.attribute_options FORCE ROW LEVEL SECURITY;


ALTER TABLE public.attribute_options OWNER TO crm_saas_app;

--
-- TOC entry 418 (class 1259 OID 99682)
-- Name: attribute_options_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.attribute_options_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.attribute_options_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5276 (class 0 OID 0)
-- Dependencies: 418
-- Name: attribute_options_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.attribute_options_id_seq OWNED BY public.attribute_options.id;


--
-- TOC entry 419 (class 1259 OID 99683)
-- Name: attribute_values; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.attribute_values (
    id integer NOT NULL,
    entity_type character varying(255) DEFAULT 'leads'::character varying NOT NULL,
    text_value text,
    boolean_value boolean,
    integer_value integer,
    float_value double precision,
    datetime_value timestamp with time zone,
    date_value date,
    "json_value" jsonb,
    entity_id integer NOT NULL,
    attribute_id integer NOT NULL,
    unique_id character varying(255) DEFAULT NULL::character varying,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.attribute_values FORCE ROW LEVEL SECURITY;


ALTER TABLE public.attribute_values OWNER TO crm_saas_app;

--
-- TOC entry 420 (class 1259 OID 99695)
-- Name: attribute_values_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.attribute_values_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.attribute_values_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5277 (class 0 OID 0)
-- Dependencies: 420
-- Name: attribute_values_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.attribute_values_id_seq OWNED BY public.attribute_values.id;


--
-- TOC entry 421 (class 1259 OID 99696)
-- Name: attributes; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.attributes (
    id integer NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    type character varying(255) NOT NULL,
    lookup_type character varying(255) DEFAULT NULL::character varying,
    entity_type character varying(255) NOT NULL,
    sort_order integer,
    validation character varying(255) DEFAULT NULL::character varying,
    is_required boolean DEFAULT false NOT NULL,
    is_unique boolean DEFAULT false NOT NULL,
    quick_add boolean DEFAULT false NOT NULL,
    is_user_defined boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.attributes FORCE ROW LEVEL SECURITY;


ALTER TABLE public.attributes OWNER TO crm_saas_app;

--
-- TOC entry 422 (class 1259 OID 99717)
-- Name: attributes_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.attributes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.attributes_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5278 (class 0 OID 0)
-- Dependencies: 422
-- Name: attributes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.attributes_id_seq OWNED BY public.attributes.id;


--
-- TOC entry 423 (class 1259 OID 99718)
-- Name: contact_export_batch_items; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.contact_export_batch_items (
    id bigint NOT NULL,
    batch_id bigint NOT NULL,
    person_id integer NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    google_resource_name character varying(255) DEFAULT NULL::character varying,
    error_message text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.contact_export_batch_items FORCE ROW LEVEL SECURITY;


ALTER TABLE public.contact_export_batch_items OWNER TO crm_saas_app;

--
-- TOC entry 424 (class 1259 OID 99730)
-- Name: contact_export_batch_items_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.contact_export_batch_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.contact_export_batch_items_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5279 (class 0 OID 0)
-- Dependencies: 424
-- Name: contact_export_batch_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.contact_export_batch_items_id_seq OWNED BY public.contact_export_batch_items.id;


--
-- TOC entry 425 (class 1259 OID 99731)
-- Name: contact_export_batches; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.contact_export_batches (
    id bigint NOT NULL,
    user_id integer NOT NULL,
    state character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    total_count integer DEFAULT 0 NOT NULL,
    exported_count integer DEFAULT 0 NOT NULL,
    duplicate_count integer DEFAULT 0 NOT NULL,
    failed_count integer DEFAULT 0 NOT NULL,
    error_file_path character varying(255) DEFAULT NULL::character varying,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    account_id integer,
    total_contacts integer DEFAULT 0,
    status character varying(50) DEFAULT 'completed'::character varying,
    details jsonb,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.contact_export_batches FORCE ROW LEVEL SECURITY;


ALTER TABLE public.contact_export_batches OWNER TO crm_saas_app;

--
-- TOC entry 426 (class 1259 OID 99752)
-- Name: contact_export_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.contact_export_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.contact_export_batches_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5280 (class 0 OID 0)
-- Dependencies: 426
-- Name: contact_export_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.contact_export_batches_id_seq OWNED BY public.contact_export_batches.id;


--
-- TOC entry 427 (class 1259 OID 99753)
-- Name: core_config; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.core_config (
    id integer NOT NULL,
    code character varying(255) NOT NULL,
    value text,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    channel character varying(255) DEFAULT 'default'::character varying,
    locale character varying(255) DEFAULT 'en'::character varying,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.core_config FORCE ROW LEVEL SECURITY;


ALTER TABLE public.core_config OWNER TO crm_saas_app;

--
-- TOC entry 428 (class 1259 OID 99763)
-- Name: core_config_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.core_config_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.core_config_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5281 (class 0 OID 0)
-- Dependencies: 428
-- Name: core_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.core_config_id_seq OWNED BY public.core_config.id;


--
-- TOC entry 429 (class 1259 OID 99764)
-- Name: countries; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.countries (
    id integer NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL
);


ALTER TABLE public.countries OWNER TO crm_saas_app;

--
-- TOC entry 430 (class 1259 OID 99772)
-- Name: countries_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.countries_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.countries_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5282 (class 0 OID 0)
-- Dependencies: 430
-- Name: countries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.countries_id_seq OWNED BY public.countries.id;


--
-- TOC entry 536 (class 1259 OID 124695)
-- Name: country_cities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.country_cities (
    id integer NOT NULL,
    state_id integer NOT NULL,
    name character varying(255) NOT NULL
);


ALTER TABLE public.country_cities OWNER TO crm_saas_app;

--
-- TOC entry 535 (class 1259 OID 124694)
-- Name: country_cities_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.country_cities_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.country_cities_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5283 (class 0 OID 0)
-- Dependencies: 535
-- Name: country_cities_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.country_cities_id_seq OWNED BY public.country_cities.id;


--
-- TOC entry 431 (class 1259 OID 99773)
-- Name: country_states; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.country_states (
    id integer NOT NULL,
    country_code character varying(255) NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    country_id integer NOT NULL
);


ALTER TABLE public.country_states OWNER TO crm_saas_app;

--
-- TOC entry 432 (class 1259 OID 99783)
-- Name: country_states_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.country_states_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.country_states_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5284 (class 0 OID 0)
-- Dependencies: 432
-- Name: country_states_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.country_states_id_seq OWNED BY public.country_states.id;


--
-- TOC entry 433 (class 1259 OID 99784)
-- Name: datagrid_saved_filters; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.datagrid_saved_filters (
    id bigint NOT NULL,
    user_id integer NOT NULL,
    name character varying(255) NOT NULL,
    src character varying(255) NOT NULL,
    applied jsonb NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.datagrid_saved_filters FORCE ROW LEVEL SECURITY;


ALTER TABLE public.datagrid_saved_filters OWNER TO crm_saas_app;

--
-- TOC entry 434 (class 1259 OID 99795)
-- Name: datagrid_saved_filters_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.datagrid_saved_filters_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.datagrid_saved_filters_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5285 (class 0 OID 0)
-- Dependencies: 434
-- Name: datagrid_saved_filters_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.datagrid_saved_filters_id_seq OWNED BY public.datagrid_saved_filters.id;


--
-- TOC entry 435 (class 1259 OID 99796)
-- Name: email_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.email_attachments_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.email_attachments_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5286 (class 0 OID 0)
-- Dependencies: 435
-- Name: email_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.email_attachments_id_seq OWNED BY public.email_attachments.id;


--
-- TOC entry 436 (class 1259 OID 99797)
-- Name: email_tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.email_tags (
    tag_id integer NOT NULL,
    email_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.email_tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.email_tags OWNER TO crm_saas_app;

--
-- TOC entry 437 (class 1259 OID 99803)
-- Name: email_templates; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.email_templates (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    subject character varying(255) NOT NULL,
    content text NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.email_templates FORCE ROW LEVEL SECURITY;


ALTER TABLE public.email_templates OWNER TO crm_saas_app;

--
-- TOC entry 438 (class 1259 OID 99813)
-- Name: email_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.email_templates_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.email_templates_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5287 (class 0 OID 0)
-- Dependencies: 438
-- Name: email_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.email_templates_id_seq OWNED BY public.email_templates.id;


--
-- TOC entry 439 (class 1259 OID 99814)
-- Name: emails_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.emails_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.emails_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5288 (class 0 OID 0)
-- Dependencies: 439
-- Name: emails_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.emails_id_seq OWNED BY public.emails.id;


--
-- TOC entry 440 (class 1259 OID 99815)
-- Name: failed_jobs; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.failed_jobs (
    id bigint NOT NULL,
    uuid character varying(255) NOT NULL,
    connection text NOT NULL,
    queue text NOT NULL,
    payload text NOT NULL,
    exception text NOT NULL,
    failed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.failed_jobs OWNER TO crm_saas_app;

--
-- TOC entry 441 (class 1259 OID 99828)
-- Name: failed_jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.failed_jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.failed_jobs_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5289 (class 0 OID 0)
-- Dependencies: 441
-- Name: failed_jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.failed_jobs_id_seq OWNED BY public.failed_jobs.id;


--
-- TOC entry 442 (class 1259 OID 99829)
-- Name: google_contact_accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.google_contact_accounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.google_contact_accounts_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5290 (class 0 OID 0)
-- Dependencies: 442
-- Name: google_contact_accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.google_contact_accounts_id_seq OWNED BY public.google_contact_accounts.id;


--
-- TOC entry 443 (class 1259 OID 99830)
-- Name: groups; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.groups (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.groups FORCE ROW LEVEL SECURITY;


ALTER TABLE public.groups OWNER TO crm_saas_app;

--
-- TOC entry 444 (class 1259 OID 99839)
-- Name: groups_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.groups_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.groups_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5291 (class 0 OID 0)
-- Dependencies: 444
-- Name: groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.groups_id_seq OWNED BY public.groups.id;


--
-- TOC entry 445 (class 1259 OID 99840)
-- Name: import_batches; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.import_batches (
    id integer NOT NULL,
    state character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    data jsonb NOT NULL,
    summary jsonb,
    import_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.import_batches FORCE ROW LEVEL SECURITY;


ALTER TABLE public.import_batches OWNER TO crm_saas_app;

--
-- TOC entry 446 (class 1259 OID 99851)
-- Name: import_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.import_batches_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.import_batches_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5292 (class 0 OID 0)
-- Dependencies: 446
-- Name: import_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.import_batches_id_seq OWNED BY public.import_batches.id;


--
-- TOC entry 447 (class 1259 OID 99852)
-- Name: imports; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.imports (
    id integer NOT NULL,
    state character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    process_in_queue boolean DEFAULT false NOT NULL,
    type character varying(255) NOT NULL,
    action character varying(255) NOT NULL,
    validation_strategy character varying(255) DEFAULT 'stop_on_errors'::character varying NOT NULL,
    allowed_errors integer DEFAULT 0 NOT NULL,
    processed_rows_count integer DEFAULT 0 NOT NULL,
    invalid_rows_count integer DEFAULT 0 NOT NULL,
    errors_count integer DEFAULT 0 NOT NULL,
    errors jsonb,
    field_separator character varying(255) DEFAULT ','::character varying NOT NULL,
    file_path character varying(255) DEFAULT ''::character varying,
    error_file_path character varying(255) DEFAULT NULL::character varying,
    summary jsonb,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    error_file text DEFAULT ''::text,
    file_name text DEFAULT ''::text,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.imports FORCE ROW LEVEL SECURITY;


ALTER TABLE public.imports OWNER TO crm_saas_app;

--
-- TOC entry 448 (class 1259 OID 99881)
-- Name: imports_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.imports_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.imports_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5293 (class 0 OID 0)
-- Dependencies: 448
-- Name: imports_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.imports_id_seq OWNED BY public.imports.id;


--
-- TOC entry 449 (class 1259 OID 99882)
-- Name: job_batches; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.job_batches (
    id character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    total_jobs integer NOT NULL,
    pending_jobs integer NOT NULL,
    failed_jobs integer NOT NULL,
    failed_job_ids text NOT NULL,
    options text,
    cancelled_at integer,
    created_at integer NOT NULL,
    finished_at integer
);


ALTER TABLE public.job_batches OWNER TO crm_saas_app;

--
-- TOC entry 450 (class 1259 OID 99894)
-- Name: jobs; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.jobs (
    id bigint NOT NULL,
    queue character varying(255) NOT NULL,
    payload text NOT NULL,
    attempts smallint NOT NULL,
    reserved_at integer,
    available_at integer NOT NULL,
    created_at integer NOT NULL
);


ALTER TABLE public.jobs OWNER TO crm_saas_app;

--
-- TOC entry 451 (class 1259 OID 99905)
-- Name: jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.jobs_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5294 (class 0 OID 0)
-- Dependencies: 451
-- Name: jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.jobs_id_seq OWNED BY public.jobs.id;


--
-- TOC entry 452 (class 1259 OID 99906)
-- Name: lead_activities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_activities (
    activity_id integer NOT NULL,
    lead_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_activities FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_activities OWNER TO crm_saas_app;

--
-- TOC entry 453 (class 1259 OID 99912)
-- Name: lead_pipeline_stages_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_pipeline_stages_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_pipeline_stages_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5295 (class 0 OID 0)
-- Dependencies: 453
-- Name: lead_pipeline_stages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_pipeline_stages_id_seq OWNED BY public.lead_pipeline_stages.id;


--
-- TOC entry 454 (class 1259 OID 99913)
-- Name: lead_pipelines_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_pipelines_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_pipelines_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5296 (class 0 OID 0)
-- Dependencies: 454
-- Name: lead_pipelines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_pipelines_id_seq OWNED BY public.lead_pipelines.id;


--
-- TOC entry 455 (class 1259 OID 99914)
-- Name: lead_products; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_products (
    id integer NOT NULL,
    quantity integer DEFAULT 0 NOT NULL,
    price numeric(12,4) DEFAULT NULL::numeric,
    amount numeric(12,4) DEFAULT NULL::numeric,
    lead_id integer NOT NULL,
    product_id integer NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    warehouse_id integer,
    warehouse_location_id integer,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer,
    is_recurring boolean DEFAULT false,
    billing_cycle character varying(50) DEFAULT NULL::character varying,
    contract_duration integer DEFAULT 1,
    contract_start_date date,
    contract_end_date date
);

ALTER TABLE ONLY public.lead_products FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_products OWNER TO crm_saas_app;

--
-- TOC entry 456 (class 1259 OID 99925)
-- Name: lead_products_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_products_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_products_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5297 (class 0 OID 0)
-- Dependencies: 456
-- Name: lead_products_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_products_id_seq OWNED BY public.lead_products.id;


--
-- TOC entry 457 (class 1259 OID 99926)
-- Name: lead_quotes; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_quotes (
    quote_id integer NOT NULL,
    lead_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_quotes FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_quotes OWNER TO crm_saas_app;

--
-- TOC entry 458 (class 1259 OID 99932)
-- Name: lead_sources_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_sources_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_sources_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5298 (class 0 OID 0)
-- Dependencies: 458
-- Name: lead_sources_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_sources_id_seq OWNED BY public.lead_sources.id;


--
-- TOC entry 459 (class 1259 OID 99933)
-- Name: lead_stage_history; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_stage_history (
    id bigint NOT NULL,
    lead_id integer NOT NULL,
    previous_stage_id integer,
    new_stage_id integer NOT NULL,
    changed_by integer,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    remarks text,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_stage_history FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_stage_history OWNER TO crm_saas_app;

--
-- TOC entry 460 (class 1259 OID 99944)
-- Name: lead_stage_history_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_stage_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_stage_history_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5299 (class 0 OID 0)
-- Dependencies: 460
-- Name: lead_stage_history_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_stage_history_id_seq OWNED BY public.lead_stage_history.id;


--
-- TOC entry 461 (class 1259 OID 99945)
-- Name: lead_stages; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_stages (
    id integer NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    is_user_defined boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_stages FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_stages OWNER TO crm_saas_app;

--
-- TOC entry 462 (class 1259 OID 99956)
-- Name: lead_stages_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_stages_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_stages_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5300 (class 0 OID 0)
-- Dependencies: 462
-- Name: lead_stages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_stages_id_seq OWNED BY public.lead_stages.id;


--
-- TOC entry 463 (class 1259 OID 99957)
-- Name: lead_tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.lead_tags (
    tag_id integer NOT NULL,
    lead_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.lead_tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.lead_tags OWNER TO crm_saas_app;

--
-- TOC entry 464 (class 1259 OID 99963)
-- Name: lead_types_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.lead_types_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lead_types_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5301 (class 0 OID 0)
-- Dependencies: 464
-- Name: lead_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.lead_types_id_seq OWNED BY public.lead_types.id;


--
-- TOC entry 465 (class 1259 OID 99964)
-- Name: leads_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.leads_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.leads_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5302 (class 0 OID 0)
-- Dependencies: 465
-- Name: leads_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.leads_id_seq OWNED BY public.leads.id;


--
-- TOC entry 466 (class 1259 OID 99965)
-- Name: marketing_campaigns; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.marketing_campaigns (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    subject character varying(255) NOT NULL,
    status boolean DEFAULT false NOT NULL,
    type character varying(255) NOT NULL,
    mail_to character varying(255) NOT NULL,
    spooling character varying(255) DEFAULT NULL::character varying,
    marketing_template_id integer,
    marketing_event_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.marketing_campaigns FORCE ROW LEVEL SECURITY;


ALTER TABLE public.marketing_campaigns OWNER TO crm_saas_app;

--
-- TOC entry 467 (class 1259 OID 99979)
-- Name: marketing_campaigns_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.marketing_campaigns_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.marketing_campaigns_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5303 (class 0 OID 0)
-- Dependencies: 467
-- Name: marketing_campaigns_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.marketing_campaigns_id_seq OWNED BY public.marketing_campaigns.id;


--
-- TOC entry 468 (class 1259 OID 99980)
-- Name: marketing_events; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.marketing_events (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255) NOT NULL,
    date date NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.marketing_events FORCE ROW LEVEL SECURITY;


ALTER TABLE public.marketing_events OWNER TO crm_saas_app;

--
-- TOC entry 469 (class 1259 OID 99990)
-- Name: marketing_events_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.marketing_events_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.marketing_events_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5304 (class 0 OID 0)
-- Dependencies: 469
-- Name: marketing_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.marketing_events_id_seq OWNED BY public.marketing_events.id;


--
-- TOC entry 470 (class 1259 OID 99991)
-- Name: migrations; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.migrations (
    id integer NOT NULL,
    migration character varying(255) NOT NULL,
    batch integer NOT NULL
);


ALTER TABLE public.migrations OWNER TO crm_saas_app;

--
-- TOC entry 471 (class 1259 OID 99997)
-- Name: migrations_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.migrations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.migrations_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5305 (class 0 OID 0)
-- Dependencies: 471
-- Name: migrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.migrations_id_seq OWNED BY public.migrations.id;


--
-- TOC entry 472 (class 1259 OID 99998)
-- Name: notifications; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.notifications (
    id integer NOT NULL,
    user_id integer,
    title character varying(255) NOT NULL,
    message text NOT NULL,
    module character varying(50) NOT NULL,
    entity_id integer,
    action_type character varying(50) DEFAULT 'created'::character varying NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    created_by integer,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.notifications FORCE ROW LEVEL SECURITY;


ALTER TABLE public.notifications OWNER TO crm_saas_app;

--
-- TOC entry 473 (class 1259 OID 100014)
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.notifications_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.notifications_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5306 (class 0 OID 0)
-- Dependencies: 473
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- TOC entry 474 (class 1259 OID 100015)
-- Name: organizations; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.organizations (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    address jsonb,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    user_id integer,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.organizations FORCE ROW LEVEL SECURITY;


ALTER TABLE public.organizations OWNER TO crm_saas_app;

--
-- TOC entry 475 (class 1259 OID 100024)
-- Name: organizations_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.organizations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.organizations_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5307 (class 0 OID 0)
-- Dependencies: 475
-- Name: organizations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.organizations_id_seq OWNED BY public.organizations.id;


--
-- TOC entry 476 (class 1259 OID 100025)
-- Name: person_activities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.person_activities (
    activity_id integer NOT NULL,
    person_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.person_activities FORCE ROW LEVEL SECURITY;


ALTER TABLE public.person_activities OWNER TO crm_saas_app;

--
-- TOC entry 477 (class 1259 OID 100031)
-- Name: person_tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.person_tags (
    tag_id integer NOT NULL,
    person_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.person_tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.person_tags OWNER TO crm_saas_app;

--
-- TOC entry 478 (class 1259 OID 100037)
-- Name: personal_access_tokens; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.personal_access_tokens (
    id bigint NOT NULL,
    tokenable_type character varying(255) NOT NULL,
    tokenable_id bigint NOT NULL,
    name character varying(255) NOT NULL,
    token character varying(64) NOT NULL,
    abilities text,
    last_used_at timestamp with time zone,
    expires_at timestamp with time zone,
    created_at timestamp with time zone,
    updated_at timestamp with time zone
);


ALTER TABLE public.personal_access_tokens OWNER TO crm_saas_app;

--
-- TOC entry 479 (class 1259 OID 100047)
-- Name: personal_access_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.personal_access_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.personal_access_tokens_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5308 (class 0 OID 0)
-- Dependencies: 479
-- Name: personal_access_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.personal_access_tokens_id_seq OWNED BY public.personal_access_tokens.id;


--
-- TOC entry 480 (class 1259 OID 100048)
-- Name: persons; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.persons (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    emails jsonb NOT NULL,
    contact_numbers jsonb,
    organization_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    job_title character varying(255) DEFAULT NULL::character varying,
    user_id integer,
    unique_id character varying(255) DEFAULT NULL::character varying,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.persons FORCE ROW LEVEL SECURITY;


ALTER TABLE public.persons OWNER TO crm_saas_app;

--
-- TOC entry 481 (class 1259 OID 100060)
-- Name: persons_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.persons_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.persons_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5309 (class 0 OID 0)
-- Dependencies: 481
-- Name: persons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.persons_id_seq OWNED BY public.persons.id;


--
-- TOC entry 525 (class 1259 OID 119470)
-- Name: platform_demo_requests; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_demo_requests (
    id bigint NOT NULL,
    name character varying(191) NOT NULL,
    email character varying(255) NOT NULL,
    company character varying(191),
    phone character varying(50),
    message text,
    status character varying(20) DEFAULT 'new'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    notes text,
    trial_tenant_id bigint,
    city character varying(100),
    state character varying(100),
    preferred_demo_date date,
    preferred_demo_time time without time zone,
    submission_id uuid,
    organization character varying(191),
    CONSTRAINT platform_demo_requests_status_check CHECK (((status)::text = ANY ((ARRAY['new'::character varying, 'contacted'::character varying, 'qualified'::character varying, 'closed'::character varying])::text[])))
);


ALTER TABLE public.platform_demo_requests OWNER TO crm_saas_app;

--
-- TOC entry 524 (class 1259 OID 119469)
-- Name: platform_demo_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_demo_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_demo_requests_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5310 (class 0 OID 0)
-- Dependencies: 524
-- Name: platform_demo_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_demo_requests_id_seq OWNED BY public.platform_demo_requests.id;


--
-- TOC entry 529 (class 1259 OID 119509)
-- Name: platform_email_templates; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_email_templates (
    id bigint NOT NULL,
    name character varying(191) NOT NULL,
    subject character varying(255) NOT NULL,
    content text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.platform_email_templates OWNER TO crm_saas_app;

--
-- TOC entry 528 (class 1259 OID 119508)
-- Name: platform_email_templates_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_email_templates_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_email_templates_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5311 (class 0 OID 0)
-- Dependencies: 528
-- Name: platform_email_templates_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_email_templates_id_seq OWNED BY public.platform_email_templates.id;


--
-- TOC entry 527 (class 1259 OID 119490)
-- Name: platform_notifications; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_notifications (
    id bigint NOT NULL,
    title character varying(191) NOT NULL,
    message text NOT NULL,
    type character varying(30) DEFAULT 'info'::character varying NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb
);


ALTER TABLE public.platform_notifications OWNER TO crm_saas_app;

--
-- TOC entry 526 (class 1259 OID 119489)
-- Name: platform_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_notifications_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5312 (class 0 OID 0)
-- Dependencies: 526
-- Name: platform_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_notifications_id_seq OWNED BY public.platform_notifications.id;


--
-- TOC entry 523 (class 1259 OID 119431)
-- Name: platform_payments; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_payments (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    subscription_id bigint,
    amount_cents bigint NOT NULL,
    currency character varying(3) DEFAULT 'USD'::character varying NOT NULL,
    status character varying(20) DEFAULT 'recorded'::character varying NOT NULL,
    method character varying(30) DEFAULT 'manual'::character varying NOT NULL,
    provider_order_id character varying(120),
    provider_payment_id character varying(120),
    reference character varying(191),
    notes text,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    pricing_tier_id bigint,
    provider_payment_link_id character varying(120),
    provider_payment_link_url text,
    CONSTRAINT platform_payments_amount_cents_check CHECK ((amount_cents > 0)),
    CONSTRAINT platform_payments_status_check CHECK (((status)::text = ANY ((ARRAY['created'::character varying, 'pending'::character varying, 'paid'::character varying, 'failed'::character varying, 'refunded'::character varying, 'recorded'::character varying])::text[])))
);


ALTER TABLE public.platform_payments OWNER TO crm_saas_app;

--
-- TOC entry 522 (class 1259 OID 119430)
-- Name: platform_payments_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_payments_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5313 (class 0 OID 0)
-- Dependencies: 522
-- Name: platform_payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_payments_id_seq OWNED BY public.platform_payments.id;


--
-- TOC entry 519 (class 1259 OID 119368)
-- Name: platform_pricing_tiers; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_pricing_tiers (
    id bigint NOT NULL,
    name character varying(120) NOT NULL,
    description text,
    amount_cents bigint NOT NULL,
    currency character varying(3) DEFAULT 'USD'::character varying NOT NULL,
    billing_interval character varying(20) DEFAULT 'monthly'::character varying NOT NULL,
    features jsonb DEFAULT '[]'::jsonb NOT NULL,
    limits jsonb DEFAULT '{}'::jsonb NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    trial_days integer DEFAULT 14 NOT NULL,
    CONSTRAINT platform_pricing_tiers_amount_cents_check CHECK ((amount_cents >= 0)),
    CONSTRAINT platform_pricing_tiers_billing_interval_check CHECK (((billing_interval)::text = ANY ((ARRAY['monthly'::character varying, 'yearly'::character varying, 'one_time'::character varying])::text[])))
);


ALTER TABLE public.platform_pricing_tiers OWNER TO crm_saas_app;

--
-- TOC entry 518 (class 1259 OID 119367)
-- Name: platform_pricing_tiers_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_pricing_tiers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_pricing_tiers_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5314 (class 0 OID 0)
-- Dependencies: 518
-- Name: platform_pricing_tiers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_pricing_tiers_id_seq OWNED BY public.platform_pricing_tiers.id;


--
-- TOC entry 532 (class 1259 OID 120049)
-- Name: platform_roles; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_roles (
    id bigint NOT NULL,
    name character varying(120) NOT NULL,
    description character varying(500),
    parent_role_id bigint,
    permission_type character varying(20) DEFAULT 'custom'::character varying NOT NULL,
    permissions jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT platform_roles_permission_type_check CHECK (((permission_type)::text = ANY ((ARRAY['all'::character varying, 'custom'::character varying])::text[])))
);


ALTER TABLE public.platform_roles OWNER TO crm_saas_app;

--
-- TOC entry 531 (class 1259 OID 120048)
-- Name: platform_roles_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_roles_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5315 (class 0 OID 0)
-- Dependencies: 531
-- Name: platform_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_roles_id_seq OWNED BY public.platform_roles.id;


--
-- TOC entry 530 (class 1259 OID 119527)
-- Name: platform_smtp_config; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_smtp_config (
    id smallint DEFAULT 1 NOT NULL,
    host character varying(255),
    port integer,
    secure boolean DEFAULT false NOT NULL,
    username character varying(255),
    password_encrypted text,
    from_email character varying(255),
    from_name character varying(191),
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    delivery_enabled boolean DEFAULT true NOT NULL,
    CONSTRAINT platform_smtp_config_id_check CHECK ((id = 1))
);


ALTER TABLE public.platform_smtp_config OWNER TO crm_saas_app;

--
-- TOC entry 521 (class 1259 OID 119398)
-- Name: platform_subscriptions; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_subscriptions (
    id bigint NOT NULL,
    tenant_id bigint NOT NULL,
    pricing_tier_id bigint,
    status character varying(20) DEFAULT 'trialing'::character varying NOT NULL,
    starts_at timestamp with time zone DEFAULT now() NOT NULL,
    ends_at timestamp with time zone,
    auto_renew boolean DEFAULT false NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT platform_subscriptions_status_check CHECK (((status)::text = ANY ((ARRAY['trialing'::character varying, 'pending'::character varying, 'active'::character varying, 'past_due'::character varying, 'cancelled'::character varying, 'expired'::character varying])::text[])))
);


ALTER TABLE public.platform_subscriptions OWNER TO crm_saas_app;

--
-- TOC entry 520 (class 1259 OID 119397)
-- Name: platform_subscriptions_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_subscriptions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_subscriptions_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5316 (class 0 OID 0)
-- Dependencies: 520
-- Name: platform_subscriptions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_subscriptions_id_seq OWNED BY public.platform_subscriptions.id;


--
-- TOC entry 534 (class 1259 OID 122060)
-- Name: platform_webhook_logs; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.platform_webhook_logs (
    id integer NOT NULL,
    event_id character varying(255) NOT NULL,
    event_type character varying(100) NOT NULL,
    gateway character varying(50) DEFAULT 'razorpay'::character varying,
    organization_id bigint,
    organization_name character varying(255),
    amount numeric(12,2),
    currency character varying(10) DEFAULT 'INR'::character varying,
    invoice_number character varying(100),
    payload jsonb,
    status character varying(50) DEFAULT 'Captured'::character varying,
    error_message text,
    created_at timestamp with time zone DEFAULT now(),
    processed_at timestamp with time zone
);


ALTER TABLE public.platform_webhook_logs OWNER TO crm_saas_app;

--
-- TOC entry 533 (class 1259 OID 122059)
-- Name: platform_webhook_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.platform_webhook_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.platform_webhook_logs_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5317 (class 0 OID 0)
-- Dependencies: 533
-- Name: platform_webhook_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.platform_webhook_logs_id_seq OWNED BY public.platform_webhook_logs.id;


--
-- TOC entry 482 (class 1259 OID 100061)
-- Name: product_activities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.product_activities (
    activity_id integer NOT NULL,
    product_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.product_activities FORCE ROW LEVEL SECURITY;


ALTER TABLE public.product_activities OWNER TO crm_saas_app;

--
-- TOC entry 483 (class 1259 OID 100067)
-- Name: product_inventories; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.product_inventories (
    id integer NOT NULL,
    in_stock integer DEFAULT 0 NOT NULL,
    allocated integer DEFAULT 0 NOT NULL,
    product_id integer NOT NULL,
    warehouse_id integer,
    warehouse_location_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.product_inventories FORCE ROW LEVEL SECURITY;


ALTER TABLE public.product_inventories OWNER TO crm_saas_app;

--
-- TOC entry 484 (class 1259 OID 100077)
-- Name: product_inventories_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.product_inventories_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_inventories_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5318 (class 0 OID 0)
-- Dependencies: 484
-- Name: product_inventories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.product_inventories_id_seq OWNED BY public.product_inventories.id;


--
-- TOC entry 485 (class 1259 OID 100078)
-- Name: product_tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.product_tags (
    tag_id integer NOT NULL,
    product_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.product_tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.product_tags OWNER TO crm_saas_app;

--
-- TOC entry 486 (class 1259 OID 100084)
-- Name: products_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.products_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.products_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5319 (class 0 OID 0)
-- Dependencies: 486
-- Name: products_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.products_id_seq OWNED BY public.products.id;


--
-- TOC entry 487 (class 1259 OID 100085)
-- Name: quote_items_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.quote_items_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.quote_items_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5320 (class 0 OID 0)
-- Dependencies: 487
-- Name: quote_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.quote_items_id_seq OWNED BY public.quote_items.id;


--
-- TOC entry 488 (class 1259 OID 100086)
-- Name: quotes; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.quotes (
    id integer NOT NULL,
    subject character varying(255) NOT NULL,
    description text,
    billing_address jsonb,
    shipping_address jsonb,
    discount_percent numeric(12,4) DEFAULT 0.0000,
    discount_amount numeric(12,4) DEFAULT NULL::numeric,
    tax_amount numeric(12,4) DEFAULT NULL::numeric,
    adjustment_amount numeric(12,4) DEFAULT NULL::numeric,
    sub_total numeric(12,4) DEFAULT NULL::numeric,
    grand_total numeric(12,4) DEFAULT NULL::numeric,
    expired_at timestamp with time zone,
    person_id integer,
    user_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    lead_id integer,
    quote_status character varying(50) DEFAULT 'draft'::character varying NOT NULL,
    sent_at timestamp with time zone,
    accepted_at timestamp with time zone,
    rejected_at timestamp with time zone,
    rejection_reason text,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.quotes FORCE ROW LEVEL SECURITY;


ALTER TABLE public.quotes OWNER TO crm_saas_app;

--
-- TOC entry 489 (class 1259 OID 100103)
-- Name: quotes_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.quotes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.quotes_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5321 (class 0 OID 0)
-- Dependencies: 489
-- Name: quotes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.quotes_id_seq OWNED BY public.quotes.id;


--
-- TOC entry 490 (class 1259 OID 100104)
-- Name: roles; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.roles (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    permission_type character varying(255) NOT NULL,
    permissions jsonb,
    created_by integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    parent_role_id integer,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.roles FORCE ROW LEVEL SECURITY;


ALTER TABLE public.roles OWNER TO crm_saas_app;

--
-- TOC entry 491 (class 1259 OID 100114)
-- Name: roles_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.roles_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.roles_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5322 (class 0 OID 0)
-- Dependencies: 491
-- Name: roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.roles_id_seq OWNED BY public.roles.id;


--
-- TOC entry 492 (class 1259 OID 100115)
-- Name: saas_super_admins; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.saas_super_admins (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    email character varying(255) NOT NULL,
    password_hash character varying(255) NOT NULL,
    status character varying(50) DEFAULT 'active'::character varying,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    platform_role_id bigint,
    is_platform_owner boolean DEFAULT false NOT NULL,
    phone character varying(20)
);


ALTER TABLE public.saas_super_admins OWNER TO crm_saas_app;

--
-- TOC entry 493 (class 1259 OID 100127)
-- Name: saas_super_admins_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.saas_super_admins_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.saas_super_admins_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5323 (class 0 OID 0)
-- Dependencies: 493
-- Name: saas_super_admins_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.saas_super_admins_id_seq OWNED BY public.saas_super_admins.id;


--
-- TOC entry 494 (class 1259 OID 100128)
-- Name: saas_tenants; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.saas_tenants (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    slug character varying(100) NOT NULL,
    domain character varying(255),
    status character varying(50) DEFAULT 'active'::character varying,
    plan character varying(50) DEFAULT 'pro'::character varying,
    logo_url text,
    settings jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    subscription_expiry_date timestamp with time zone
);


ALTER TABLE public.saas_tenants OWNER TO crm_saas_app;

--
-- TOC entry 495 (class 1259 OID 100141)
-- Name: saas_tenants_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.saas_tenants_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.saas_tenants_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5324 (class 0 OID 0)
-- Dependencies: 495
-- Name: saas_tenants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.saas_tenants_id_seq OWNED BY public.saas_tenants.id;


--
-- TOC entry 496 (class 1259 OID 100142)
-- Name: tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.tags (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    color character varying(255) DEFAULT NULL::character varying,
    user_id integer,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.tags OWNER TO crm_saas_app;

--
-- TOC entry 497 (class 1259 OID 100151)
-- Name: tags_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.tags_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.tags_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5325 (class 0 OID 0)
-- Dependencies: 497
-- Name: tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.tags_id_seq OWNED BY public.tags.id;


--
-- TOC entry 498 (class 1259 OID 100152)
-- Name: user_groups; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.user_groups (
    group_id integer NOT NULL,
    user_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.user_groups FORCE ROW LEVEL SECURITY;


ALTER TABLE public.user_groups OWNER TO crm_saas_app;

--
-- TOC entry 499 (class 1259 OID 100158)
-- Name: user_password_resets; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.user_password_resets (
    email character varying(255) NOT NULL,
    token character varying(255) NOT NULL,
    created_at timestamp with time zone
);


ALTER TABLE public.user_password_resets OWNER TO crm_saas_app;

--
-- TOC entry 500 (class 1259 OID 100165)
-- Name: users; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.users (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    email character varying(255) NOT NULL,
    password character varying(255) DEFAULT NULL::character varying,
    status boolean DEFAULT false NOT NULL,
    view_permission character varying(255) DEFAULT 'global'::character varying,
    role_id integer NOT NULL,
    created_by integer,
    remember_token character varying(100) DEFAULT NULL::character varying,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    image character varying(255) DEFAULT NULL::character varying,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.users FORCE ROW LEVEL SECURITY;


ALTER TABLE public.users OWNER TO crm_saas_app;

--
-- TOC entry 501 (class 1259 OID 100181)
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5326 (class 0 OID 0)
-- Dependencies: 501
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- TOC entry 502 (class 1259 OID 100182)
-- Name: v_lead_report; Type: VIEW; Schema: public; Owner: crm_saas_app
--

CREATE VIEW public.v_lead_report AS
 SELECT l.id,
    l.tenant_id,
    l.title,
    l.description,
    COALESCE(l.lead_value, (0)::numeric) AS lead_value,
    l.status,
    l.lost_reason,
    l.closed_at,
    l.user_id,
    l.person_id,
    l.organization_id,
    l.lead_source_id,
    l.lead_type_id,
    l.lead_pipeline_id,
    l.lead_pipeline_stage_id,
    l.created_at,
    l.updated_at,
    l.expected_close_date,
    COALESCE(u.name, 'Unassigned'::character varying) AS owner_name,
    p.name AS person_name,
    o.name AS organization_name,
    COALESCE(ls.name, 'Unknown'::character varying) AS source_name,
    COALESCE(lt.name, 'Standard'::character varying) AS type_name,
    COALESCE(lp.name, 'Default Pipeline'::character varying) AS pipeline_name,
    COALESCE(lp.rotten_days, 30) AS rotten_days,
    s.code AS stage_code,
    COALESCE(s.name, 'New'::character varying) AS stage_name,
    COALESCE(s.probability, 10) AS stage_probability,
    COALESCE(s.sort_order, 1) AS stage_order,
        CASE
            WHEN (lower((COALESCE(s.code, ''::character varying))::text) = 'won'::text) THEN 'won'::text
            WHEN (lower((COALESCE(s.code, ''::character varying))::text) = 'lost'::text) THEN 'lost'::text
            ELSE 'open'::text
        END AS outcome
   FROM (((((((public.leads l
     LEFT JOIN public.users u ON ((u.id = l.user_id)))
     LEFT JOIN public.persons p ON ((p.id = l.person_id)))
     LEFT JOIN public.organizations o ON ((o.id = l.organization_id)))
     LEFT JOIN public.lead_sources ls ON ((ls.id = l.lead_source_id)))
     LEFT JOIN public.lead_types lt ON ((lt.id = l.lead_type_id)))
     LEFT JOIN public.lead_pipelines lp ON ((lp.id = l.lead_pipeline_id)))
     LEFT JOIN public.lead_pipeline_stages s ON ((s.id = l.lead_pipeline_stage_id)));


ALTER VIEW public.v_lead_report OWNER TO crm_saas_app;

--
-- TOC entry 503 (class 1259 OID 100187)
-- Name: warehouse_activities; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.warehouse_activities (
    activity_id integer NOT NULL,
    warehouse_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.warehouse_activities FORCE ROW LEVEL SECURITY;


ALTER TABLE public.warehouse_activities OWNER TO crm_saas_app;

--
-- TOC entry 504 (class 1259 OID 100193)
-- Name: warehouse_locations; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.warehouse_locations (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    warehouse_id integer NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.warehouse_locations FORCE ROW LEVEL SECURITY;


ALTER TABLE public.warehouse_locations OWNER TO crm_saas_app;

--
-- TOC entry 505 (class 1259 OID 100200)
-- Name: warehouse_locations_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.warehouse_locations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.warehouse_locations_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5327 (class 0 OID 0)
-- Dependencies: 505
-- Name: warehouse_locations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.warehouse_locations_id_seq OWNED BY public.warehouse_locations.id;


--
-- TOC entry 506 (class 1259 OID 100201)
-- Name: warehouse_tags; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.warehouse_tags (
    tag_id integer NOT NULL,
    warehouse_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.warehouse_tags FORCE ROW LEVEL SECURITY;


ALTER TABLE public.warehouse_tags OWNER TO crm_saas_app;

--
-- TOC entry 507 (class 1259 OID 100207)
-- Name: warehouses; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.warehouses (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    description text,
    contact_name character varying(255) NOT NULL,
    contact_emails jsonb NOT NULL,
    contact_numbers jsonb NOT NULL,
    contact_address jsonb NOT NULL,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    custom_attributes jsonb DEFAULT '{}'::jsonb,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.warehouses FORCE ROW LEVEL SECURITY;


ALTER TABLE public.warehouses OWNER TO crm_saas_app;

--
-- TOC entry 508 (class 1259 OID 100220)
-- Name: warehouses_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.warehouses_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.warehouses_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5328 (class 0 OID 0)
-- Dependencies: 508
-- Name: warehouses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.warehouses_id_seq OWNED BY public.warehouses.id;


--
-- TOC entry 509 (class 1259 OID 100221)
-- Name: web_form_attributes; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.web_form_attributes (
    id integer NOT NULL,
    name character varying(255) DEFAULT NULL::character varying,
    placeholder character varying(255) DEFAULT NULL::character varying,
    is_required boolean DEFAULT false NOT NULL,
    is_hidden boolean DEFAULT false NOT NULL,
    sort_order integer,
    attribute_id integer NOT NULL,
    web_form_id integer NOT NULL,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.web_form_attributes FORCE ROW LEVEL SECURITY;


ALTER TABLE public.web_form_attributes OWNER TO crm_saas_app;

--
-- TOC entry 510 (class 1259 OID 100236)
-- Name: web_form_attributes_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.web_form_attributes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.web_form_attributes_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5329 (class 0 OID 0)
-- Dependencies: 510
-- Name: web_form_attributes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.web_form_attributes_id_seq OWNED BY public.web_form_attributes.id;


--
-- TOC entry 511 (class 1259 OID 100237)
-- Name: web_form_submissions_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.web_form_submissions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.web_form_submissions_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5330 (class 0 OID 0)
-- Dependencies: 511
-- Name: web_form_submissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.web_form_submissions_id_seq OWNED BY public.web_form_submissions.id;


--
-- TOC entry 512 (class 1259 OID 100238)
-- Name: web_forms; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.web_forms (
    id integer NOT NULL,
    form_id character varying(255) NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    submit_button_label text NOT NULL,
    submit_success_action character varying(255) NOT NULL,
    submit_success_content character varying(255) NOT NULL,
    create_lead boolean DEFAULT false NOT NULL,
    lead_pipeline_id integer,
    background_color character varying(255) DEFAULT NULL::character varying,
    form_background_color character varying(255) DEFAULT NULL::character varying,
    form_title_color character varying(255) DEFAULT NULL::character varying,
    form_submit_button_color character varying(255) DEFAULT NULL::character varying,
    attribute_label_color character varying(255) DEFAULT NULL::character varying,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.web_forms FORCE ROW LEVEL SECURITY;


ALTER TABLE public.web_forms OWNER TO crm_saas_app;

--
-- TOC entry 513 (class 1259 OID 100257)
-- Name: web_forms_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.web_forms_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.web_forms_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5331 (class 0 OID 0)
-- Dependencies: 513
-- Name: web_forms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.web_forms_id_seq OWNED BY public.web_forms.id;


--
-- TOC entry 514 (class 1259 OID 100258)
-- Name: webhooks; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.webhooks (
    id bigint NOT NULL,
    name character varying(255) NOT NULL,
    entity_type character varying(255) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    method character varying(255) NOT NULL,
    end_point character varying(255) NOT NULL,
    query_params jsonb,
    headers jsonb,
    payload_type character varying(255) NOT NULL,
    raw_payload_type character varying(255) NOT NULL,
    payload jsonb,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.webhooks FORCE ROW LEVEL SECURITY;


ALTER TABLE public.webhooks OWNER TO crm_saas_app;

--
-- TOC entry 515 (class 1259 OID 100272)
-- Name: webhooks_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.webhooks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.webhooks_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5332 (class 0 OID 0)
-- Dependencies: 515
-- Name: webhooks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.webhooks_id_seq OWNED BY public.webhooks.id;


--
-- TOC entry 516 (class 1259 OID 100273)
-- Name: workflows; Type: TABLE; Schema: public; Owner: crm_saas_app
--

CREATE TABLE public.workflows (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255) DEFAULT NULL::character varying,
    entity_type character varying(255) NOT NULL,
    event character varying(255) NOT NULL,
    condition_type character varying(255) DEFAULT 'and'::character varying NOT NULL,
    conditions jsonb,
    actions jsonb,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    tenant_id integer DEFAULT (NULLIF(current_setting('app.current_tenant_id'::text, true), ''::text))::integer
);

ALTER TABLE ONLY public.workflows FORCE ROW LEVEL SECURITY;


ALTER TABLE public.workflows OWNER TO crm_saas_app;

--
-- TOC entry 517 (class 1259 OID 100286)
-- Name: workflows_id_seq; Type: SEQUENCE; Schema: public; Owner: crm_saas_app
--

CREATE SEQUENCE public.workflows_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.workflows_id_seq OWNER TO crm_saas_app;

--
-- TOC entry 5333 (class 0 OID 0)
-- Dependencies: 517
-- Name: workflows_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: crm_saas_app
--

ALTER SEQUENCE public.workflows_id_seq OWNED BY public.workflows.id;


--
-- TOC entry 4175 (class 2604 OID 100287)
-- Name: activities id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.activities ALTER COLUMN id SET DEFAULT nextval('public.activities_id_seq'::regclass);


--
-- TOC entry 4180 (class 2604 OID 100288)
-- Name: activity_files id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.activity_files ALTER COLUMN id SET DEFAULT nextval('public.activity_files_id_seq'::regclass);


--
-- TOC entry 4182 (class 2604 OID 100289)
-- Name: activity_participants id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.activity_participants ALTER COLUMN id SET DEFAULT nextval('public.activity_participants_id_seq'::regclass);


--
-- TOC entry 4184 (class 2604 OID 100290)
-- Name: attribute_options id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.attribute_options ALTER COLUMN id SET DEFAULT nextval('public.attribute_options_id_seq'::regclass);


--
-- TOC entry 4187 (class 2604 OID 100291)
-- Name: attribute_values id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.attribute_values ALTER COLUMN id SET DEFAULT nextval('public.attribute_values_id_seq'::regclass);


--
-- TOC entry 4191 (class 2604 OID 100292)
-- Name: attributes id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.attributes ALTER COLUMN id SET DEFAULT nextval('public.attributes_id_seq'::regclass);


--
-- TOC entry 4199 (class 2604 OID 100293)
-- Name: contact_export_batch_items id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.contact_export_batch_items ALTER COLUMN id SET DEFAULT nextval('public.contact_export_batch_items_id_seq'::regclass);


--
-- TOC entry 4203 (class 2604 OID 100294)
-- Name: contact_export_batches id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.contact_export_batches ALTER COLUMN id SET DEFAULT nextval('public.contact_export_batches_id_seq'::regclass);


--
-- TOC entry 4213 (class 2604 OID 100295)
-- Name: core_config id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.core_config ALTER COLUMN id SET DEFAULT nextval('public.core_config_id_seq'::regclass);


--
-- TOC entry 4217 (class 2604 OID 100296)
-- Name: countries id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.countries ALTER COLUMN id SET DEFAULT nextval('public.countries_id_seq'::regclass);


--
-- TOC entry 4403 (class 2604 OID 124698)
-- Name: country_cities id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.country_cities ALTER COLUMN id SET DEFAULT nextval('public.country_cities_id_seq'::regclass);


--
-- TOC entry 4218 (class 2604 OID 100297)
-- Name: country_states id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.country_states ALTER COLUMN id SET DEFAULT nextval('public.country_states_id_seq'::regclass);


--
-- TOC entry 4219 (class 2604 OID 100298)
-- Name: datagrid_saved_filters id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.datagrid_saved_filters ALTER COLUMN id SET DEFAULT nextval('public.datagrid_saved_filters_id_seq'::regclass);


--
-- TOC entry 4116 (class 2604 OID 100299)
-- Name: email_attachments id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.email_attachments ALTER COLUMN id SET DEFAULT nextval('public.email_attachments_id_seq'::regclass);


--
-- TOC entry 4222 (class 2604 OID 100300)
-- Name: email_templates id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.email_templates ALTER COLUMN id SET DEFAULT nextval('public.email_templates_id_seq'::regclass);


--
-- TOC entry 4160 (class 2604 OID 100301)
-- Name: emails id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.emails ALTER COLUMN id SET DEFAULT nextval('public.emails_id_seq'::regclass);


--
-- TOC entry 4224 (class 2604 OID 100302)
-- Name: failed_jobs id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.failed_jobs ALTER COLUMN id SET DEFAULT nextval('public.failed_jobs_id_seq'::regclass);


--
-- TOC entry 4166 (class 2604 OID 100303)
-- Name: google_contact_accounts id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.google_contact_accounts ALTER COLUMN id SET DEFAULT nextval('public.google_contact_accounts_id_seq'::regclass);


--
-- TOC entry 4226 (class 2604 OID 100304)
-- Name: groups id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.groups ALTER COLUMN id SET DEFAULT nextval('public.groups_id_seq'::regclass);


--
-- TOC entry 4229 (class 2604 OID 100305)
-- Name: import_batches id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.import_batches ALTER COLUMN id SET DEFAULT nextval('public.import_batches_id_seq'::regclass);


--
-- TOC entry 4232 (class 2604 OID 100306)
-- Name: imports id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.imports ALTER COLUMN id SET DEFAULT nextval('public.imports_id_seq'::regclass);


--
-- TOC entry 4246 (class 2604 OID 100307)
-- Name: jobs id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.jobs ALTER COLUMN id SET DEFAULT nextval('public.jobs_id_seq'::regclass);


--
-- TOC entry 4154 (class 2604 OID 100308)
-- Name: lead_pipeline_stages id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_pipeline_stages ALTER COLUMN id SET DEFAULT nextval('public.lead_pipeline_stages_id_seq'::regclass);


--
-- TOC entry 4146 (class 2604 OID 100309)
-- Name: lead_pipelines id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_pipelines ALTER COLUMN id SET DEFAULT nextval('public.lead_pipelines_id_seq'::regclass);


--
-- TOC entry 4248 (class 2604 OID 100310)
-- Name: lead_products id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_products ALTER COLUMN id SET DEFAULT nextval('public.lead_products_id_seq'::regclass);


--
-- TOC entry 4150 (class 2604 OID 100311)
-- Name: lead_sources id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_sources ALTER COLUMN id SET DEFAULT nextval('public.lead_sources_id_seq'::regclass);


--
-- TOC entry 4257 (class 2604 OID 100312)
-- Name: lead_stage_history id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_stage_history ALTER COLUMN id SET DEFAULT nextval('public.lead_stage_history_id_seq'::regclass);


--
-- TOC entry 4260 (class 2604 OID 100313)
-- Name: lead_stages id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_stages ALTER COLUMN id SET DEFAULT nextval('public.lead_stages_id_seq'::regclass);


--
-- TOC entry 4152 (class 2604 OID 100314)
-- Name: lead_types id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.lead_types ALTER COLUMN id SET DEFAULT nextval('public.lead_types_id_seq'::regclass);


--
-- TOC entry 4133 (class 2604 OID 100315)
-- Name: leads id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.leads ALTER COLUMN id SET DEFAULT nextval('public.leads_id_seq'::regclass);


--
-- TOC entry 4264 (class 2604 OID 100316)
-- Name: marketing_campaigns id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.marketing_campaigns ALTER COLUMN id SET DEFAULT nextval('public.marketing_campaigns_id_seq'::regclass);


--
-- TOC entry 4268 (class 2604 OID 100317)
-- Name: marketing_events id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.marketing_events ALTER COLUMN id SET DEFAULT nextval('public.marketing_events_id_seq'::regclass);


--
-- TOC entry 4270 (class 2604 OID 100318)
-- Name: migrations id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.migrations ALTER COLUMN id SET DEFAULT nextval('public.migrations_id_seq'::regclass);


--
-- TOC entry 4271 (class 2604 OID 100319)
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- TOC entry 4277 (class 2604 OID 100320)
-- Name: organizations id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.organizations ALTER COLUMN id SET DEFAULT nextval('public.organizations_id_seq'::regclass);


--
-- TOC entry 4282 (class 2604 OID 100321)
-- Name: personal_access_tokens id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.personal_access_tokens ALTER COLUMN id SET DEFAULT nextval('public.personal_access_tokens_id_seq'::regclass);


--
-- TOC entry 4283 (class 2604 OID 100322)
-- Name: persons id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.persons ALTER COLUMN id SET DEFAULT nextval('public.persons_id_seq'::regclass);


--
-- TOC entry 4378 (class 2604 OID 119473)
-- Name: platform_demo_requests id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_demo_requests ALTER COLUMN id SET DEFAULT nextval('public.platform_demo_requests_id_seq'::regclass);


--
-- TOC entry 4387 (class 2604 OID 119512)
-- Name: platform_email_templates id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_email_templates ALTER COLUMN id SET DEFAULT nextval('public.platform_email_templates_id_seq'::regclass);


--
-- TOC entry 4382 (class 2604 OID 119493)
-- Name: platform_notifications id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_notifications ALTER COLUMN id SET DEFAULT nextval('public.platform_notifications_id_seq'::regclass);


--
-- TOC entry 4372 (class 2604 OID 119434)
-- Name: platform_payments id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_payments ALTER COLUMN id SET DEFAULT nextval('public.platform_payments_id_seq'::regclass);


--
-- TOC entry 4357 (class 2604 OID 119371)
-- Name: platform_pricing_tiers id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_pricing_tiers ALTER COLUMN id SET DEFAULT nextval('public.platform_pricing_tiers_id_seq'::regclass);


--
-- TOC entry 4394 (class 2604 OID 120052)
-- Name: platform_roles id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_roles ALTER COLUMN id SET DEFAULT nextval('public.platform_roles_id_seq'::regclass);


--
-- TOC entry 4366 (class 2604 OID 119401)
-- Name: platform_subscriptions id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_subscriptions ALTER COLUMN id SET DEFAULT nextval('public.platform_subscriptions_id_seq'::regclass);


--
-- TOC entry 4398 (class 2604 OID 122063)
-- Name: platform_webhook_logs id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.platform_webhook_logs ALTER COLUMN id SET DEFAULT nextval('public.platform_webhook_logs_id_seq'::regclass);


--
-- TOC entry 4289 (class 2604 OID 100323)
-- Name: product_inventories id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.product_inventories ALTER COLUMN id SET DEFAULT nextval('public.product_inventories_id_seq'::regclass);


--
-- TOC entry 4138 (class 2604 OID 100324)
-- Name: products id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.products ALTER COLUMN id SET DEFAULT nextval('public.products_id_seq'::regclass);


--
-- TOC entry 4121 (class 2604 OID 100325)
-- Name: quote_items id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.quote_items ALTER COLUMN id SET DEFAULT nextval('public.quote_items_id_seq'::regclass);


--
-- TOC entry 4294 (class 2604 OID 100326)
-- Name: quotes id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.quotes ALTER COLUMN id SET DEFAULT nextval('public.quotes_id_seq'::regclass);


--
-- TOC entry 4304 (class 2604 OID 100327)
-- Name: roles id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.roles ALTER COLUMN id SET DEFAULT nextval('public.roles_id_seq'::regclass);


--
-- TOC entry 4307 (class 2604 OID 100328)
-- Name: saas_super_admins id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.saas_super_admins ALTER COLUMN id SET DEFAULT nextval('public.saas_super_admins_id_seq'::regclass);


--
-- TOC entry 4312 (class 2604 OID 100329)
-- Name: saas_tenants id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.saas_tenants ALTER COLUMN id SET DEFAULT nextval('public.saas_tenants_id_seq'::regclass);


--
-- TOC entry 4318 (class 2604 OID 100330)
-- Name: tags id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.tags ALTER COLUMN id SET DEFAULT nextval('public.tags_id_seq'::regclass);


--
-- TOC entry 4322 (class 2604 OID 100331)
-- Name: users id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- TOC entry 4330 (class 2604 OID 100332)
-- Name: warehouse_locations id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.warehouse_locations ALTER COLUMN id SET DEFAULT nextval('public.warehouse_locations_id_seq'::regclass);


--
-- TOC entry 4333 (class 2604 OID 100333)
-- Name: warehouses id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.warehouses ALTER COLUMN id SET DEFAULT nextval('public.warehouses_id_seq'::regclass);


--
-- TOC entry 4336 (class 2604 OID 100334)
-- Name: web_form_attributes id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.web_form_attributes ALTER COLUMN id SET DEFAULT nextval('public.web_form_attributes_id_seq'::regclass);


--
-- TOC entry 4171 (class 2604 OID 100335)
-- Name: web_form_submissions id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.web_form_submissions ALTER COLUMN id SET DEFAULT nextval('public.web_form_submissions_id_seq'::regclass);


--
-- TOC entry 4342 (class 2604 OID 100336)
-- Name: web_forms id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.web_forms ALTER COLUMN id SET DEFAULT nextval('public.web_forms_id_seq'::regclass);


--
-- TOC entry 4350 (class 2604 OID 100337)
-- Name: webhooks id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.webhooks ALTER COLUMN id SET DEFAULT nextval('public.webhooks_id_seq'::regclass);


--
-- TOC entry 4353 (class 2604 OID 100338)
-- Name: workflows id; Type: DEFAULT; Schema: public; Owner: crm_saas_app
--

ALTER TABLE ONLY public.workflows ALTER COLUMN id SET DEFAULT nextval('public.workflows_id_seq'::regclass);


--
-- TOC entry 5142 (class 0 OID 99644)
-- Dependencies: 411
-- Data for Name: activities; Type: TABLE DATA; Schema: public; Owner: crm_saas_app
--

COPY public.activities (id, title, type, comment, additional, schedule_from, schedule_to, is_done, user_id, created_at, updated_at, location, completed_at, next_follow_up_at, outcome, reminder_at, tenant_id) FROM stdin;
