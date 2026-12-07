USE ewaste_db;

-- =========================================================
-- 1. CRUD OPERATIONS (INSERT, SELECT, UPDATE, DELETE)
-- =========================================================
-- CREATE
INSERT INTO ewaste_lots (center_id, lot_code, received_date, gross_weight_kg, lot_status)
VALUES (4, 'LOT-HYD-005', '2026-12-07', 195.40, 'RECEIVED');

-- READ
SELECT lot_id, lot_code, received_date, gross_weight_kg, lot_status
FROM ewaste_lots
ORDER BY received_date DESC;

-- UPDATE
UPDATE ewaste_lots
SET lot_status = 'IN_PROGRESS'
WHERE lot_code = 'LOT-BLR-004';

-- DELETE
DELETE FROM ewaste_lots
WHERE lot_code = 'LOT-HYD-005' AND lot_status = 'RECEIVED';

-- =========================================================
-- 2. JOINS (3 DISTINCT JOIN TYPES)
-- =========================================================
-- JOIN 1 (INNER JOIN): Complete Salvage Sales Lineage (Buyer -> Component -> Device -> Lot)
SELECT ss.sale_id, rb.company_name AS buyer, rc.component_type, rc.spec_label,
       di.brand AS source_device, el.lot_code, ss.sale_price, ss.sale_date
FROM salvage_sales ss
INNER JOIN refurb_buyers rb ON ss.buyer_id = rb.buyer_id
INNER JOIN recovered_components rc ON ss.component_id = rc.component_id
INNER JOIN dismantled_items di ON rc.item_id = di.item_id
INNER JOIN ewaste_lots el ON di.lot_id = el.lot_id;

-- JOIN 2 (LEFT JOIN): All Collection Centers & Dispatched E-Waste Weight (Includes Zero-Lot Centers)
SELECT cc.center_id, cc.center_name, cc.city,
       COUNT(el.lot_id) AS total_lots,
       COALESCE(SUM(el.gross_weight_kg), 0.00) AS total_weight_kg
FROM collection_centers cc
LEFT JOIN ewaste_lots el ON cc.center_id = el.center_id
GROUP BY cc.center_id, cc.center_name, cc.city;

-- JOIN 3 (RIGHT JOIN): Buyer Purchase Activity Across All Registered Refurbishment Buyers
SELECT rb.company_name, rb.city,
       COUNT(ss.sale_id) AS components_purchased,
       COALESCE(SUM(ss.sale_price), 0.00) AS total_spend
FROM salvage_sales ss
RIGHT JOIN refurb_buyers rb ON ss.buyer_id = rb.buyer_id
GROUP BY rb.buyer_id, rb.company_name, rb.city;

-- =========================================================
-- 3. AGGREGATE FUNCTIONS (COUNT, SUM, AVG, MIN, MAX)
-- =========================================================
SELECT
    COUNT(*) AS total_non_hazmat_parts,
    SUM(estimated_value) AS total_estimated_pool,
    ROUND(AVG(estimated_value), 2) AS avg_part_value,
    MIN(estimated_value) AS min_part_value,
    MAX(estimated_value) AS max_part_value
FROM recovered_components
WHERE is_hazardous = 0;

-- =========================================================
-- 4. NESTED QUERIES / SUBQUERIES (2 SUBQUERIES)
-- =========================================================
-- SUBQUERY 1 (Scalar Subquery): Available Components Valued Above Fleet Average
SELECT component_id, component_type, spec_label, estimated_value
FROM recovered_components
WHERE is_hazardous = 0
  AND stock_status = 'AVAILABLE'
  AND estimated_value > (
      SELECT AVG(estimated_value) FROM recovered_components WHERE is_hazardous = 0
  );

-- SUBQUERY 2 (Correlated Subquery): Technicians Whose Salvaged Value Exceeds 15,000 INR
SELECT t.tech_id, t.full_name, t.specialization,
       (SELECT COALESCE(SUM(rc.estimated_value), 0)
        FROM dismantled_items di
        JOIN recovered_components rc ON di.item_id = rc.item_id
        WHERE di.tech_id = t.tech_id) AS total_recovered_value
FROM technicians t
WHERE (
    SELECT COALESCE(SUM(rc.estimated_value), 0)
    FROM dismantled_items di
    JOIN recovered_components rc ON di.item_id = rc.item_id
    WHERE di.tech_id = t.tech_id
) > 15000;

-- =========================================================
-- 5. VIEWS (2 VIEWS)
-- =========================================================
CREATE OR REPLACE VIEW vw_available_components AS
SELECT rc.component_id, rc.component_type, rc.spec_label, rc.estimated_value,
       di.brand, di.device_category, di.serial_no, di.condition_grade,
       el.lot_code, cc.city AS origin_city
FROM recovered_components rc
JOIN dismantled_items di ON rc.item_id = di.item_id
JOIN ewaste_lots el ON di.lot_id = el.lot_id
JOIN collection_centers cc ON el.center_id = cc.center_id
WHERE rc.is_hazardous = 0 AND rc.stock_status = 'AVAILABLE';

CREATE OR REPLACE VIEW vw_lot_recovery_summary AS
SELECT el.lot_id, el.lot_code, cc.center_name, el.gross_weight_kg, el.lot_status,
       COUNT(DISTINCT di.item_id) AS devices_dismantled,
       COUNT(rc.component_id) AS total_parts_extracted,
       COALESCE(SUM(rc.estimated_value), 0.00) AS gross_salvage_value
FROM ewaste_lots el
JOIN collection_centers cc ON el.center_id = cc.center_id
LEFT JOIN dismantled_items di ON el.lot_id = di.lot_id
LEFT JOIN recovered_components rc ON di.item_id = rc.item_id
GROUP BY el.lot_id, el.lot_code, cc.center_name, el.gross_weight_kg, el.lot_status;

-- =========================================================
-- 6. MEANINGFUL REPORTS (3 REPORTS)
-- =========================================================
-- REPORT 1: Hazardous Waste Compliance & Containment Audit
SELECT rc.component_id, rc.component_type, rc.spec_label, rc.stock_status,
       di.serial_no AS source_serial, el.lot_code, cc.cpcb_license_no
FROM recovered_components rc
JOIN dismantled_items di ON rc.item_id = di.item_id
JOIN ewaste_lots el ON di.lot_id = el.lot_id
JOIN collection_centers cc ON el.center_id = cc.center_id
WHERE rc.is_hazardous = 1
ORDER BY rc.stock_status ASC;

-- REPORT 2: Lot Yield & Value-per-Kilogram Efficiency Report
SELECT lot_code, center_name, lot_status, gross_weight_kg,
       devices_dismantled, total_parts_extracted, gross_salvage_value,
       ROUND(gross_salvage_value / gross_weight_kg, 2) AS value_per_kg
FROM vw_lot_recovery_summary
ORDER BY value_per_kg DESC;

-- REPORT 3: Technician Dismantling Productivity & Realized Revenue Report
SELECT t.badge_no, t.full_name, t.specialization,
       COUNT(DISTINCT di.item_id) AS devices_processed,
       COUNT(rc.component_id) AS components_salvaged,
       COALESCE(SUM(ss.sale_price), 0.00) AS realized_sales_revenue
FROM technicians t
LEFT JOIN dismantled_items di ON t.tech_id = di.tech_id
LEFT JOIN recovered_components rc ON di.item_id = rc.item_id
LEFT JOIN salvage_sales ss ON rc.component_id = ss.component_id
GROUP BY t.tech_id, t.badge_no, t.full_name, t.specialization
ORDER BY realized_sales_revenue DESC;