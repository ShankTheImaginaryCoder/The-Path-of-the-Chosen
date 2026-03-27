import httpx
import asyncio

async def test_v3_recommend():
    url = "http://localhost:8000/api/v3/recommend"
    payload = {
        "skills": ["python", "machine learning", "data analysis"],
        "education": "B.Tech in Computer Science",
        "interests": "AI, predictive modeling, big data",
        "experience": "6 months internship as Data Analyst"
    }

    print(f"Sending request to {url}...")
    try:
        async with httpx.AsyncClient(timeout=120.0) as client:
            response = await client.post(url, json=payload)
            print(f"Status Code: {response.status_code}")
            
            if response.status_code == 200:
                print("Success!")
                print("Response Keys:")
                data = response.json()
                print(data.keys())
                if 'response' in data:
                    print("Has valid response object with keys:", data['response'].keys() if isinstance(data['response'], dict) else "Not a dict")
            else:
                print("Failed!")
                print(response.text)
    except Exception as e:
        print(f"Exception: {e}")

if __name__ == "__main__":
    asyncio.run(test_v3_recommend())
