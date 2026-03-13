import os
import psycopg2
from dotenv import load_dotenv

print("Checking .env file exists...")
print(f"File exists: {os.path.exists('.env')}")

load_dotenv()

host = os.getenv("DB_HOST")
db = os.getenv("DB_NAME")
user = os.getenv("DB_USER")
pw = os.getenv("DB_PASSWORD")

print(f"Trying to connect to: {host}/{db} as {user}")

try:
    conn = psycopg2.connect(
        host=host,
        database=db,
        user=user,
        password=pw
    )
    print("Connection Successful!")
    with conn.cursor() as cursor:
        cursor.execute("SELECT version();")
        print(f"DB Version: {cursor.fetchone()[0]}")
    conn.close()
except Exception as e:
    print(f"Connection Failed: {e}")
