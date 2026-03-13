print(">>> ACTIVE app.py IS RUNNING <<<")

from flask import Flask, request, jsonify
from flask_cors import CORS
import psycopg2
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

# PostgreSQL connection
conn = psycopg2.connect(
    host=os.getenv("DB_HOST"),
    database=os.getenv("DB_NAME"),
    user=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD")
)

# Removed global cursor to prevent race conditions during concurrent requests.
# Each route now uses its own local cursor.

# Auto-create care_services table if missing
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
    data = request.json
    name = data["name"]
    email = data["email"]
    password = data["password"]

    with conn.cursor() as cursor:
        # Check if email already exists
        cursor.execute("SELECT user_id FROM users WHERE email = %s", (email,))
        if cursor.fetchone():
            return jsonify({"message": "Email already registered"}), 400

        hashed_password = generate_password_hash(password)

        cursor.execute(
            "INSERT INTO users (name, email, password, status) VALUES (%s, %s, %s, %s)",
            (name, email, hashed_password, "Active")
        )
        conn.commit()

    return jsonify({"message": "User added successfully"})

@app.route("/update_user/<int:user_id>", methods=["PUT"])
def update_user(user_id):
    data = request.json

    name = data["name"]
    password = data["password"]

    with conn.cursor() as cursor:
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
    data = request.json
    email = data["email"]
    password = data["password"]

    with conn.cursor() as cursor:
        cursor.execute(
            """
            SELECT user_id, name, email, password,
                   COALESCE(role, 'user')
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
                "role": user[4]
            })

    return jsonify({"message": "Invalid email or password"}), 401

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# PET ROUTES
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_pet", methods=["POST"])
def add_pet():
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

@app.route("/staff_stats/<int:user_id>", methods=["GET"])
def staff_stats(user_id):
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

# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# MARKETPLACE ROUTES
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/add_item", methods=["POST"])
def add_item():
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
    with conn.cursor() as cursor:
        cursor.execute("DELETE FROM cart_items WHERE cart_item_id = %s", (cart_item_id,))
        conn.commit()
    return jsonify({"message": "Item removed from cart"})

@app.route("/checkout/<int:user_id>", methods=["POST"])
def checkout(user_id):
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


# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
# SHOPKEEPER ROUTES
# â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@app.route("/shopkeeper_stats/<int:user_id>", methods=["GET"])
def shopkeeper_stats(user_id):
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

def _score_daycare_for_pet(center, pet):
    """Score a daycare center for a specific pet. Returns (score, reasons)."""
    score = 0
    reasons = []
    name = pet.get("name", "Your pet")
    age = pet.get("age", 0) or 0
    size = (pet.get("size") or "medium").lower().strip()
    breed = (pet.get("breed") or "").lower().strip()
    behavior = (pet.get("behavior") or "").lower().strip()

    # Size compatibility
    if size in ["small", "tiny", "mini", "xs"]:
        if not center["accepts_small"]:
            return -1, []
        score += 15
        reasons.append("Accepts small breeds")
        if center["has_climate_control"]:
            score += 5
            reasons.append("Climate-controlled indoor space ideal for small pets")
    elif size in ["large", "xl", "extra large", "big"]:
        if not center["accepts_large"]:
            return -1, []
        score += 15
        reasons.append("Accommodates large breeds")
        if center["has_outdoor_space"]:
            score += 10
            reasons.append("Spacious outdoor areas for large dogs")
    else:
        if not center["accepts_medium"]:
            return -1, []
        score += 10
        reasons.append("Suitable for medium-sized pets")

    # Age suitability
    if age <= 2:
        if center["accepts_puppies"]:
            score += 15
            reasons.append(f"Puppy-friendly environment for young {name}")
            if center["has_training"]:
                score += 10
                reasons.append("On-site training for puppy socialization")
        else:
            score -= 10
    elif age >= 8:
        if center["accepts_senior"]:
            score += 15
            reasons.append(f"Senior-friendly care for {name} at age {age}")
            if center["has_vet_onsite"]:
                score += 10
                reasons.append("On-site vet for senior health monitoring")
        else:
            score -= 10
    else:
        score += 5

    # Behavior matching
    if any(w in behavior for w in ["anxious", "nervous", "shy", "scared"]):
        if center["handles_anxious"]:
            score += 20
            reasons.append(f"Specializes in anxious pets like {name}")
        else:
            score -= 15
    elif any(w in behavior for w in ["aggressive", "reactive", "dominant"]):
        if center["handles_aggressive"]:
            score += 25
            reasons.append("Equipped for reactive behavior with supervised care")
        else:
            score -= 20
    elif any(w in behavior for w in ["energetic", "hyper", "active", "playful"]):
        if center["handles_energetic"]:
            score += 15
            reasons.append(f"Great outlets for {name}'s high energy")
            if center["has_outdoor_space"]:
                score += 10
                reasons.append("Outdoor play areas for energetic dogs")
        else:
            score -= 5
    elif any(w in behavior for w in ["calm", "gentle", "friendly", "social"]):
        score += 10
        reasons.append(f"{name}'s friendly nature fits well here")

    # Breed bonuses
    long_hair = ["golden", "retriever", "husky", "collie", "shepherd", "samoyed", "pomeranian"]
    flat_face = ["bulldog", "pug", "boxer", "boston terrier", "pekingese"]
    if any(k in breed for k in long_hair) and center["has_grooming"]:
        score += 10
        reasons.append("On-site grooming for coat maintenance")
    if any(k in breed for k in flat_face) and center["has_climate_control"]:
        score += 15
        reasons.append("Climate control essential for brachycephalic breeds")

    # Bonus features
    if center["has_webcam"]:
        score += 3
        reasons.append("Live webcam monitoring")
    if center["has_vet_onsite"]:
        score += 5
    if center["has_grooming"]:
        score += 3
    if center["has_training"]:
        score += 3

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

    if any(w in behavior for w in ["anxious", "nervous", "shy"]):
        tips.append({"title": "Behavior Modification", "description": f"Helps build {name}'s confidence in social settings.", "category": "Training", "priority": "High"})
    elif any(w in behavior for w in ["energetic", "active", "playful"]):
        tips.append({"title": "Agility Training", "description": f"Channel {name}'s energy through structured exercises.", "category": "Training", "priority": "Medium"})

    if age >= 3:
        tips.append({"title": "Professional Teeth Cleaning", "description": f"Dental care during daycare keeps {name} healthy.", "category": "Grooming", "priority": "Low"})

    tips.append({"title": "Canine Influenza Vaccine", "description": "Recommended for all dogs in group daycare settings.", "category": "Vaccination", "priority": "Medium"})
    return tips


@app.route("/recommendations/<int:user_id>", methods=["GET"])
def get_recommendations(user_id):
    try:
        with conn.cursor() as cursor:
            # Auto-create daycare_centers table if it doesn't exist
            cursor.execute("""
                CREATE TABLE IF NOT EXISTS daycare_centers (
                    center_id       SERIAL PRIMARY KEY,
                    name            VARCHAR(200) NOT NULL,
                    location        VARCHAR(300),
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
            """)
            conn.commit()

            # Seed if empty
            cursor.execute("SELECT COUNT(*) FROM daycare_centers")
            if cursor.fetchone()[0] == 0:
                cursor.execute("""
                    INSERT INTO daycare_centers (name, location, description, rating, price_per_day, accepts_small, accepts_medium, accepts_large, has_climate_control, has_outdoor_space, has_training, has_grooming, has_vet_onsite, has_webcam, handles_anxious, handles_aggressive, handles_energetic, accepts_puppies, accepts_senior, specializations) VALUES
                    ('PawParadise Premium Daycare', '123 Oak Street, Downtown', 'A luxury daycare with spacious indoor/outdoor areas, climate control, and certified trainers. Perfect for all breeds and sizes.', 4.8, 55.00, true, true, true, true, true, true, true, true, true, true, false, true, true, true, 'luxury,all-breeds,climate-controlled,outdoor-play,training,grooming'),
                    ('Tiny Paws Boutique Care', '45 Maple Avenue, Midtown', 'Specialized small-breed daycare with cozy indoor spaces, gentle handling, and a quiet atmosphere for sensitive pets.', 4.7, 40.00, true, true, false, true, false, false, true, false, true, true, false, false, true, true, 'small-breeds,gentle-care,quiet,anxious-friendly,senior-friendly'),
                    ('Active Tails Adventure Center', '789 Pine Road, Eastside', 'High-energy daycare with agility courses, hiking trails, and open fields. Ideal for active and energetic dogs.', 4.6, 45.00, false, true, true, false, true, true, false, false, false, false, false, true, true, false, 'energetic,agility,outdoor-adventure,training,large-breeds'),
                    ('Safe Haven Pet Retreat', '256 Elm Drive, Westside', 'Behavior-specialized daycare with certified animal behaviorists. One-on-one supervised care for pets with anxiety or reactivity.', 4.9, 65.00, true, true, true, true, false, true, false, true, true, true, true, true, true, true, 'behavior-specialist,anxiety,aggressive,one-on-one,vet-onsite'),
                    ('Sunny Meadows Daycare', '678 Birch Lane, Suburbs', 'A family-run daycare with large grassy play areas, webcam monitoring, and a friendly community vibe. Great value for money.', 4.4, 30.00, true, true, true, false, true, false, false, false, true, false, false, true, true, false, 'budget-friendly,outdoor,webcam,community,family-run'),
                    ('Golden Years Senior Pet Care', '90 Willow Court, Northside', 'Dedicated senior pet daycare with gentle activities, orthopedic beds, vet check-ins, and medication management.', 4.8, 50.00, true, true, true, true, false, false, true, true, true, true, false, false, false, true, 'senior-care,gentle,vet-onsite,medical,climate-controlled')
                """)
                conn.commit()

            cursor.execute(
                "SELECT pet_id, name, age, breed, size, behavior FROM pets WHERE user_id = %s",
                (user_id,)
            )
            pets = cursor.fetchall()

            if not pets:
                return jsonify([])

            cursor.execute("""
                SELECT center_id, name, location, description, rating, price_per_day,
                       image_url, phone,
                       accepts_small, accepts_medium, accepts_large,
                       has_climate_control, has_outdoor_space, has_training,
                       has_grooming, has_vet_onsite, has_webcam,
                       handles_anxious, handles_aggressive, handles_energetic,
                       accepts_puppies, accepts_senior, specializations
                FROM daycare_centers ORDER BY rating DESC
            """)
            centers_raw = cursor.fetchall()

        centers = []
        for c in centers_raw:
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
                "specializations": c[22]
            })

        result = []
        for pet in pets:
            pet_data = {
                "pet_id": pet[0], "name": pet[1], "age": pet[2],
                "breed": pet[3], "size": pet[4], "behavior": pet[5]
            }
            scored = []
            for center in centers:
                sc, reasons = _score_daycare_for_pet(center, pet_data)
                if sc >= 0:
                    match_pct = min(100, max(0, int((sc / 80) * 100)))
                    scored.append({
                        "center": {
                            "center_id": center["center_id"],
                            "name": center["name"],
                            "location": center["location"],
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
                "daycare_recommendations": scored,
                "care_tips": care_tips
            })

        return jsonify(result)

    except Exception as e:
        conn.rollback()
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
