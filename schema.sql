DROP DATABASE IF EXISTS ewaste_db;
CREATE DATABASE ewaste_db;
USE ewaste_db;

CREATE TABLE collection_centers (
    center_id INT AUTO_INCREMENT PRIMARY KEY,
    center_name VARCHAR(100) NOT NULL,
    city VARCHAR(60) NOT NULL,
    cpcb_license_no VARCHAR(40) NOT NULL UNIQUE,
    contact_phone VARCHAR(15) NOT NULL UNIQUE
);

CREATE TABLE technicians (
    tech_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    badge_no VARCHAR(20) NOT NULL UNIQUE,
    specialization VARCHAR(60) NOT NULL,
    hourly_rate DECIMAL(8, 2) NOT NULL CHECK (hourly_rate > 0)
);

CREATE TABLE ewaste_lots (
    lot_id INT AUTO_INCREMENT PRIMARY KEY,
    center_id INT NOT NULL,
    lot_code VARCHAR(30) NOT NULL UNIQUE,
    received_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    gross_weight_kg DECIMAL(8, 2) NOT NULL CHECK (gross_weight_kg > 0),
    lot_status VARCHAR(20) NOT NULL DEFAULT 'RECEIVED'
        CHECK (lot_status IN ('RECEIVED', 'IN_PROGRESS', 'COMPLETED')),
    CONSTRAINT fk_lot_center FOREIGN KEY (center_id)
        REFERENCES collection_centers(center_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE dismantled_items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    lot_id INT NOT NULL,
    tech_id INT NOT NULL,
    device_category VARCHAR(50) NOT NULL,
    brand VARCHAR(60) NOT NULL,
    serial_no VARCHAR(50) NOT NULL UNIQUE,
    condition_grade CHAR(1) NOT NULL DEFAULT 'B'
        CHECK (condition_grade IN ('A', 'B', 'C', 'D')),
    CONSTRAINT fk_item_lot FOREIGN KEY (lot_id)
        REFERENCES ewaste_lots(lot_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_item_tech FOREIGN KEY (tech_id)
        REFERENCES technicians(tech_id) ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE recovered_components (
    component_id INT AUTO_INCREMENT PRIMARY KEY,
    item_id INT NOT NULL,
    component_type VARCHAR(60) NOT NULL,
    spec_label VARCHAR(100) NOT NULL,
    estimated_value DECIMAL(10, 2) NOT NULL CHECK (estimated_value >= 0),
    is_hazardous TINYINT(1) NOT NULL DEFAULT 0 CHECK (is_hazardous IN (0, 1)),
    stock_status VARCHAR(20) NOT NULL DEFAULT 'AVAILABLE'
        CHECK (stock_status IN ('AVAILABLE', 'SOLD', 'HAZMAT_DISPOSED')),
    CONSTRAINT fk_comp_item FOREIGN KEY (item_id)
        REFERENCES dismantled_items(item_id) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE refurb_buyers (
    buyer_id INT AUTO_INCREMENT PRIMARY KEY,
    company_name VARCHAR(100) NOT NULL,
    gstin VARCHAR(20) NOT NULL UNIQUE,
    city VARCHAR(60) NOT NULL,
    contact_email VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE salvage_sales (
    sale_id INT AUTO_INCREMENT PRIMARY KEY,
    component_id INT NOT NULL UNIQUE,
    buyer_id INT NOT NULL,
    sale_price DECIMAL(10, 2) NOT NULL CHECK (sale_price > 0),
    sale_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    CONSTRAINT fk_sale_comp FOREIGN KEY (component_id)
        REFERENCES recovered_components(component_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_sale_buyer FOREIGN KEY (buyer_id)
        REFERENCES refurb_buyers(buyer_id) ON DELETE RESTRICT ON UPDATE CASCADE
);