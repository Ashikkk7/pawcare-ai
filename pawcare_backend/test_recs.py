import requests
# Test dynamic percentages
r = requests.get('http://localhost:5000/recommendations/1?district=Ernakulam', timeout=10)
print(f'Status: {r.status_code}')
data = r.json()
if isinstance(data, list):
    for p in data:
        pet = p.get('pet', {})
        recs = p.get('daycare_recommendations', [])
        print(f"\nPet: {pet.get('name')} | Behavior: {pet.get('behavior')}")
        print(f"Total recs: {len(recs)}")
        for i, r in enumerate(recs):
            c = r.get('center', {})
            pct = r.get('match_score', 0)
            reasons = r.get('reasons', [])
            print(f"  #{i+1} {c.get('name'):30s} | {pct:3d} pct | {reasons[0] if reasons else 'N/A'}")
else:
    print(f'Error: {data}')

# Also test without district filter
print("\n--- Without district filter ---")
r2 = requests.get('http://localhost:5000/recommendations/1', timeout=10)
data2 = r2.json()
if isinstance(data2, list):
    for p in data2:
        recs = p.get('daycare_recommendations', [])
        print(f"Total recs: {len(recs)}")
        for i, r in enumerate(recs[:8]):
            c = r.get('center', {})
            pct = r.get('match_score', 0)
            print(f"  #{i+1} {c.get('name'):30s} | {pct:3d} pct")
