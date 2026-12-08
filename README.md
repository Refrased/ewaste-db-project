# EcoSalvage DB - E-Waste Dismantling & Component Recovery System

5th Semester B.Tech CSE DBMS Mini Project | S-VYASA (Section CSE-5-F)
Built with Python (Flask) and MySQL (3NF).

## Team Members
- Ansari Abdullah
- Aditya K
- Ayush Kumar

## Database Objects
- Tables (7): collection_centers, technicians, ewaste_lots, dismantled_items, recovered_components, refurb_buyers, salvage_sales
- Views (2): vw_available_components, vw_lot_recovery_summary

## Setup & Run
1. pip install -r requirements.txt
2. Get-Content schema.sql | mysql -u root -p
3. Get-Content seed.sql | mysql -u root -p
4. Get-Content queries.sql | mysql -u root -p
5. Configure MySQL password in db.py and run: python app.py
