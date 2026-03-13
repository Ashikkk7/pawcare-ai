import psycopg2
import os
from dotenv import load_dotenv

basedir = os.path.abspath(os.path.dirname(__file__))
load_dotenv(os.path.join(basedir, '.env'))

print("Connecting to DB...")
try:
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST"),
        database=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD")
    )
    with conn.cursor() as cursor:
        cursor.execute("SELECT user_id, email, name, role, status FROM users LIMIT 5;")
        users = cursor.fetchall()
        print("Users:", users)
    conn.close()
except Exception as e:
    print(f"Error: {e}")
