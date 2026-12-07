from flask import Flask, render_template, request, redirect, url_for, flash
from db import get_connection
import mysql.connector

app = Flask(__name__)
app.secret_key = "ewaste_db_secret"

@app.route("/")
def index():
    conn = get_connection()
    cur = conn.cursor(dictionary=True)

    cur.execute("SELECT * FROM collection_centers ORDER BY center_name")
    centers = cur.fetchall()

    cur.execute("SELECT * FROM technicians ORDER BY full_name")
    technicians = cur.fetchall()

    cur.execute("SELECT * FROM refurb_buyers ORDER BY company_name")
    buyers = cur.fetchall()

    cur.execute("SELECT * FROM vw_lot_recovery_summary ORDER BY lot_id DESC")
    lots = cur.fetchall()

    cur.execute("SELECT * FROM vw_available_components ORDER BY estimated_value DESC")
    available_components = cur.fetchall()

    cur.execute("""
        SELECT ss.sale_id, rb.company_name AS buyer, rc.component_type, rc.spec_label,
               el.lot_code, ss.sale_price, ss.sale_date
        FROM salvage_sales ss
        INNER JOIN refurb_buyers rb ON ss.buyer_id = rb.buyer_id
        INNER JOIN recovered_components rc ON ss.component_id = rc.component_id
        INNER JOIN dismantled_items di ON rc.item_id = di.item_id
        INNER JOIN ewaste_lots el ON di.lot_id = el.lot_id
        ORDER BY ss.sale_id DESC
    """)
    sales = cur.fetchall()

    cur.execute("""
        SELECT COUNT(*) AS part_count,
               COALESCE(SUM(estimated_value), 0) AS total_val,
               COALESCE(ROUND(AVG(estimated_value), 2), 0) AS avg_val,
               COALESCE(MAX(estimated_value), 0) AS max_val
        FROM recovered_components
        WHERE is_hazardous = 0
    """)
    kpis = cur.fetchone()

    cur.execute("""
        SELECT rc.component_id, rc.component_type, rc.spec_label, rc.stock_status,
               di.serial_no, el.lot_code, cc.cpcb_license_no
        FROM recovered_components rc
        JOIN dismantled_items di ON rc.item_id = di.item_id
        JOIN ewaste_lots el ON di.lot_id = el.lot_id
        JOIN collection_centers cc ON el.center_id = cc.center_id
        WHERE rc.is_hazardous = 1
        ORDER BY rc.stock_status ASC
    """)
    hazmat_report = cur.fetchall()

    cur.execute("""
        SELECT lot_code, center_name, lot_status, gross_weight_kg,
               devices_dismantled, gross_salvage_value,
               ROUND(gross_salvage_value / gross_weight_kg, 2) AS value_per_kg
        FROM vw_lot_recovery_summary
        ORDER BY value_per_kg DESC
    """)
    yield_report = cur.fetchall()

    cur.execute("""
        SELECT t.badge_no, t.full_name, t.specialization,
               COUNT(DISTINCT di.item_id) AS devices_processed,
               COUNT(rc.component_id) AS components_salvaged,
               COALESCE(SUM(ss.sale_price), 0.00) AS realized_revenue
        FROM technicians t
        LEFT JOIN dismantled_items di ON t.tech_id = di.tech_id
        LEFT JOIN recovered_components rc ON di.item_id = rc.item_id
        LEFT JOIN salvage_sales ss ON rc.component_id = ss.component_id
        GROUP BY t.tech_id, t.badge_no, t.full_name, t.specialization
        ORDER BY realized_revenue DESC
    """)
    tech_report = cur.fetchall()

    cur.close()
    conn.close()

    return render_template(
        "index.html",
        centers=centers,
        technicians=technicians,
        buyers=buyers,
        lots=lots,
        available_components=available_components,
        sales=sales,
        kpis=kpis,
        hazmat_report=hazmat_report,
        yield_report=yield_report,
        tech_report=tech_report,
    )

@app.route("/lots/add", methods=["POST"])
def add_lot():
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "INSERT INTO ewaste_lots (center_id, lot_code, gross_weight_kg) VALUES (%s, %s, %s)",
            (int(request.form["center_id"]), request.form["lot_code"], float(request.form["gross_weight_kg"])),
        )
        conn.commit()
        flash("E-waste lot registered.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Error: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

@app.route("/lots/status/<int:lot_id>", methods=["POST"])
def update_lot_status(lot_id):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "UPDATE ewaste_lots SET lot_status = %s WHERE lot_id = %s",
            (request.form["lot_status"], lot_id),
        )
        conn.commit()
        flash("Lot status updated.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Error: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

@app.route("/lots/delete/<int:lot_id>", methods=["POST"])
def delete_lot(lot_id):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute("DELETE FROM ewaste_lots WHERE lot_id = %s", (lot_id,))
        conn.commit()
        flash(f"Lot #{lot_id} deleted.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Cannot delete lot: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

@app.route("/dismantle", methods=["POST"])
def record_dismantle():
    conn = get_connection()
    cur = conn.cursor()
    is_haz = 1 if request.form.get("is_hazardous") else 0
    est_val = 0.0 if is_haz else float(request.form["estimated_value"])
    try:
        cur.execute(
            """INSERT INTO dismantled_items (lot_id, tech_id, device_category, brand, serial_no, condition_grade)
               VALUES (%s, %s, %s, %s, %s, %s)""",
            (
                int(request.form["lot_id"]),
                int(request.form["tech_id"]),
                request.form["device_category"],
                request.form["brand"],
                request.form["serial_no"],
                request.form["condition_grade"],
            ),
        )
        item_id = cur.lastrowid
        cur.execute(
            """INSERT INTO recovered_components (item_id, component_type, spec_label, estimated_value, is_hazardous)
               VALUES (%s, %s, %s, %s, %s)""",
            (item_id, request.form["component_type"], request.form["spec_label"], est_val, is_haz),
        )
        conn.commit()
        flash("Device dismantled and component logged.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Constraint error: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

@app.route("/sales/add", methods=["POST"])
def record_sale():
    conn = get_connection()
    cur = conn.cursor()
    comp_id = int(request.form["component_id"])
    try:
        cur.execute(
            "INSERT INTO salvage_sales (component_id, buyer_id, sale_price) VALUES (%s, %s, %s)",
            (comp_id, int(request.form["buyer_id"]), float(request.form["sale_price"])),
        )
        cur.execute(
            "UPDATE recovered_components SET stock_status = 'SOLD' WHERE component_id = %s",
            (comp_id,),
        )
        conn.commit()
        flash("Salvage sale recorded and inventory locked as SOLD.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Transaction failed: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

@app.route("/hazmat/dispose/<int:component_id>", methods=["POST"])
def dispose_hazmat(component_id):
    conn = get_connection()
    cur = conn.cursor()
    try:
        cur.execute(
            "UPDATE recovered_components SET stock_status = 'HAZMAT_DISPOSED' WHERE component_id = %s",
            (component_id,),
        )
        conn.commit()
        flash(f"Hazardous item #{component_id} marked as disposed.", "success")
    except mysql.connector.Error as err:
        conn.rollback()
        flash(f"Error: {err.msg}", "error")
    finally:
        cur.close()
        conn.close()
    return redirect(url_for("index"))

if __name__ == "__main__":
    app.run(debug=True, port=5000)