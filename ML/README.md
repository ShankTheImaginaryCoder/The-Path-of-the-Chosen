# Career Recommender (Skeleton)

This is a minimal skeleton to build a career recommendation service powered by an LLM and exposed as an HTTP API.

Quick start

1. Create a `.env` with your OpenAI key and model:

LLM_API_KEY=your_key
LLM_MODEL=gpt-4o-mini

2. Install deps:

pip install -r requirements.txt

3. Run the server:

uvicorn app.main:app --reload --port 8000

Endpoints

- GET `/health` - health check
- POST `/api/recommend` - accepts a JSON body of student Q&A and returns recommendations

Customization

- Input and output formats are partially customizable via `input_format` and `output_format` fields in request/response models.
- The LLM client is abstracted via `app/llm/base.py` so you can add other providers easily.
