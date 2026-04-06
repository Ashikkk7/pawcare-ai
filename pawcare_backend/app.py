print(">>> ACTIVE app.py IS RUNNING <<<")

import math
import json as json_module
import base64
import google.generativeai as genai
from PIL import Image
import io
from contextlib import contextmanager

from flask import Flask, request, jsonify
from flask_cors import CORS
import psycopg2
from psycopg2 import pool as pg_pool
from psycopg2.extras import RealDictCursor
from werkzeug.security import generate_password_hash, check_password_hash
from datetime import datetime

import os
from dotenv import load_dotenv

# Load .env relative to this file
basedir = os.path.abspath(os.path.dirname(__file__))
load_dotenv(os.path.join(basedir, '.env'))

app = Flask(__name__)
CORS(app)
app.config['MAX_CONTENT_LENGTH'] = 50 * 1024 * 1024  # 50 MB max upload size

# ── Connection Pool ──────────────────────────────────────
# ThreadedConnectionPool safely handles concurrent requests.
# Each request gets its own connection, preventing transaction bleeding.
db_pool = pg_pool.ThreadedConnectionPool(
    minconn=1,
    maxconn=20,
    host=os.getenv("DB_HOST"),
    database=os.getenv("DB_NAME"),
    user=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD")
)


@contextmanager
def get_db():
    """Get a database connection from the pool.
    
    Usage:
        with get_db() as conn:
            with conn.cursor() as cur:
                cur.execute(...)
            conn.commit()
    
    The connection is automatically returned to the pool when done.
    On exception, the transaction is rolled back before returning.
    """
    conn = db_pool.getconn()
    try:
        yield conn
    except Exception:
        conn.rollback()
        raise
    finally:
        db_pool.putconn(conn)


# ── Startup: Auto-create tables ──────────────────────────
with get_db() as conn:
    with conn.cursor() as _cur:
        _cur.execute("""
            CREATE TABLE IF NOT EXISTS care_services (
                service_id  SERIAL PRIMARY KEY,
                pet_id      INTEGER REFERENCES pets(pet_id),
                user_id     INTEGER REFERENCES users(user_id),
                category    VARCHAR(20) NOT NULL,
                service_type VARCHAR(100) NOT NULL,
                scheduled_date DATE NOT NULL,
                notes       TEXT,
                status      VARCHAR(20) DEFAULT 'Scheduled',
                created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)
        # Add phone column to users table if it doesn't exist
        _cur.execute("""
            DO $$
            BEGIN
                IF NOT EXISTS (
                    SELECT 1 FROM information_schema.columns
                    WHERE table_name = 'users' AND column_name = 'phone'
                ) THEN
                    ALTER TABLE users ADD COLUMN phone VARCHAR(15);
                END IF;
            END $$;
        """)
    conn.commit()

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# HEALTH CHECK ROUTES
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/")
def home():
    return "HOME ROUTE WORKS"

@app.route("/ping")
def ping():
    return "PING ROUTE WORKS"

@app.route("/check_columns")
def check_columns():
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT column_name
                FROM information_schema.columns
                WHERE table_name = 'users'
            """)
            return jsonify([row[0] for row in cursor.fetchall()])

    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # USER ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_user", methods=["POST"])
def add_user():
    with get_db() as conn:
        data = request.json
        name = data["name"]
        email = data["email"]
        password = data["password"]
        phone = data.get("phone", None)

        with conn.cursor() as cursor:
            # Check if email already exists
            cursor.execute("SELECT user_id FROM users WHERE email = %s", (email,))
            if cursor.fetchone():
                return jsonify({"message": "Email already registered"}), 400

            hashed_password = generate_password_hash(password)

            cursor.execute(
                "INSERT INTO users (name, email, password, phone, status) VALUES (%s, %s, %s, %s, %s)",
                (name, email, hashed_password, phone, "Active")
            )
            conn.commit()

        return jsonify({"message": "User added successfully"})

@app.route("/update_user/<int:user_id>", methods=["PUT"])
def update_user(user_id):
    with get_db() as conn:
        data = request.json

        name = data["name"]
        password = data["password"]
        phone = data.get("phone", None)

        with conn.cursor() as cursor:
            if phone is not None:
                cursor.execute(
                    """
                    UPDATE users
                    SET name = %s,
                        password = %s,
                        phone = %s
                    WHERE user_id = %s
                    """,
                    (name, password, phone, user_id)
                )
            else:
                cursor.execute(
                    """
                    UPDATE users
                    SET name = %s,
                        password = %s
                    WHERE user_id = %s
                    """,
                    (name, password, user_id)
                )
            conn.commit()

        return jsonify({"message": "User updated successfully"})

@app.route("/deactivate_user/<int:user_id>", methods=["PUT"])
def deactivate_user(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                UPDATE users
                SET status = %s
                WHERE user_id = %s
                """,
                ("Inactive", user_id)
            )
            conn.commit()

        return jsonify({"message": "User deactivated successfully"})

@app.route("/set_user_role", methods=["PUT"])
def set_user_role():
    with get_db() as conn:
        data = request.json

        requester_id = data["requester_id"]
        target_user_id = data["target_user_id"]
        new_role = data["new_role"]

        with conn.cursor() as cursor:
            # Step 1: Check requester role
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (requester_id,)
            )
            requester_role = cursor.fetchone()[0]

            if requester_role != "owner":
                return jsonify({"message": "Access denied. Only owners can change roles."}), 403

            # Step 2: Update target user's role
            cursor.execute(
                """
                UPDATE users
                SET role = %s
                WHERE user_id = %s
                """,
                (new_role, target_user_id)
            )
            conn.commit()

        return jsonify({
            "message": "User role updated successfully",
            "user_id": target_user_id,
            "new_role": new_role
        })

@app.route("/login", methods=["POST"])
def login():
    with get_db() as conn:
        data = request.json
        email = data["email"]
        password = data["password"]

        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT user_id, name, email, password,
                       COALESCE(role, 'user'), phone
                FROM users
                WHERE email = %s AND status = 'Active'
                ORDER BY user_id DESC
                """,
                (email,)
            )

            users = cursor.fetchall()
    
        for user in users:
            stored_password = user[3]
        
            # Check if hashed password
            is_hashed = ":" in stored_password or stored_password.startswith("scrypt:") or stored_password.startswith("pbkdf2:")
        
            if is_hashed:
                match = check_password_hash(stored_password, password)
            else:
                # Fallback for legacy plain text passwords
                match = (stored_password == password)
            
            if match:
                return jsonify({
                    "message": "Login successful",
                    "user_id": user[0],
                    "name": user[1],
                    "email": user[2],
                    "role": user[4],
                    "phone": user[5]
                })

        return jsonify({"message": "Invalid email or password"}), 401

    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # PET ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_pet", methods=["POST"])
def add_pet():
    with get_db() as conn:
        data = request.json

        name = data["name"]
        age = data["age"]
        breed = data["breed"]
        size = data["size"]
        behavior = data["behavior"]
        user_id = data["user_id"]

        with conn.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO pets (name, age, breed, size, behavior, user_id)
                VALUES (%s, %s, %s, %s, %s, %s)
                """,
                (name, age, breed, size, behavior, user_id)
            )
            conn.commit()

        return jsonify({"message": "Pet profile created successfully"})

@app.route("/view_pets/<int:user_id>", methods=["GET"])
def view_pets(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT pet_id, name, age, breed, size, behavior FROM pets WHERE user_id = %s",
                (user_id,)
            )

            pets = cursor.fetchall()

        pet_list = []
        for pet in pets:
            pet_list.append({
                "pet_id": pet[0],
                "name": pet[1],
                "age": pet[2],
                "breed": pet[3],
                "size": pet[4],
                "behavior": pet[5]
            })

        return jsonify(pet_list)

@app.route("/update_pet/<int:pet_id>", methods=["PUT"])
def update_pet(pet_id):
    with get_db() as conn:
        data = request.json

        name = data["name"]
        age = data["age"]
        breed = data["breed"]
        size = data["size"]
        behavior = data["behavior"]

        with conn.cursor() as cursor:
            cursor.execute(
                """
                UPDATE pets
                SET name = %s,
                    age = %s,
                    breed = %s,
                    size = %s,
                    behavior = %s
                WHERE pet_id = %s
                """,
                (name, age, breed, size, behavior, pet_id)
            )
            conn.commit()

        return jsonify({"message": "Pet profile updated successfully"})

@app.route("/delete_pet/<int:pet_id>", methods=["DELETE"])
def delete_pet(pet_id):
    with get_db() as conn:
        try:
            with conn.cursor() as cursor:
                # Try to delete related records (tables may not exist)
                for table in ["care_services", "bookings"]:
                    try:
                        cursor.execute(f"DELETE FROM {table} WHERE pet_id = %s", (pet_id,))
                        conn.commit()
                    except Exception:
                        conn.rollback()

                cursor.execute("DELETE FROM pets WHERE pet_id = %s", (pet_id,))
                conn.commit()
            return jsonify({"message": "Pet deleted successfully"})
        except Exception as e:
            conn.rollback()
            return jsonify({"message": str(e)}), 500
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # BOOKING ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/book_daycare", methods=["POST"])
def book_daycare():
    with get_db() as conn:
        data = request.json

        pet_id = data["pet_id"]
        booking_date = data["booking_date"]
        duration = data["duration"]
        service_type = data["service_type"]

        with conn.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO bookings (pet_id, booking_date, duration, service_type, status)
                VALUES (%s, %s, %s, %s, %s)
                """,
                (pet_id, booking_date, duration, service_type, "Booked")
            )
            conn.commit()

        return jsonify({"message": "Daycare booking successful"})

@app.route("/view_bookings/<int:user_id>", methods=["GET"])
def view_bookings(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT 
                    b.booking_id,
                    p.name AS pet_name,
                    b.booking_date,
                    b.duration,
                    b.service_type,
                    b.status
                FROM bookings b
                JOIN pets p ON b.pet_id = p.pet_id
                WHERE p.user_id = %s
                ORDER BY b.booking_date DESC
                """,
                (user_id,)
            )

            bookings = cursor.fetchall()

        booking_list = []
        for booking in bookings:
            booking_list.append({
                "booking_id": booking[0],
                "pet_name": booking[1],
                "booking_date": str(booking[2]),
                "duration": booking[3],
                "service_type": booking[4],
                "status": booking[5]
            })

        return jsonify(booking_list)

@app.route("/cancel_booking/<int:booking_id>", methods=["PUT"])
def cancel_booking(booking_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                UPDATE bookings
                SET status = %s
                WHERE booking_id = %s
                """,
                ("Cancelled", booking_id)
            )
            conn.commit()

        return jsonify({"message": "Booking cancelled successfully"})

@app.route("/view_all_bookings/<int:user_id>", methods=["GET"])
def view_all_bookings(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # Step 1: Get role of requester
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()

            if not result:
                return jsonify({"message": "User not found"}), 404

            role = result[0]

            # Step 2: RBAC check (owner OR staff)
            if role not in ["owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            # Step 3: Fetch all bookings with pet and owner names
            cursor.execute("""
                SELECT 
                    b.booking_id, 
                    p.name AS pet_name, 
                    u.name AS owner_name,
                    b.booking_date, 
                    b.duration, 
                    b.service_type, 
                    b.status
                FROM bookings b
                JOIN pets p ON b.pet_id = p.pet_id
                JOIN users u ON p.user_id = u.user_id
                ORDER BY b.booking_date DESC
            """)
            bookings = cursor.fetchall()

        booking_list = []
        for b in bookings:
            booking_list.append({
                "booking_id": b[0],
                "pet_name": b[1],
                "owner_name": b[2],
                "booking_date": str(b[3]),
                "duration": b[4],
                "service_type": b[5],
                "status": b[6]
            })

        return jsonify(booking_list)

@app.route("/update_booking_status", methods=["PUT"])
def update_booking_status():
    with get_db() as conn:
        data = request.json
        booking_id = data["booking_id"]
        new_status = data["status"]
        user_id = data["user_id"] # requester_id

        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] not in ["staff", "owner"]:
                return jsonify({"message": "Access denied"}), 403

            cursor.execute(
                "UPDATE bookings SET status = %s WHERE booking_id = %s",
                (new_status, booking_id)
            )
            conn.commit()

        return jsonify({"message": "Booking status updated successfully"})


@app.route("/booking_stats/<int:user_id>", methods=["GET"])
def booking_stats(user_id):
    """Get admin stats for booking management dashboard (staff/owner only)"""
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC check
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            # Total bookings
            cursor.execute("SELECT COUNT(*) FROM bookings")
            total = cursor.fetchone()[0]

            # By status
            cursor.execute("""
                SELECT status, COUNT(*) FROM bookings
                GROUP BY status
            """)
            status_counts = {row[0]: row[1] for row in cursor.fetchall()}

            # Today's bookings
            cursor.execute("""
                SELECT COUNT(*) FROM bookings
                WHERE booking_date = CURRENT_DATE AND status != 'Cancelled'
            """)
            today = cursor.fetchone()[0]

            # By service type
            cursor.execute("""
                SELECT service_type, COUNT(*) FROM bookings
                GROUP BY service_type ORDER BY COUNT(*) DESC
            """)
            service_types = [{"service_type": row[0], "count": row[1]} for row in cursor.fetchall()]

            # By duration
            cursor.execute("""
                SELECT duration, COUNT(*) FROM bookings
                GROUP BY duration ORDER BY COUNT(*) DESC
            """)
            durations = [{"duration": row[0], "count": row[1]} for row in cursor.fetchall()]

            return jsonify({
                "total_bookings": total,
                "booked": status_counts.get("Booked", 0),
                "completed": status_counts.get("Completed", 0),
                "cancelled": status_counts.get("Cancelled", 0),
                "in_progress": status_counts.get("In Progress", 0),
                "today": today,
                "service_types": service_types,
                "durations": durations,
            })

@app.route("/staff_stats/<int:user_id>", methods=["GET"])
def staff_stats(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] not in ["staff", "owner"]:
                return jsonify({"message": "Access denied"}), 403

            # Active Bookings (Not Completed or Cancelled)
            cursor.execute("SELECT COUNT(*) FROM bookings WHERE status NOT IN ('Completed', 'Cancelled')")
            active_bookings = cursor.fetchone()[0]

            # Pets Today (Booked for current date)
            today = datetime.now().strftime('%Y-%m-%d')
            cursor.execute("SELECT COUNT(*) FROM bookings WHERE booking_date = %s AND status != 'Cancelled'", (today,))
            pets_today = cursor.fetchone()[0]

            # Pending Tasks (Simulated or count specific statuses like 'Booked' but not 'In Progress')
            cursor.execute("SELECT COUNT(*) FROM bookings WHERE status = 'Booked'")
            pending_tasks = cursor.fetchone()[0]

        return jsonify({
            "active_bookings": active_bookings,
            "pets_today": pets_today,
            "pending_tasks": pending_tasks
        })

@app.route("/view_all_pets/<int:user_id>", methods=["GET"])
def view_all_pets(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] not in ["staff", "owner"]:
                return jsonify({"message": "Access denied"}), 403

            cursor.execute("""
                SELECT p.pet_id, p.name, p.age, p.breed, p.size, p.behavior, u.name as owner_name, p.user_id
                FROM pets p
                JOIN users u ON p.user_id = u.user_id
            """)
            pets = cursor.fetchall()

        pet_list = []
        for pet in pets:
            pet_list.append({
                "pet_id": pet[0],
                "name": pet[1],
                "age": pet[2],
                "breed": pet[3],
                "size": pet[4],
                "behavior": pet[5],
                "owner_name": pet[6],
                "user_id": pet[7]
            })

        return jsonify(pet_list)

@app.route("/view_users/<int:user_id>", methods=["GET"])
def view_users(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check - Only Owner
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] != "owner":
                return jsonify({"message": "Access denied. Owners only."}), 403

            cursor.execute("SELECT user_id, name, email, COALESCE(role, 'user'), status FROM users ORDER BY user_id")
            users = cursor.fetchall()

        user_list = []
        for u in users:
            user_list.append({
                "user_id": u[0],
                "name": u[1],
                "email": u[2],
                "role": u[3],
                "status": u[4]
            })

        return jsonify(user_list)

# ──────────────────────────────────────────
# OWNER STATS
# ──────────────────────────────────────────

@app.route("/owner_stats/<int:user_id>", methods=["GET"])
def owner_stats(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check - Owner only
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] != "owner":
                return jsonify({"message": "Access denied. Owners only."}), 403

            # Total users
            cursor.execute("SELECT COUNT(*) FROM users WHERE status = 'Active'")
            total_users = cursor.fetchone()[0]

            # Total bookings
            cursor.execute("SELECT COUNT(*) FROM bookings")
            total_bookings = cursor.fetchone()[0]

            # Total revenue (from orders)
            cursor.execute("SELECT COALESCE(SUM(total_amount), 0) FROM orders")
            total_revenue = float(cursor.fetchone()[0])

            # Active pets
            cursor.execute("SELECT COUNT(*) FROM pets")
            active_pets = cursor.fetchone()[0]

            # Bookings today
            today = datetime.now().strftime('%Y-%m-%d')
            cursor.execute("SELECT COUNT(*) FROM bookings WHERE booking_date = %s AND status != 'Cancelled'", (today,))
            bookings_today = cursor.fetchone()[0]

            # Orders today
            cursor.execute("SELECT COUNT(*) FROM orders WHERE DATE(created_at) = %s", (today,))
            orders_today = cursor.fetchone()[0]

            # Revenue this month
            cursor.execute("SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE EXTRACT(MONTH FROM created_at) = %s AND EXTRACT(YEAR FROM created_at) = %s",
                           (datetime.now().month, datetime.now().year))
            revenue_this_month = float(cursor.fetchone()[0])

            # Total care services
            try:
                cursor.execute("SELECT COUNT(*) FROM care_services")
                total_care_services = cursor.fetchone()[0]
            except Exception:
                conn.rollback()
                total_care_services = 0

        return jsonify({
            "total_users": total_users,
            "total_bookings": total_bookings,
            "total_revenue": total_revenue,
            "active_pets": active_pets,
            "bookings_today": bookings_today,
            "orders_today": orders_today,
            "revenue_this_month": revenue_this_month,
            "total_care_services": total_care_services,
        })


# ──────────────────────────────────────────
# USER ORDER HISTORY
# ──────────────────────────────────────────

@app.route("/my_orders/<int:user_id>", methods=["GET"])
def my_orders(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute("""
                SELECT o.order_id, o.total_amount, o.status, o.created_at
                FROM orders o
                WHERE o.user_id = %s
                ORDER BY o.created_at DESC
            """, (user_id,))
            orders = cursor.fetchall()

        order_list = []
        for o in orders:
            with conn.cursor() as cursor:
                cursor.execute("""
                    SELECT m.name, oi.quantity, oi.price
                    FROM order_items oi
                    JOIN marketplace_items m ON oi.item_id = m.item_id
                    WHERE oi.order_id = %s
                """, (o[0],))
                items = []
                for item in cursor.fetchall():
                    items.append({
                        "name": item[0],
                        "quantity": item[1],
                        "price": float(item[2])
                    })

            order_list.append({
                "order_id": o[0],
                "total_amount": float(o[1]),
                "status": o[2],
                "created_at": str(o[3]),
                "items": items
            })

        return jsonify(order_list)


    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # MARKETPLACE ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_item", methods=["POST"])
def add_item():
    with get_db() as conn:
        data = request.json
        user_id = data["user_id"]

        with conn.cursor() as cursor:
            # Check if user is shopkeeper or owner
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["shopkeeper", "owner", "staff"]:
                return jsonify({"message": "Access denied. Only shopkeepers, owners, or staff can add items."}), 403

            cursor.execute(
                """
                INSERT INTO marketplace_items (name, description, price, image_url, category, stock, created_by)
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                RETURNING item_id
                """,
                (
                    data["name"],
                    data.get("description", ""),
                    data["price"],
                    data.get("image_url", ""),
                    data.get("category", "General"),
                    data.get("stock", 0),
                    user_id
                )
            )
            item_id = cursor.fetchone()[0]
            conn.commit()

        return jsonify({"message": "Item added successfully", "item_id": item_id})

@app.route("/view_items", methods=["GET"])
def view_items():
    with get_db() as conn:
        search = request.args.get("search", "")
        sort = request.args.get("sort", "newest")
        category = request.args.get("category", "")

        query = "SELECT item_id, name, description, price, image_url, category, stock, created_at FROM marketplace_items WHERE 1=1"
        params = []

        if search:
            query += " AND LOWER(name) LIKE %s"
            params.append(f"%{search.lower()}%")

        if category and category.lower() != "all":
            query += " AND LOWER(category) = %s"
            params.append(category.lower())

        # Sorting
        if sort == "price_low":
            query += " ORDER BY price ASC"
        elif sort == "price_high":
            query += " ORDER BY price DESC"
        elif sort == "az":
            query += " ORDER BY name ASC"
        elif sort == "za":
            query += " ORDER BY name DESC"
        else:
            query += " ORDER BY created_at DESC"

        with conn.cursor() as cursor:
            cursor.execute(query, params)
            items = cursor.fetchall()

        item_list = []
        for item in items:
            item_list.append({
                "item_id": item[0],
                "name": item[1],
                "description": item[2],
                "price": float(item[3]),
                "image_url": item[4],
                "category": item[5],
                "stock": item[6],
                "created_at": str(item[7])
            })

        return jsonify(item_list)

@app.route("/view_item/<int:item_id>", methods=["GET"])
def view_item(item_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT item_id, name, description, price, image_url, category, stock, created_at, created_by
                FROM marketplace_items
                WHERE item_id = %s
                """,
                (item_id,)
            )
            item = cursor.fetchone()

        if not item:
            return jsonify({"message": "Item not found"}), 404

        return jsonify({
            "item_id": item[0],
            "name": item[1],
            "description": item[2],
            "price": float(item[3]),
            "image_url": item[4],
            "category": item[5],
            "stock": item[6],
            "created_at": str(item[7]),
            "created_by": item[8]
        })

@app.route("/update_item/<int:item_id>", methods=["PUT"])
def update_item(item_id):
    with get_db() as conn:
        data = request.json
        user_id = data["user_id"]

        with conn.cursor() as cursor:
            # Check if user is shopkeeper or owner
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["shopkeeper", "owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            cursor.execute(
                """
                UPDATE marketplace_items
                SET name = %s, description = %s, price = %s,
                    image_url = %s, category = %s, stock = %s
                WHERE item_id = %s
                """,
                (
                    data["name"],
                    data.get("description", ""),
                    data["price"],
                    data.get("image_url", ""),
                    data.get("category", "General"),
                    data.get("stock", 0),
                    item_id
                )
            )
            conn.commit()

        return jsonify({"message": "Item updated successfully"})

@app.route("/delete_item/<int:item_id>", methods=["DELETE"])
def delete_item(item_id):
    with get_db() as conn:
        data = request.json
        user_id = data["user_id"]

        with conn.cursor() as cursor:
            # Check if user is shopkeeper or owner
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["shopkeeper", "owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            # Delete related cart items first
            cursor.execute("DELETE FROM cart_items WHERE item_id = %s", (item_id,))
            cursor.execute("DELETE FROM marketplace_items WHERE item_id = %s", (item_id,))
            conn.commit()

        return jsonify({"message": "Item deleted successfully"})

    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # CART ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_to_cart", methods=["POST"])
def add_to_cart():
    with get_db() as conn:
        data = request.json
        user_id = data["user_id"]
        item_id = data["item_id"]
        quantity = data.get("quantity", 1)

        with conn.cursor() as cursor:
            # Check available stock
            cursor.execute("SELECT stock, name FROM marketplace_items WHERE item_id = %s", (item_id,))
            item = cursor.fetchone()
            if not item:
                return jsonify({"message": "Item not found"}), 404
        
            if item[0] < quantity:
                return jsonify({"message": f"Insufficient stock for {item[1]}. Available: {item[0]}"}), 400

            # Check if item already in cart
            cursor.execute(
                "SELECT cart_item_id, quantity FROM cart_items WHERE user_id = %s AND item_id = %s",
                (user_id, item_id)
            )
            existing = cursor.fetchone()

            if existing:
                new_qty = existing[1] + quantity
                # Check stock again for total quantity
                if item[0] < new_qty:
                    return jsonify({"message": f"Cannot add more. Total in cart ({new_qty}) exceeds stock ({item[0]})"}), 400
                
                cursor.execute(
                    "UPDATE cart_items SET quantity = %s WHERE cart_item_id = %s",
                    (new_qty, existing[0])
                )
            else:
                cursor.execute(
                    "INSERT INTO cart_items (user_id, item_id, quantity) VALUES (%s, %s, %s)",
                    (user_id, item_id, quantity)
                )

            conn.commit()
        return jsonify({"message": "Item added to cart"})

@app.route("/view_cart/<int:user_id>", methods=["GET"])
def view_cart(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                SELECT c.cart_item_id, c.item_id, m.name, m.price, m.image_url, c.quantity, m.stock
                FROM cart_items c
                JOIN marketplace_items m ON c.item_id = m.item_id
                WHERE c.user_id = %s
                """,
                (user_id,)
            )
            items = cursor.fetchall()

        cart_list = []
        subtotal = 0.0
        for item in items:
            item_total = float(item[3]) * item[5]
            subtotal += item_total
            cart_list.append({
                "cart_item_id": item[0],
                "item_id": item[1],
                "name": item[2],
                "price": float(item[3]),
                "image_url": item[4],
                "quantity": item[5],
                "stock": item[6],
                "item_total": item_total
            })

        delivery_fee = 5.00 if subtotal > 0 else 0.00

        return jsonify({
            "items": cart_list,
            "subtotal": subtotal,
            "delivery_fee": delivery_fee,
            "total": subtotal + delivery_fee
        })

@app.route("/update_cart_item/<int:cart_item_id>", methods=["PUT"])
def update_cart_item(cart_item_id):
    with get_db() as conn:
        data = request.json
        quantity = data["quantity"]

        with conn.cursor() as cursor:
            if quantity <= 0:
                cursor.execute("DELETE FROM cart_items WHERE cart_item_id = %s", (cart_item_id,))
            else:
                # Check stock before updating
                cursor.execute("""
                    SELECT m.stock, m.name 
                    FROM marketplace_items m
                    JOIN cart_items c ON m.item_id = c.item_id
                    WHERE c.cart_item_id = %s
                """, (cart_item_id,))
                item = cursor.fetchone()
            
                if item and item[0] < quantity:
                    return jsonify({"message": f"Only {item[0]} units of {item[1]} available"}), 400
                
                cursor.execute(
                    "UPDATE cart_items SET quantity = %s WHERE cart_item_id = %s",
                    (quantity, cart_item_id)
                )

            conn.commit()
        return jsonify({"message": "Cart updated"})

@app.route("/remove_from_cart/<int:cart_item_id>", methods=["DELETE"])
def remove_from_cart(cart_item_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute("DELETE FROM cart_items WHERE cart_item_id = %s", (cart_item_id,))
            conn.commit()
        return jsonify({"message": "Item removed from cart"})

@app.route("/checkout/<int:user_id>", methods=["POST"])
def checkout(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # Get cart items and stock
            cursor.execute(
                """
                SELECT c.item_id, c.quantity, m.price, m.stock, m.name
                FROM cart_items c
                JOIN marketplace_items m ON c.item_id = m.item_id
                WHERE c.user_id = %s
                """,
                (user_id,)
            )
            cart_items = cursor.fetchall()

            if not cart_items:
                return jsonify({"message": "Cart is empty"}), 400

            # Critical Step: Verify stock for ALL items before processing any order
            for item in cart_items:
                item_id, qty, price, stock, name = item
                if stock < qty:
                    return jsonify({"message": f"Stock ran out for {name}. Available: {stock}"}), 400

            total = sum(float(item[2]) * item[1] for item in cart_items) + 5.00

            # Create order
            cursor.execute(
                "INSERT INTO orders (user_id, total_amount) VALUES (%s, %s) RETURNING order_id",
                (user_id, total)
            )
            order_id = cursor.fetchone()[0]

            # Add order items AND decrement stock
            for item in cart_items:
                item_id, qty, price, stock, name = item
                cursor.execute(
                    "INSERT INTO order_items (order_id, item_id, quantity, price) VALUES (%s, %s, %s, %s)",
                    (order_id, item_id, qty, float(price))
                )
                # Decrement stock
                cursor.execute(
                    "UPDATE marketplace_items SET stock = stock - %s WHERE item_id = %s",
                    (qty, item_id)
                )

            # Clear cart
            cursor.execute("DELETE FROM cart_items WHERE user_id = %s", (user_id,))
            conn.commit()

        return jsonify({
            "message": "Order placed successfully",
            "order_id": order_id,
            "total": total
        })


    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # CARE SERVICES ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/book_care_service", methods=["POST"])
def book_care_service():
    with get_db() as conn:
        data = request.json

        pet_id = data["pet_id"]
        user_id = data["user_id"]
        category = data["category"]           # 'Vaccination', 'Grooming', 'Training'
        service_type = data["service_type"]
        scheduled_date = data["scheduled_date"]
        notes = data.get("notes", "")

        with conn.cursor() as cursor:
            cursor.execute(
                """
                INSERT INTO care_services (pet_id, user_id, category, service_type, scheduled_date, notes, status)
                VALUES (%s, %s, %s, %s, %s, %s, %s)
                """,
                (pet_id, user_id, category, service_type, scheduled_date, notes, "Scheduled")
            )
            conn.commit()

        return jsonify({"message": "Care service booked successfully"})

@app.route("/view_care_services/<int:user_id>", methods=["GET"])
def view_care_services(user_id):
    with get_db() as conn:
        category = request.args.get("category", "")

        with conn.cursor() as cursor:
            query = """
                SELECT
                    cs.service_id,
                    p.name AS pet_name,
                    cs.category,
                    cs.service_type,
                    cs.scheduled_date,
                    cs.notes,
                    cs.status
                FROM care_services cs
                JOIN pets p ON cs.pet_id = p.pet_id
                WHERE cs.user_id = %s
            """
            params = [user_id]

            if category:
                query += " AND cs.category = %s"
                params.append(category)

            query += " ORDER BY cs.scheduled_date DESC"
            cursor.execute(query, params)
            services = cursor.fetchall()

        service_list = []
        for s in services:
            service_list.append({
                "service_id": s[0],
                "pet_name": s[1],
                "category": s[2],
                "service_type": s[3],
                "scheduled_date": str(s[4]),
                "notes": s[5],
                "status": s[6]
            })

        return jsonify(service_list)

@app.route("/view_all_care_services/<int:user_id>", methods=["GET"])
def view_all_care_services(user_id):
    with get_db() as conn:
        category = request.args.get("category", "")

        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            query = """
                SELECT
                    cs.service_id,
                    p.name AS pet_name,
                    u.name AS owner_name,
                    cs.category,
                    cs.service_type,
                    cs.scheduled_date,
                    cs.notes,
                    cs.status
                FROM care_services cs
                JOIN pets p ON cs.pet_id = p.pet_id
                JOIN users u ON cs.user_id = u.user_id
            """
            params = []

            if category:
                query += " WHERE cs.category = %s"
                params.append(category)

            query += " ORDER BY cs.scheduled_date DESC"
            cursor.execute(query, params)
            services = cursor.fetchall()

        service_list = []
        for s in services:
            service_list.append({
                "service_id": s[0],
                "pet_name": s[1],
                "owner_name": s[2],
                "category": s[3],
                "service_type": s[4],
                "scheduled_date": str(s[5]),
                "notes": s[6],
                "status": s[7]
            })

        return jsonify(service_list)

@app.route("/cancel_care_service/<int:service_id>", methods=["PUT"])
def cancel_care_service(service_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(
                """
                UPDATE care_services
                SET status = %s
                WHERE service_id = %s
                """,
                ("Cancelled", service_id)
            )
            conn.commit()

        return jsonify({"message": "Care service cancelled successfully"})


@app.route("/update_care_service_status/<int:service_id>", methods=["PUT"])
def update_care_service_status(service_id):
    """Staff/owner can update service status: Scheduled -> In Progress -> Completed / Cancelled"""
    data = request.json
    user_id = data.get("user_id")
    new_status = data.get("status")

    valid_statuses = ["Scheduled", "In Progress", "Completed", "Cancelled"]
    if new_status not in valid_statuses:
        return jsonify({"message": f"Invalid status. Must be one of: {valid_statuses}"}), 400

    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC check
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["owner", "staff"]:
                return jsonify({"message": "Access denied. Only staff/owner can update service status."}), 403

            cursor.execute(
                "UPDATE care_services SET status = %s WHERE service_id = %s",
                (new_status, service_id)
            )
            conn.commit()

        return jsonify({"message": f"Service status updated to '{new_status}'"})


@app.route("/care_service_stats/<int:user_id>", methods=["GET"])
def care_service_stats(user_id):
    """Get admin stats for care services dashboard (staff/owner only)"""
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC check
            cursor.execute(
                "SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s",
                (user_id,)
            )
            result = cursor.fetchone()
            if not result or result[0] not in ["owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            # Total bookings
            cursor.execute("SELECT COUNT(*) FROM care_services")
            total = cursor.fetchone()[0]

            # By status
            cursor.execute("""
                SELECT status, COUNT(*) FROM care_services
                GROUP BY status
            """)
            status_counts = {row[0]: row[1] for row in cursor.fetchall()}

            # By category
            cursor.execute("""
                SELECT category, COUNT(*) FROM care_services
                GROUP BY category ORDER BY COUNT(*) DESC
            """)
            category_counts = [{"category": row[0], "count": row[1]} for row in cursor.fetchall()]

            # Today's bookings
            cursor.execute("""
                SELECT COUNT(*) FROM care_services
                WHERE scheduled_date = CURRENT_DATE
            """)
            today = cursor.fetchone()[0]

            # Upcoming (scheduled, future dates)
            cursor.execute("""
                SELECT COUNT(*) FROM care_services
                WHERE status = 'Scheduled' AND scheduled_date >= CURRENT_DATE
            """)
            upcoming = cursor.fetchone()[0]

            return jsonify({
                "total_bookings": total,
                "scheduled": status_counts.get("Scheduled", 0),
                "in_progress": status_counts.get("In Progress", 0),
                "completed": status_counts.get("Completed", 0),
                "cancelled": status_counts.get("Cancelled", 0),
                "today": today,
                "upcoming": upcoming,
                "categories": category_counts,
            })


# ─── VACCINATION RECORDS (History Upload) ───

_VACCINATION_RECORDS_DDL = """
CREATE TABLE IF NOT EXISTS vaccination_records (
    record_id       SERIAL PRIMARY KEY,
    pet_id          INTEGER NOT NULL REFERENCES pets(pet_id) ON DELETE CASCADE,
    user_id         INTEGER NOT NULL REFERENCES users(user_id),
    vaccine_name    VARCHAR(200) NOT NULL,
    vaccination_date VARCHAR(50),
    vet_name        VARCHAR(200),
    notes           TEXT,
    image_data      TEXT,
    image_filename  VARCHAR(300),
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)
"""

def _ensure_vaccination_records_table():
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(_VACCINATION_RECORDS_DDL)
        conn.commit()


@app.route("/upload_vaccination_record", methods=["POST"])
def upload_vaccination_record():
    with get_db() as conn:
        try:
            _ensure_vaccination_records_table()
            data = request.json
            pet_id = data["pet_id"]
            user_id = data["user_id"]
            vaccine_name = data["vaccine_name"]
            vaccination_date = data.get("vaccination_date", "")
            vet_name = data.get("vet_name", "")
            notes = data.get("notes", "")
            image_data = data.get("image_data", "")
            image_filename = data.get("image_filename", "")

            with conn.cursor() as cursor:
                cursor.execute(
                    """INSERT INTO vaccination_records
                        (pet_id, user_id, vaccine_name, vaccination_date, vet_name, notes, image_data, image_filename)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s) RETURNING record_id""",
                    (pet_id, user_id, vaccine_name, vaccination_date, vet_name, notes, image_data, image_filename)
                )
                record_id = cursor.fetchone()[0]
                conn.commit()
            return jsonify({"message": "Vaccination record uploaded", "record_id": record_id})
        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


@app.route("/vaccination_records/<int:pet_id>", methods=["GET"])
def get_vaccination_records(pet_id):
    with get_db() as conn:
        try:
            _ensure_vaccination_records_table()
            with conn.cursor() as cursor:
                cursor.execute(
                    """SELECT record_id, pet_id, user_id, vaccine_name, vaccination_date,
                           vet_name, notes, image_filename, created_at,
                           CASE WHEN image_data IS NOT NULL AND image_data != '' THEN true ELSE false END as has_image
                    FROM vaccination_records WHERE pet_id = %s ORDER BY created_at DESC""", (pet_id,)
                )
                records = cursor.fetchall()
            result = []
            for r in records:
                result.append({
                    "record_id": r[0], "pet_id": r[1], "user_id": r[2],
                    "vaccine_name": r[3], "vaccination_date": r[4] or "",
                    "vet_name": r[5] or "", "notes": r[6] or "",
                    "image_filename": r[7] or "", "created_at": str(r[8]), "has_image": r[9],
                })
            return jsonify(result)
        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


@app.route("/vaccination_record_image/<int:record_id>", methods=["GET"])
def get_vaccination_record_image(record_id):
    with get_db() as conn:
        try:
            _ensure_vaccination_records_table()
            with conn.cursor() as cursor:
                cursor.execute(
                    "SELECT image_data, image_filename FROM vaccination_records WHERE record_id = %s", (record_id,)
                )
                row = cursor.fetchone()
            if not row or not row[0]:
                return jsonify({"error": "No image found"}), 404
            return jsonify({"image_data": row[0], "image_filename": row[1] or ""})
        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


@app.route("/delete_vaccination_record/<int:record_id>", methods=["DELETE"])
def delete_vaccination_record(record_id):
    with get_db() as conn:
        try:
            _ensure_vaccination_records_table()
            with conn.cursor() as cursor:
                cursor.execute("DELETE FROM vaccination_records WHERE record_id = %s", (record_id,))
                conn.commit()
            return jsonify({"message": "Vaccination record deleted"})
        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


@app.route("/all_vaccination_records/<int:user_id>", methods=["GET"])
def all_vaccination_records(user_id):
    with get_db() as conn:
        try:
            _ensure_vaccination_records_table()
            with conn.cursor() as cursor:
                cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
                role_row = cursor.fetchone()
                if not role_row or role_row[0] not in ["owner", "staff"]:
                    return jsonify({"message": "Access denied"}), 403
                cursor.execute(
                    """SELECT vr.record_id, vr.pet_id, p.name as pet_name, u.name as owner_name,
                           vr.vaccine_name, vr.vaccination_date, vr.vet_name, vr.notes,
                           vr.image_filename, vr.created_at,
                           CASE WHEN vr.image_data IS NOT NULL AND vr.image_data != '' THEN true ELSE false END as has_image
                    FROM vaccination_records vr
                    JOIN pets p ON vr.pet_id = p.pet_id
                    JOIN users u ON vr.user_id = u.user_id
                    ORDER BY vr.created_at DESC"""
                )
                records = cursor.fetchall()
            result = []
            for r in records:
                result.append({
                    "record_id": r[0], "pet_id": r[1], "pet_name": r[2], "owner_name": r[3],
                    "vaccine_name": r[4], "vaccination_date": r[5] or "", "vet_name": r[6] or "",
                    "notes": r[7] or "", "image_filename": r[8] or "",
                    "created_at": str(r[9]), "has_image": r[10],
                })
            return jsonify(result)
        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500



    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    # SHOPKEEPER ROUTES
    # â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/shopkeeper_stats/<int:user_id>", methods=["GET"])
def shopkeeper_stats(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] not in ["shopkeeper", "owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            # Total items & stock
            cursor.execute("SELECT COUNT(*), COALESCE(SUM(stock), 0) FROM marketplace_items")
            row = cursor.fetchone()
            total_items = row[0]
            total_stock = row[1]

            # Low stock items (stock <= 5)
            cursor.execute("SELECT COUNT(*) FROM marketplace_items WHERE stock <= 5")
            low_stock_count = cursor.fetchone()[0]

            # Total orders & revenue
            cursor.execute("SELECT COUNT(*), COALESCE(SUM(total_amount), 0) FROM orders")
            order_row = cursor.fetchone()
            total_orders = order_row[0]
            total_revenue = float(order_row[1])

            # Orders today
            today = datetime.now().strftime('%Y-%m-%d')
            cursor.execute("SELECT COUNT(*) FROM orders WHERE DATE(created_at) = %s", (today,))
            orders_today = cursor.fetchone()[0]

            # Top-selling items (by quantity sold)
            cursor.execute("""
                SELECT m.name, SUM(oi.quantity) as total_sold, m.price
                FROM order_items oi
                JOIN marketplace_items m ON oi.item_id = m.item_id
                GROUP BY m.name, m.price
                ORDER BY total_sold DESC
                LIMIT 5
            """)
            top_items = []
            for t in cursor.fetchall():
                top_items.append({
                    "name": t[0],
                    "total_sold": int(t[1]),
                    "price": float(t[2])
                })

            # Category distribution
            cursor.execute("""
                SELECT COALESCE(category, 'General'), COUNT(*), COALESCE(SUM(stock), 0)
                FROM marketplace_items
                GROUP BY category
                ORDER BY COUNT(*) DESC
            """)
            categories = []
            for c in cursor.fetchall():
                categories.append({
                    "category": c[0],
                    "item_count": c[1],
                    "total_stock": int(c[2])
                })

            # Low stock items list
            cursor.execute("""
                SELECT item_id, name, stock, category
                FROM marketplace_items
                WHERE stock <= 5
                ORDER BY stock ASC
                LIMIT 10
            """)
            low_stock_items = []
            for ls in cursor.fetchall():
                low_stock_items.append({
                    "item_id": ls[0],
                    "name": ls[1],
                    "stock": ls[2],
                    "category": ls[3]
                })

        return jsonify({
            "total_items": total_items,
            "total_stock": int(total_stock),
            "low_stock_count": low_stock_count,
            "total_orders": total_orders,
            "total_revenue": total_revenue,
            "orders_today": orders_today,
            "top_items": top_items,
            "categories": categories,
            "low_stock_items": low_stock_items
        })

@app.route("/view_orders/<int:user_id>", methods=["GET"])
def view_orders(user_id):
    with get_db() as conn:
        with conn.cursor() as cursor:
            # RBAC Check
            cursor.execute("SELECT COALESCE(role, 'user') FROM users WHERE user_id = %s", (user_id,))
            role = cursor.fetchone()
            if not role or role[0] not in ["shopkeeper", "owner", "staff"]:
                return jsonify({"message": "Access denied"}), 403

            cursor.execute("""
                SELECT o.order_id, u.name AS customer_name, o.total_amount,
                       o.status, o.created_at
                FROM orders o
                JOIN users u ON o.user_id = u.user_id
                ORDER BY o.created_at DESC
            """)
            orders = cursor.fetchall()

        order_list = []
        for o in orders:
            # Get order items
            with conn.cursor() as cursor:
                cursor.execute("""
                    SELECT m.name, oi.quantity, oi.price
                    FROM order_items oi
                    JOIN marketplace_items m ON oi.item_id = m.item_id
                    WHERE oi.order_id = %s
                """, (o[0],))
                items = []
                for item in cursor.fetchall():
                    items.append({
                        "name": item[0],
                        "quantity": item[1],
                        "price": float(item[2])
                    })

            order_list.append({
                "order_id": o[0],
                "customer_name": o[1],
                "total_amount": float(o[2]),
                "status": o[3],
                "created_at": str(o[4]),
                "items": items
            })

        return jsonify(order_list)

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# SMART RECOMMENDATIONS
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

def _haversine_km(lat1, lon1, lat2, lon2):
    """Calculate the great-circle distance between two points on Earth (km)."""
    R = 6371.0
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (math.sin(dlat / 2) ** 2 +
         math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) *
         math.sin(dlon / 2) ** 2)
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def _score_daycare_for_pet(center, pet):
    """Score a daycare center for a specific pet. Returns (score, reasons).
    Behavior is the primary scoring factor so different pets get different rankings."""
    score = 0
    reasons = []
    name = pet.get("name", "Your pet")
    age = pet.get("age", 0) or 0
    size = (pet.get("size") or "medium").lower().strip()
    breed = (pet.get("breed") or "").lower().strip()
    behavior = (pet.get("behavior") or "").lower().strip()

    # -- Size compatibility (hard filter) --
    if size in ["small", "tiny", "mini", "xs"]:
        if not center["accepts_small"]:
            return -1, []
        score += 10
        reasons.append("Accepts small breeds")
        if center["has_climate_control"]:
            score += 5
            reasons.append("Climate-controlled indoor space ideal for small pets")
    elif size in ["large", "xl", "extra large", "big"]:
        if not center["accepts_large"]:
            return -1, []
        score += 10
        reasons.append("Accommodates large breeds")
        if center["has_outdoor_space"]:
            score += 8
            reasons.append("Spacious outdoor areas for large dogs")
    else:
        if not center["accepts_medium"]:
            return -1, []
        score += 8
        reasons.append("Suitable for medium-sized pets")

    # -- Behavior matching (HEAVY weight - primary differentiator) --
    is_anxious = any(w in behavior for w in ["anxious", "nervous", "shy", "scared", "fearful", "timid"])
    is_aggressive = any(w in behavior for w in ["aggressive", "aggresive", "agressive", "reactive", "dominant", "territorial", "snappy"])
    is_energetic = any(w in behavior for w in ["energetic", "hyper", "active", "playful", "bouncy", "rowdy"])
    is_calm = any(w in behavior for w in ["calm", "gentle", "friendly", "social", "relaxed", "lazy", "quiet"])

    if is_anxious:
        if center["handles_anxious"]:
            score += 35
            reasons.insert(0, f"Specializes in anxious/nervous pets like {name}")
            if center["has_climate_control"]:
                score += 8
                reasons.append("Quiet climate-controlled environment reduces stress")
        else:
            return -1, []  # Hard exclude

    elif is_aggressive:
        if center["handles_aggressive"]:
            score += 40
            reasons.insert(0, "Equipped for reactive/aggressive behavior with supervised care")
            if center["has_vet_onsite"]:
                score += 8
                reasons.append("On-site vet for safety during behavioral episodes")
        else:
            return -1, []  # Hard exclude

    elif is_energetic:
        if center["handles_energetic"]:
            score += 30
            reasons.insert(0, f"Great outlets for {name}'s high energy")
            if center["has_outdoor_space"]:
                score += 12
                reasons.append("Outdoor play areas perfect for energetic dogs")
            if center["has_training"]:
                score += 6
                reasons.append("Training sessions to channel energy")
        else:
            score -= 20  # Soft penalty
            reasons.append("Limited activity options for energetic pets")

    elif is_calm:
        score += 15
        reasons.insert(0, f"{name}'s friendly/calm nature fits well here")
        if center["handles_anxious"]:
            score += 10
            reasons.append("Relaxed atmosphere matches calm temperament")
        if not center["handles_energetic"]:
            score += 8  # Quieter centers are better for calm pets
            reasons.append("Quiet environment ideal for gentle pets")
        if center["has_grooming"]:
            score += 6
            reasons.append("Grooming services perfect for well-behaved pets")
        if center["has_climate_control"]:
            score += 5
            reasons.append("Climate-controlled comfort for relaxed pets")
        if not center["handles_aggressive"]:
            score += 5  # Centers without aggressive dogs = calmer for gentle pets

    else:
        score += 5

    # -- Age suitability --
    if age <= 2:
        if center["accepts_puppies"]:
            score += 12
            reasons.append(f"Puppy-friendly environment for young {name}")
            if center["has_training"]:
                score += 8
                reasons.append("On-site training for puppy socialization")
        else:
            score -= 15
    elif age >= 8:
        if center["accepts_senior"]:
            score += 12
            reasons.append(f"Senior-friendly care for {name} at age {age}")
            if center["has_vet_onsite"]:
                score += 10
                reasons.append("On-site vet for senior health monitoring")
        else:
            score -= 15
    else:
        score += 3

    # -- Breed bonuses --
    long_hair = ["golden", "retriever", "husky", "collie", "shepherd", "samoyed", "pomeranian", "shih tzu"]
    flat_face = ["bulldog", "pug", "boxer", "boston terrier", "pekingese", "french bulldog"]
    if any(k in breed for k in long_hair) and center["has_grooming"]:
        score += 8
        reasons.append("On-site grooming for coat maintenance")
    if any(k in breed for k in flat_face) and center["has_climate_control"]:
        score += 12
        reasons.append("Climate control essential for brachycephalic breeds")

    # -- Bonus features (small) --
    if center["has_webcam"]:
        score += 2
        reasons.append("Live webcam monitoring")
    if center["has_vet_onsite"]:
        score += 3
    if center["has_grooming"]:
        score += 2
    if center["has_training"]:
        score += 2

    # -- Rating bonus --
    rating = float(center.get("rating", 4.0) or 4.0)
    score += int(rating * 2)

    return score, reasons


def _generate_care_tips(pet):
    """Generate care service tips based on pet characteristics."""
    tips = []
    name = pet.get("name", "Your pet")
    age = pet.get("age", 0) or 0
    behavior = (pet.get("behavior") or "").lower().strip()

    if age <= 2:
        tips.append({"title": "Core Puppy Vaccinations", "description": f"Ensure {name} has Distemper, Parvovirus, and Bordetella vaccines before daycare.", "category": "Vaccination", "priority": "High"})
        tips.append({"title": "Basic Obedience Training", "description": f"Start {name} with basic commands to prepare for group daycare.", "category": "Training", "priority": "High"})
    elif age >= 8:
        tips.append({"title": "Senior Health Booster Vaccines", "description": f"Annual Rabies and Leptospirosis boosters are essential for {name}.", "category": "Vaccination", "priority": "High"})
        tips.append({"title": "Gentle Grooming Session", "description": f"A stress-free grooming session tailored for {name}'s comfort.", "category": "Grooming", "priority": "Medium"})
    else:
        tips.append({"title": "Annual Rabies Vaccine", "description": f"Keep {name}'s Rabies vaccination current for daycare.", "category": "Vaccination", "priority": "Medium"})

    if any(w in behavior for w in ["anxious", "nervous", "shy", "scared", "fearful"]):
        tips.append({"title": "Confidence Building Program", "description": f"Professional desensitization training to help {name} feel safe in social settings.", "category": "Training", "priority": "High"})
        tips.append({"title": "Calming Grooming Session", "description": f"Gentle, low-stress grooming with calming techniques for {name}.", "category": "Grooming", "priority": "Medium"})
    elif any(w in behavior for w in ["aggressive", "reactive", "dominant"]):
        tips.append({"title": "Behavioral Modification Therapy", "description": f"One-on-one sessions with a certified behaviorist to manage {name}'s reactivity.", "category": "Training", "priority": "High"})
        tips.append({"title": "Impulse Control Training", "description": f"Structured exercises to build {name}'s self-control around other animals.", "category": "Training", "priority": "High"})
    elif any(w in behavior for w in ["energetic", "active", "playful", "hyper"]):
        tips.append({"title": "Agility Training", "description": f"Channel {name}'s energy through fun obstacle courses and structured exercises.", "category": "Training", "priority": "Medium"})
        tips.append({"title": "Active Play Grooming", "description": f"Post-exercise grooming to keep {name} clean after outdoor play sessions.", "category": "Grooming", "priority": "Low"})
    elif any(w in behavior for w in ["calm", "gentle", "lazy", "quiet"]):
        tips.append({"title": "Enrichment Activities", "description": f"Mental stimulation puzzles and gentle activities tailored for {name}'s relaxed personality.", "category": "Training", "priority": "Low"})

    if age >= 3:
        tips.append({"title": "Professional Teeth Cleaning", "description": f"Dental care during daycare keeps {name} healthy.", "category": "Grooming", "priority": "Low"})

    tips.append({"title": "Canine Influenza Vaccine", "description": "Recommended for all dogs in group daycare settings.", "category": "Vaccination", "priority": "Medium"})
    return tips


_KERALA_DISTRICTS = [
    "Thiruvananthapuram", "Kollam", "Pathanamthitta", "Alappuzha",
    "Kottayam", "Idukki", "Ernakulam", "Thrissur",
    "Palakkad", "Malappuram", "Kozhikode", "Wayanad",
    "Kannur", "Kasaragod"
]

_DAYCARE_DDL = """
CREATE TABLE IF NOT EXISTS daycare_centers (
    center_id       SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    location        VARCHAR(300),
    district        VARCHAR(100),
    description     TEXT,
    rating          DECIMAL(2,1) DEFAULT 4.0,
    price_per_day   DECIMAL(10,2),
    image_url       TEXT,
    phone           VARCHAR(20),
    accepts_small   BOOLEAN DEFAULT true,
    accepts_medium  BOOLEAN DEFAULT true,
    accepts_large   BOOLEAN DEFAULT true,
    has_climate_control  BOOLEAN DEFAULT false,
    has_outdoor_space    BOOLEAN DEFAULT false,
    has_training         BOOLEAN DEFAULT false,
    has_grooming         BOOLEAN DEFAULT false,
    has_vet_onsite       BOOLEAN DEFAULT false,
    has_webcam           BOOLEAN DEFAULT false,
    handles_anxious      BOOLEAN DEFAULT false,
    handles_aggressive   BOOLEAN DEFAULT false,
    handles_energetic    BOOLEAN DEFAULT true,
    accepts_puppies      BOOLEAN DEFAULT true,
    accepts_senior       BOOLEAN DEFAULT true,
    specializations      TEXT,
    created_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP
)
"""

_DAYCARE_SEED = """
INSERT INTO daycare_centers
  (name, location, district, description, rating, price_per_day,
   accepts_small, accepts_medium, accepts_large,
   has_climate_control, has_outdoor_space, has_training, has_grooming,
   has_vet_onsite, has_webcam,
   handles_anxious, handles_aggressive, handles_energetic,
   accepts_puppies, accepts_senior, specializations)
VALUES
  -- Thiruvananthapuram
  ('Happy Paws Daycare', 'Kowdiar, Thiruvananthapuram', 'Thiruvananthapuram',
   'Premium daycare with AC indoor play areas and certified trainers.',
   4.8, 800.00, true,true,true, true,true,true,true,true,true, true,false,true, true,true,
   'luxury,all-breeds,climate-controlled,training,grooming'),
  ('Tail Chasers Club', 'Technopark Road, Kazhakoottam', 'Thiruvananthapuram',
   'Budget-friendly daycare with large outdoor space. Great for active dogs.',
   4.3, 400.00, true,true,true, false,true,false,false,false,true, false,false,true, true,false,
   'budget,outdoor,webcam,energetic,community'),

  -- Kollam
  ('Little Woofs Pet Care', 'Chinnakada, Kollam', 'Kollam',
   'Family-run daycare with gentle care and grooming services for small breeds.',
   4.5, 500.00, true,true,false, true,false,false,true,false,true, true,false,false, true,true,
   'small-breeds,gentle-care,grooming,anxious-friendly'),
  ('Bark & Play Arena', 'Ashtamudi Road, Kollam', 'Kollam',
   'Spacious daycare with open grounds and behavioral training programs.',
   4.6, 600.00, true,true,true, false,true,true,false,true,false, true,true,true, true,true,
   'training,behavior-specialist,outdoor'),

  -- Pathanamthitta
  ('PetZone Plus', 'Main Road, Pathanamthitta', 'Pathanamthitta',
   'Specialized daycare with vet on-site and climate control for all breeds.',
   4.4, 450.00, true,true,true, true,false,false,true,true,false, true,false,false, true,true,
   'vet-onsite,climate-controlled,senior-friendly,grooming'),
  ('Green Trails Pet Hub', 'Ranni, Pathanamthitta', 'Pathanamthitta',
   'Nature-surrounded daycare with outdoor play areas and agility courses.',
   4.2, 350.00, false,true,true, false,true,true,false,false,false, false,false,true, true,false,
   'outdoor,agility,energetic,nature,large-breeds'),

  -- Alappuzha
  ('Snuggle Den Pet Care', 'YMCA Road, Alappuzha', 'Alappuzha',
   'Cozy daycare with calm indoor spaces ideal for anxious and sensitive pets.',
   4.7, 550.00, true,true,true, true,false,true,true,true,true, true,false,false, true,true,
   'anxiety-specialist,calm,grooming,vet-onsite,quiet'),
  ('Paw Prints Daycare', 'Beach Road, Alappuzha', 'Alappuzha',
   'Open-air daycare with wide grounds, webcam monitoring, and group play sessions.',
   4.3, 400.00, true,true,true, false,true,false,false,false,true, false,false,true, true,false,
   'outdoor,webcam,social,group-play'),

  -- Kottayam
  ('Furry Friends Hub', 'KK Road, Kottayam', 'Kottayam',
   'Well-equipped daycare with training programs and grooming salon.',
   4.6, 550.00, true,true,true, true,true,true,true,false,true, false,false,true, true,true,
   'training,grooming,all-breeds,climate-controlled'),
  ('Wag & Walk Pet Retreat', 'Kumarakom Road, Kottayam', 'Kottayam',
   'Serene pet retreat with one-on-one behavioral care in a peaceful setting.',
   4.8, 700.00, true,true,true, true,false,true,false,true,false, true,true,false, true,true,
   'behavior-specialist,anxiety,aggressive,one-on-one'),

  -- Idukki
  ('Pawfect Adventures', 'Munnar Town, Idukki', 'Idukki',
   'Daycare with cool climate, outdoor trails, and adventure activities for active dogs.',
   4.5, 500.00, false,true,true, false,true,true,false,false,false, false,false,true, true,false,
   'outdoor,adventure,energetic,large-breeds'),
  ('Gentle Touch Pet Home', 'Thekkady Road, Idukki', 'Idukki',
   'Quiet retreat with gentle care and senior-friendly facilities.',
   4.4, 450.00, true,true,true, true,false,false,true,true,true, true,false,false, false,true,
   'gentle,senior-care,vet-onsite,climate-controlled'),

  -- Ernakulam
  ('Urban Tails Premium', 'MG Road, Ernakulam', 'Ernakulam',
   'Premium urban daycare with AC play zones, certified trainers, and full veterinary support.',
   4.9, 900.00, true,true,true, true,true,true,true,true,true, true,true,true, true,true,
   'premium,urban,all-breeds,training,grooming,vet-onsite'),
  ('Sunshine Pet Care', 'Marine Drive, Ernakulam', 'Ernakulam',
   'Bright daycare with open-air play areas and webcam monitoring for pet parents.',
   4.5, 600.00, true,true,true, false,true,false,false,false,true, false,false,true, true,false,
   'outdoor,webcam,energetic,social'),
  ('BehaviorFirst K9 Center', 'InfoPark Road, Kakkanad', 'Ernakulam',
   'Behavior-specialized center with certified animal behaviorists for reactive dogs.',
   4.7, 750.00, true,true,true, true,false,true,false,true,false, true,true,false, true,true,
   'behavior-specialist,anxiety,aggressive,one-on-one,vet-onsite'),

  -- Thrissur
  ('Companion Care Daycare', 'Swaraj Round, Thrissur', 'Thrissur',
   'Spacious daycare with indoor/outdoor areas, training programs, and grooming.',
   4.6, 550.00, true,true,true, true,true,true,true,false,true, false,false,true, true,true,
   'all-breeds,training,grooming,outdoor'),
  ('Safe Spot Pet Haven', 'Guruvayoor Road, Thrissur', 'Thrissur',
   'Peaceful daycare with calm environment ideal for anxious and senior pets.',
   4.7, 500.00, true,true,true, true,false,false,true,true,true, true,false,false, true,true,
   'anxiety-friendly,senior-care,vet-onsite,gentle'),

  -- Palakkad
  ('Open Field Pet Zone', 'Coimbatore Road, Palakkad', 'Palakkad',
   'Spacious daycare with large play fields and structured training programs.',
   4.4, 450.00, true,true,true, false,true,true,false,false,false, false,false,true, true,false,
   'spacious,outdoor,training,energetic,large-breeds'),
  ('Comfort Paws Clinic & Care', 'Nelliyampathy Road, Palakkad', 'Palakkad',
   'Daycare with climate control, gentle handling, and vet care for sensitive pets.',
   4.5, 500.00, true,true,false, true,false,false,true,true,true, true,false,false, true,true,
   'climate-controlled,gentle,anxious-friendly,vet-onsite'),

  -- Malappuram
  ('FetchUp Pet Daycare', 'Jubilee Road, Malappuram', 'Malappuram',
   'Modern daycare with grooming, training, and webcam monitoring.',
   4.5, 500.00, true,true,true, true,true,true,true,false,true, false,false,true, true,true,
   'modern,grooming,training,webcam'),
  ('Wildrun Adventures', 'Nilambur Road, Malappuram', 'Malappuram',
   'Outdoor daycare with natural surroundings and adventure activities for energetic dogs.',
   4.3, 400.00, false,true,true, false,true,true,false,false,false, false,false,true, true,false,
   'nature,adventure,energetic,outdoor'),

  -- Kozhikode
  ('Royal Pets Grooming & Care', 'Beach Road, Kozhikode', 'Kozhikode',
   'Premium daycare with open grounds, climate control, and professional grooming.',
   4.7, 650.00, true,true,true, true,true,false,true,true,true, true,false,true, true,true,
   'premium,grooming,vet-onsite,all-breeds'),
  ('Second Home K9 Academy', 'Mavoor Road, Kozhikode', 'Kozhikode',
   'Training-focused daycare with certified trainers and behavioral modification programs.',
   4.6, 600.00, true,true,true, true,false,true,false,true,false, true,true,true, true,true,
   'training-academy,behavior-specialist,aggressive,anxiety,one-on-one'),

  -- Wayanad
  ('Trail Blazers Pet Camp', 'Kalpetta, Wayanad', 'Wayanad',
   'Eco-friendly daycare with vast outdoor spaces and adventure trails for active pets.',
   4.5, 500.00, false,true,true, false,true,true,false,false,false, false,false,true, true,false,
   'eco-friendly,adventure,energetic,outdoor'),
  ('Misty Mornings Pet Lodge', 'Vythiri, Wayanad', 'Wayanad',
   'Hill station daycare with calm atmosphere, gentle care, and senior-friendly amenities.',
   4.8, 650.00, true,true,true, true,false,false,true,true,true, true,false,false, false,true,
   'gentle,senior-care,vet-onsite,anxiety-friendly'),

  -- Kannur
  ('Doggo Den Daycare', 'Fort Road, Kannur', 'Kannur',
   'Spacious daycare with climate control, training programs, and all-breed care.',
   4.5, 550.00, true,true,true, true,true,true,true,false,true, false,false,true, true,true,
   'spacious,training,grooming,all-breeds'),
  ('Calm Canines Pet Studio', 'Thalassery, Kannur', 'Kannur',
   'Cozy daycare for gentle handling of anxious pets with one-on-one supervision.',
   4.6, 500.00, true,true,false, true,false,true,true,true,true, true,true,false, true,true,
   'anxiety-specialist,one-on-one,gentle,grooming'),

  -- Kasaragod
  ('Buddy Zone Daycare', 'Bekal Road, Kasaragod', 'Kasaragod',
   'Friendly daycare with open-air play areas, webcam, and group activities.',
   4.3, 400.00, true,true,true, false,true,false,false,false,true, false,false,true, true,false,
   'outdoor,webcam,social,group-play,budget'),
  ('Guardian Pet Services', 'Vidyanagar, Kasaragod', 'Kasaragod',
   'Premium center with behavioral specialists, vet care, and quiet zones for sensitive pets.',
   4.7, 650.00, true,true,true, true,false,true,true,true,false, true,true,false, true,true,
   'behavior-specialist,vet-onsite,anxiety,aggressive,premium')
"""

def _ensure_daycare_table():
    """Create daycare_centers table and seed if empty."""
    with get_db() as conn:
        with conn.cursor() as cursor:
            cursor.execute(_DAYCARE_DDL)
            conn.commit()

            # Add district column if missing (for existing tables)
            try:
                cursor.execute("""
                    ALTER TABLE daycare_centers ADD COLUMN IF NOT EXISTS
                    district VARCHAR(100)
                """)
                conn.commit()
            except Exception:
                conn.rollback()

            cursor.execute("SELECT COUNT(*) FROM daycare_centers")
            if cursor.fetchone()[0] == 0:
                cursor.execute(_DAYCARE_SEED)
                conn.commit()


def _fetch_centers(district=None):
    """Fetch daycare centers, optionally filtered by district."""
    with get_db() as conn:
        with conn.cursor() as cursor:
            if district:
                cursor.execute("""
                    SELECT center_id, name, location, description, rating, price_per_day,
                           image_url, phone,
                           accepts_small, accepts_medium, accepts_large,
                           has_climate_control, has_outdoor_space, has_training,
                           has_grooming, has_vet_onsite, has_webcam,
                           handles_anxious, handles_aggressive, handles_energetic,
                           accepts_puppies, accepts_senior, specializations,
                           district
                    FROM daycare_centers WHERE LOWER(district) = LOWER(%s) ORDER BY rating DESC
                """, (district,))
            else:
                cursor.execute("""
                    SELECT center_id, name, location, description, rating, price_per_day,
                           image_url, phone,
                           accepts_small, accepts_medium, accepts_large,
                           has_climate_control, has_outdoor_space, has_training,
                           has_grooming, has_vet_onsite, has_webcam,
                           handles_anxious, handles_aggressive, handles_energetic,
                           accepts_puppies, accepts_senior, specializations,
                           district
                    FROM daycare_centers ORDER BY rating DESC
                """)
            rows = cursor.fetchall()

    centers = []
    for c in rows:
        centers.append({
            "center_id": c[0], "name": c[1], "location": c[2],
            "description": c[3], "rating": float(c[4] or 4.0),
            "price_per_day": float(c[5] or 0), "image_url": c[6], "phone": c[7],
            "accepts_small": c[8], "accepts_medium": c[9], "accepts_large": c[10],
            "has_climate_control": c[11], "has_outdoor_space": c[12],
            "has_training": c[13], "has_grooming": c[14],
            "has_vet_onsite": c[15], "has_webcam": c[16],
            "handles_anxious": c[17], "handles_aggressive": c[18],
            "handles_energetic": c[19],
            "accepts_puppies": c[20], "accepts_senior": c[21],
            "specializations": c[22],
            "district": c[23],
        })
    return centers


@app.route("/kerala_districts", methods=["GET"])
def kerala_districts():
    """Return the list of Kerala districts."""
    return jsonify(_KERALA_DISTRICTS)


@app.route("/daycares_by_district", methods=["GET"])
def daycares_by_district():
    with get_db() as conn:
        """Get all daycares in a specific Kerala district."""
        try:
            district = request.args.get("district", "")
            if not district:
                return jsonify({"error": "district query parameter is required"}), 400

            _ensure_daycare_table()
            centers = _fetch_centers(district=district)

            result = []
            for c in centers:
                result.append({
                    "center_id": c["center_id"],
                    "name": c["name"],
                    "location": c["location"],
                    "district": c["district"],
                    "description": c["description"],
                    "rating": c["rating"],
                    "price_per_day": c["price_per_day"],
                    "specializations": c["specializations"],
                })
            return jsonify(result)

        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


@app.route("/recommendations/<int:user_id>", methods=["GET"])
def get_recommendations(user_id):
    with get_db() as conn:
        try:
            _ensure_daycare_table()

            # Optional district filter
            district = request.args.get("district", "")

            with conn.cursor() as cursor:
                cursor.execute(
                    "SELECT pet_id, name, age, breed, size, behavior FROM pets WHERE user_id = %s",
                    (user_id,)
                )
                pets = cursor.fetchall()

            if not pets:
                return jsonify([])

            centers = _fetch_centers(district=district if district else None)

            result = []
            for pet in pets:
                pet_data = {
                    "pet_id": pet[0], "name": pet[1], "age": pet[2],
                    "breed": pet[3], "size": pet[4], "behavior": pet[5]
                }
                # Collect raw scores first
                raw_scored = []
                for center in centers:
                    sc, reasons = _score_daycare_for_pet(center, pet_data)
                    if sc >= 0:
                        raw_scored.append((sc, center, reasons))

                # Normalize with better spread for visual variety
                if raw_scored:
                    max_score = max(s[0] for s in raw_scored)
                    min_score = min(s[0] for s in raw_scored)
                    score_range = max_score - min_score if max_score != min_score else 1

                    # Use pet_id as seed to ensure different pets get different tiebreaker orderings
                    import random
                    pet_rng = random.Random(pet_data.get("pet_id", 0))

                scored = []
                for sc, center, reasons in raw_scored:
                    if max_score > 0:
                        # Scale top scorer to 95-97, worst to 30-45, with spread in between
                        ratio = (sc - min_score) / score_range
                        # Use a power curve for better visual spread
                        spread_ratio = ratio ** 0.6  # Makes mid-range scores more spread out
                        normalized = spread_ratio * 55 + 35  # Range: 35 to 90
                        # Only the very top gets 90+
                        if ratio > 0.95:
                            normalized = 92 + (ratio - 0.95) * 100  # 92-97 for top scorers
                        # Add small pet-specific jitter for tiebreaking within same raw score
                        jitter = pet_rng.uniform(-2, 2)
                        match_pct = min(97, max(30, int(normalized + jitter)))
                    else:
                        match_pct = 50
                    scored.append({
                        "center": {
                            "center_id": center["center_id"],
                            "name": center["name"],
                            "location": center["location"],
                            "district": center["district"],
                            "description": center["description"],
                            "rating": center["rating"],
                            "price_per_day": center["price_per_day"],
                            "specializations": center["specializations"]
                        },
                        "match_score": match_pct,
                        "reasons": reasons[:5]
                    })

                scored.sort(key=lambda x: x["match_score"], reverse=True)
                care_tips = _generate_care_tips(pet_data)
                result.append({
                    "pet": pet_data,
                    "daycare_recommendations": scored[:15],
                    "care_tips": care_tips
                })

            return jsonify(result)

        except Exception as e:
            conn.rollback()
            return jsonify({"error": str(e)}), 500


# ──────────────────────────────────────────
# PET MOOD ANALYSIS (Gemini Vision)
# ──────────────────────────────────────────

_GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")
if _GEMINI_API_KEY and _GEMINI_API_KEY != "your_gemini_api_key_here":
    genai.configure(api_key=_GEMINI_API_KEY)

_MOOD_PROMPT = """You are a world-class veterinary behaviorist with 20+ years of experience reading animal body language. Your task is to analyze this pet photo and determine the pet's EXACT current emotional state.

CRITICAL ANALYSIS CHECKLIST — examine each carefully:

1. EARS:
   - Forward/perked = alert, curious, or excited
   - Pinned flat/back against head = scared, anxious, or sad
   - Relaxed to sides = calm/content
   - One forward one back = uncertain

2. EYES:
   - Soft, half-closed, squinting = relaxed or tired
   - Wide open showing whites (whale eye) = scared or anxious
   - Droopy, heavy-lidded with downward gaze = SAD or tired
   - Bright, wide, focused = excited, curious, or happy
   - Avoiding eye contact, looking away = sad, anxious, or uncomfortable

3. MOUTH & FACE:
   - Open mouth with tongue out, relaxed = happy
   - Lips pulled back tightly = scared or anxious
   - Lip licking, yawning = stress signal (anxious or sad)
   - Closed mouth with tense jaw = tense, sad, or uncomfortable
   - Panting without exercise = anxious or stressed

4. TAIL:
   - High and wagging = happy or excited
   - Tucked between legs = scared or very sad
   - Low and still = sad, tired, or anxious
   - Stiff and raised = alert or aggressive
   - Relaxed mid-position = calm

5. BODY POSTURE:
   - Loose, wiggly body = happy or playful
   - Play bow (front down, rear up) = playful
   - Hunched, curled up tight, making self small = SAD, scared, or anxious
   - Lying flat with head on paws, low energy = SAD or tired
   - Stiff, rigid body = aggressive or scared
   - Relaxed sprawl = comfortable and relaxed
   - Turned away, avoiding interaction = sad or anxious
   - Cowering, trembling = scared

KEY MOOD DISTINCTIONS (very important):
- SAD vs RELAXED: Sad pets have droopy eyes, lowered head, tucked or low tail, hunched posture, and look withdrawn. Relaxed pets have soft eyes, loose body, and appear content.
- SAD vs TIRED: Sad pets look withdrawn and emotionally distressed. Tired pets look sleepy but not distressed.
- ANXIOUS vs CURIOUS: Anxious pets show stress signals (panting, lip licking, whale eye). Curious pets are alert and engaged without stress signs.
- SCARED vs ANXIOUS: Scared is acute fear (cowering, trembling, tucked tail). Anxious is ongoing unease.

IMPORTANT: Do NOT default to "Relaxed" or "Happy". If the pet shows signs of distress, sadness, fear, or anxiety, you MUST report that accurately. Misidentifying a sad or anxious pet as relaxed is a serious error.

Respond ONLY with valid JSON (no markdown, no code blocks, no extra text):
{
  "mood": "one of: Happy, Relaxed, Anxious, Scared, Excited, Playful, Tired, Aggressive, Curious, Sad",
  "confidence": 85,
  "description": "2-3 sentence description of the pet's emotional state based on specific visual evidence you see",
  "body_language_cues": [
    "specific observation about ears, tail, eyes, posture, etc.",
    "another specific observation",
    "another specific observation"
  ],
  "tips": [
    "actionable care tip based on the detected mood",
    "another tip"
  ],
  "energy_level": "one of: Low, Medium, High",
  "comfort_level": "one of: Comfortable, Neutral, Uncomfortable"
}
"""


def _fallback_mood_analysis(img):
    """Fallback when Gemini API is unavailable — returns an honest error instead of fake analysis."""
    print("[MoodAnalysis] WARNING: All Gemini models failed. Returning fallback error.")
    return {
        "mood": "Unknown",
        "confidence": 0,
        "description": "The AI mood analysis service is temporarily unavailable. This could be due to API rate limits or connectivity issues. Please try again in a few moments.",
        "body_language_cues": [
            "AI analysis could not be performed at this time",
            "Please retry after a few seconds"
        ],
        "tips": [
            "Try again in 30 seconds — the service may be temporarily rate-limited",
            "Ensure the image clearly shows your pet's face and body",
            "A well-lit photo with the full body visible gives the best results"
        ],
        "energy_level": "Unknown",
        "comfort_level": "Unknown"
    }



@app.route("/analyze_pet_mood", methods=["POST"])
def analyze_pet_mood():
    """Analyze a pet's mood from an uploaded image using Gemini Vision."""
    try:
        if not _GEMINI_API_KEY or _GEMINI_API_KEY == "your_gemini_api_key_here":
            return jsonify({"error": "Gemini API key not configured. Add GEMINI_API_KEY to .env"}), 500

        if "image" not in request.files:
            return jsonify({"error": "No image file provided. Send as 'image' in multipart form."}), 400

        file = request.files["image"]
        if file.filename == "":
            return jsonify({"error": "Empty filename"}), 400

        # Read and validate the image
        img_bytes = file.read()
        try:
            img = Image.open(io.BytesIO(img_bytes))
            img.verify()  # Verify it's a valid image
        except Exception:
            return jsonify({"error": "Invalid image file"}), 400

        # Re-open after verify (verify() closes the stream)
        img = Image.open(io.BytesIO(img_bytes))

        # Resize if too large (keep under 4MB for API)
        max_size = 1024
        if img.width > max_size or img.height > max_size:
            img.thumbnail((max_size, max_size), Image.Resampling.LANCZOS)

        # Send to Gemini Vision with retry and model fallback
        _MODELS_TO_TRY = ["gemini-2.0-flash", "gemini-1.5-flash", "gemini-2.0-flash-lite"]
        response = None
        last_error = None
        is_quota_error = False

        for model_name in _MODELS_TO_TRY:
            for attempt in range(2):
                try:
                    print(f"[MoodAnalysis] Trying model: {model_name}, attempt {attempt + 1}")
                    model = genai.GenerativeModel(model_name)
                    response = model.generate_content([_MOOD_PROMPT, img])
                    print(f"[MoodAnalysis] Success with model: {model_name}")
                    break  # Success
                except Exception as e:
                    last_error = e
                    print(f"[MoodAnalysis] Failed {model_name}: {e}")
                    err_str = str(e).lower()
                    if "429" in err_str or "quota" in err_str or "resource" in err_str:
                        is_quota_error = True
                        import time
                        time.sleep(2)
                        continue
                    else:
                        break  # Non-retryable error, try next model
            if response is not None:
                break

        # If all models failed, return appropriate error
        if response is None:
            if is_quota_error:
                print("[MoodAnalysis] All models hit quota limit.")
                return jsonify({
                    "mood": "Unknown",
                    "confidence": 0,
                    "description": "Your Gemini API free tier quota has been exhausted for today. Please generate a new API key at aistudio.google.com/apikey or wait for the daily quota to reset.",
                    "body_language_cues": [
                        "API quota exceeded — this is not an image issue",
                        "Your photo looks good! The AI just needs a fresh API key"
                    ],
                    "tips": [
                        "Go to aistudio.google.com/apikey and create a new API key",
                        "Update the GEMINI_API_KEY in your .env file and restart the server",
                        "The free tier quota resets daily — you can also wait until tomorrow"
                    ],
                    "energy_level": "Unknown",
                    "comfort_level": "Unknown"
                })
            result = _fallback_mood_analysis(img)
            return jsonify(result)

        # Parse the response
        text = response.text.strip()
        # Remove markdown code blocks if present
        if text.startswith("```"):
            text = text.split("\n", 1)[-1]
            text = text.rsplit("```", 1)[0]
            text = text.strip()

        result = json_module.loads(text)

        # Ensure all expected fields
        result.setdefault("mood", "Unknown")
        result.setdefault("confidence", 50)
        result.setdefault("description", "Could not fully analyze the mood.")
        result.setdefault("body_language_cues", [])
        result.setdefault("tips", [])
        result.setdefault("energy_level", "Medium")
        result.setdefault("comfort_level", "Neutral")

        return jsonify(result)

    except json_module.JSONDecodeError:
        return jsonify({
            "mood": "Unknown",
            "confidence": 0,
            "description": "The AI could not analyze this image. Please try with a clearer pet photo.",
            "body_language_cues": [],
            "tips": ["Try uploading a clearer photo with the pet's full body visible."],
            "energy_level": "Medium",
            "comfort_level": "Neutral"
        })
    except Exception as e:
        # Last resort: try fallback analysis instead of returning error
        try:
            img_retry = Image.open(io.BytesIO(img_bytes))
            result = _fallback_mood_analysis(img_retry)
            return jsonify(result)
        except Exception:
            return jsonify({"error": f"Analysis failed: {str(e)}"}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)

