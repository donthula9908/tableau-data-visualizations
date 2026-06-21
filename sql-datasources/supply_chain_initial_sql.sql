-- ─────────────────────────────────────────────────────────────────
-- Tableau Custom SQL — Supply Chain Dashboard
-- Connection: Snowflake (live, warehouse: ANALYTICS_WH)
-- Schema: GOLD
-- Tableau parameter: <Parameters.Date Range Start>, <Parameters.Date Range End>
-- ─────────────────────────────────────────────────────────────────

-- Custom Initial SQL (runs once per session, sets warehouse context)
-- Paste in: Edit Connection > Initial SQL tab

USE WAREHOUSE ANALYTICS_WH;
USE SCHEMA GOLD;
ALTER SESSION SET QUERY_TAG = 'tableau_supply_chain_dashboard';


-- ─────────────────────────────────────────────────────────────────
-- MAIN CUSTOM SQL (paste in Custom SQL datasource dialog)
-- ─────────────────────────────────────────────────────────────────

WITH supplier_performance AS (
    SELECT
        s.supplier_id,
        s.supplier_name,
        s.country              AS supplier_country,
        s.tier                 AS supplier_tier,
        po.po_id,
        po.po_date,
        po.promised_delivery_date,
        po.actual_delivery_date,
        pod.product_sku,
        p.product_name,
        p.category,
        pod.ordered_quantity,
        pod.delivered_quantity,
        pod.unit_cost,
        pod.ordered_quantity * pod.unit_cost AS po_line_value,
        -- OTIF flags
        CASE
            WHEN po.actual_delivery_date <= po.promised_delivery_date THEN 1 ELSE 0
        END AS delivered_on_time,
        CASE
            WHEN pod.delivered_quantity >= pod.ordered_quantity THEN 1 ELSE 0
        END AS delivered_in_full,
        DATEDIFF('day', po.po_date, po.actual_delivery_date) AS lead_time_days
    FROM gold.fct_purchase_orders        po
    JOIN gold.fct_purchase_order_details pod  ON po.po_id = pod.po_id
    JOIN gold.dim_suppliers              s    ON po.supplier_id = s.supplier_id
    JOIN gold.dim_products               p    ON pod.product_sku = p.product_sku
    WHERE po.po_date >= <Parameters.Date Range Start>
      AND po.po_date <= <Parameters.Date Range End>
      AND po.status NOT IN ('CANCELLED', 'DRAFT')
),

inventory_snapshot AS (
    SELECT
        product_sku,
        snapshot_date,
        warehouse_code,
        on_hand_quantity,
        in_transit_quantity,
        reserved_quantity,
        on_hand_quantity - reserved_quantity  AS available_quantity,
        unit_cost,
        on_hand_quantity * unit_cost          AS inventory_value
    FROM gold.fct_inventory_daily
    WHERE snapshot_date = (
        SELECT MAX(snapshot_date) FROM gold.fct_inventory_daily
    )
),

shipment_tracking AS (
    SELECT
        sh.shipment_id,
        sh.po_id,
        sh.carrier,
        sh.tracking_number,
        sh.origin_country,
        sh.destination_warehouse,
        sh.shipped_date,
        sh.estimated_delivery_date,
        sh.actual_delivery_date,
        sh.shipment_weight_kg,
        sh.freight_cost_usd,
        DATEDIFF('day', sh.shipped_date, sh.actual_delivery_date) AS transit_days
    FROM gold.fct_shipments sh
    WHERE sh.shipped_date >= <Parameters.Date Range Start>
)

SELECT
    sp.*,
    inv.on_hand_quantity,
    inv.available_quantity,
    inv.inventory_value,
    inv.in_transit_quantity,
    st.carrier,
    st.transit_days,
    st.freight_cost_usd,
    -- Calculated fields to reduce Tableau compute
    ROUND(
        SUM(delivered_on_time) OVER (PARTITION BY sp.supplier_id)
        / NULLIF(COUNT(*) OVER (PARTITION BY sp.supplier_id), 0) * 100,
        1
    ) AS supplier_on_time_rate,
    ROUND(
        SUM(CASE WHEN delivered_on_time = 1 AND delivered_in_full = 1 THEN 1 ELSE 0 END)
            OVER (PARTITION BY sp.supplier_id)
        / NULLIF(COUNT(*) OVER (PARTITION BY sp.supplier_id), 0) * 100,
        1
    ) AS supplier_otif_rate,
    AVG(lead_time_days) OVER (PARTITION BY sp.supplier_id) AS avg_supplier_lead_time
FROM supplier_performance sp
LEFT JOIN inventory_snapshot inv
    ON sp.product_sku = inv.product_sku
LEFT JOIN shipment_tracking st
    ON sp.po_id = st.po_id
ORDER BY sp.po_date DESC
