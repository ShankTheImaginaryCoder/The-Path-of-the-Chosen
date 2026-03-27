import asyncio
from openai import AsyncOpenAI
import os
from dotenv import load_dotenv

load_dotenv()

async def main():
    client = AsyncOpenAI(
        api_key=os.getenv("NVIDIA_API_KEY"),
        base_url=os.getenv("OPENAI_BASE_URL", "https://integrate.api.nvidia.com/v1")
    )
    
    response = await client.chat.completions.create(
        model="microsoft/phi-4-mini-flash-reasoning",
        messages=[{"role":"user","content":"Output a JSON object with a single key 'message' and value 'Hello'."}],
        temperature=0.6,
        top_p=0.95,
        max_tokens=8192,
        stream=False
    )
    
    print("Content:", repr(response.choices[0].message.content))

asyncio.run(main())
