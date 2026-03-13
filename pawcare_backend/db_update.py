import psycopg2
import os
from dotenv import load_dotenv

# Load .env relative to this file
basedir = os.path.abspath(os.path.dirname(__file__))
load_dotenv(os.path.join(basedir, '.env'))

conn = psycopg2.connect(
    host=os.getenv("DB_HOST"),
    database=os.getenv("DB_NAME"),
    user=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD")
)

cursor = conn.cursor()

try:
    cursor.execute("""
        ALTER TABLE users
        ADD COLUMN role VARCHAR(20) DEFAULT 'user'
    """)
    conn.commit()
    print("role column added successfully")

except Exception as e:
    print("Error:", e)

finally:
    cursor.close()
    conn.close()
