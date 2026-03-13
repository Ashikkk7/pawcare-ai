import http.client
import threading
import json

def test_view_items():
    try:
        conn = http.client.HTTPConnection("127.0.0.1", 5000)
        conn.request("GET", "/view_items")
        response = conn.getresponse()
        data = json.loads(response.read().decode())
        print(f"Items Status: {response.status}, Count: {len(data)}")
        conn.close()
    except Exception as e:
        print(f"Items Error: {e}")

def test_view_cart():
    try:
        conn = http.client.HTTPConnection("127.0.0.1", 5000)
        conn.request("GET", "/view_cart/1")
        response = conn.getresponse()
        print(f"Cart Status: {response.status}")
        conn.close()
    except Exception as e:
        print(f"Cart Error: {e}")

# Run both concurrently
t1 = threading.Thread(target=test_view_items)
t2 = threading.Thread(target=test_view_cart)

t1.start()
t2.start()

t1.join()
t2.join()
