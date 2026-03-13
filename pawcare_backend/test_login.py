import urllib.request
import json
import urllib.error

def test_endpoint(url, data=None):
    try:
        req_kwargs = {}
        if data:
            req_data = json.dumps(data).encode('utf-8')
            req = urllib.request.Request(url, data=req_data, headers={'Content-Type': 'application/json'})
        else:
            req = urllib.request.Request(url)
            
        with urllib.request.urlopen(req, timeout=5) as response:
            status = response.status
            body = response.read().decode('utf-8')
            print(f"URL: {url} | Status: {status} | Body: {body}")
    except urllib.error.HTTPError as e:
        status = e.code
        body = e.read().decode('utf-8')
        print(f"URL: {url} | ERROR Status: {status} | Body: {body}")
    except Exception as e:
        print(f"URL: {url} | FAILED: {e}")

print("Testing /ping")
test_endpoint('http://127.0.0.1:5000/ping')

print("Testing /login (wrong user)")
test_endpoint('http://127.0.0.1:5000/login', {"email": "test@test.com", "password": "wrongpassword"})
