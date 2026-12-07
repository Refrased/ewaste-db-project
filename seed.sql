USE ewaste_db;

INSERT INTO collection_centers (center_name, city, cpcb_license_no, contact_phone) VALUES
('Peenya Industrial Drop Hub', 'Bengaluru', 'CPCB-KA-2024-101', '9845010101'),
('Hinjewadi Tech Park Collector', 'Pune', 'CPCB-MH-2023-204', '9820020202'),
('Guindy Green E-Hub', 'Chennai', 'CPCB-TN-2024-309', '9840030303'),
('HITEC City Recovery Point', 'Hyderabad', 'CPCB-TS-2025-412', '9849040404');

INSERT INTO technicians (full_name, badge_no, specialization, hourly_rate) VALUES
('Prashanth Kumar', 'TECH-01', 'Enterprise Servers & GPUs', 550.00),
('Divya Menon', 'TECH-02', 'Laptops & Lithium Packs', 480.00),
('Suresh Gowda', 'TECH-03', 'Networking & PCB Salvage', 450.00);

INSERT INTO ewaste_lots (center_id, lot_code, received_date, gross_weight_kg, lot_status) VALUES
(1, 'LOT-BLR-001', '2026-11-20', 420.50, 'COMPLETED'),
(2, 'LOT-PUN-002', '2026-11-28', 310.00, 'IN_PROGRESS'),
(3, 'LOT-CHN-003', '2026-12-03', 185.75, 'IN_PROGRESS'),
(1, 'LOT-BLR-004', '2026-12-06', 260.00, 'RECEIVED');

INSERT INTO dismantled_items (lot_id, tech_id, device_category, brand, serial_no, condition_grade) VALUES
(1, 1, 'Workstation', 'Dell Precision', 'SN-DELL-8821', 'A'),
(1, 1, 'Rack Server', 'HPE ProLiant', 'SN-HPE-4410', 'B'),
(1, 2, 'Business Laptop', 'Lenovo ThinkPad', 'SN-LNV-9932', 'A'),
(2, 2, 'Ultrabook', 'HP EliteBook', 'SN-HP-7721', 'C'),
(2, 3, 'Core Switch', 'Cisco Catalyst', 'SN-CSC-5519', 'B'),
(3, 1, 'Graphics Node', 'ASUS ROG', 'SN-ASU-3304', 'A');

INSERT INTO recovered_components (item_id, component_type, spec_label, estimated_value, is_hazardous, stock_status) VALUES
(1, 'GPU', 'NVIDIA RTX A4000 16GB', 28000.00, 0, 'SOLD'),
(1, 'RAM', '64GB DDR4 ECC Kit', 6500.00, 0, 'SOLD'),
(2, 'PSU', '800W Platinum Redundant PSU', 4200.00, 0, 'AVAILABLE'),
(2, 'Storage', '1.92TB Enterprise SAS SSD', 9500.00, 0, 'AVAILABLE'),
(3, 'Battery', 'Swollen 6-Cell Li-Ion Pack', 0.00, 1, 'HAZMAT_DISPOSED'),
(3, 'Display', '14-inch FHD IPS Panel', 3800.00, 0, 'AVAILABLE'),
(4, 'Battery', 'Degraded 4-Cell Li-Po Cell', 0.00, 1, 'AVAILABLE'),
(5, 'Transceiver', '10G SFP+ Optical Module (x4)', 5400.00, 0, 'SOLD'),
(6, 'GPU', 'RTX 3080 10GB GDDR6X', 24500.00, 0, 'AVAILABLE');

INSERT INTO refurb_buyers (company_name, gstin, city, contact_email) VALUES
('SiliconRebuild India Pvt Ltd', '29AABCS1429B1Z5', 'Bengaluru', 'procurement@siliconrebuild.in'),
('Deccan Server Spares', '27AABCD8812K1Z1', 'Pune', 'orders@deccanspares.com'),
('Southern Circuit Refurbishers', '33AABCS9920M1Z8', 'Chennai', 'buy@southerncircuit.in');

INSERT INTO salvage_sales (component_id, buyer_id, sale_price, sale_date) VALUES
(1, 1, 29500.00, '2026-11-25'),
(2, 2, 6800.00, '2026-11-26'),
(8, 3, 5600.00, '2026-12-02');