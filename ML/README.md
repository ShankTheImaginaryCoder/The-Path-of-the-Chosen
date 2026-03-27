# The Path of the Chosen - ML Microservice

This repository contains the Machine Learning and AI Reasoning microservice for **The Path of the Chosen** platform. It is a dedicated HTTP API built with FastAPI that acts as the core engine for generating highly personalized career recommendations and structured learning roadmaps.

## 🌟 Recommendation Pipelines

This microservice exposes two distinct recommendation approaches. **Note: `v1` and `v3` represent different architectural pipelines, not strictly chronological versions.**

### Pipeline `v3`: Advanced RAG & Reasoning (`/api/v3/recommend`)
The primary recommendation engine that executes a 4-step advanced AI workflow:
1. **Student Profile Synthesis:** Parses and synthesizes raw student Q&A input.
2. **Vector Retrieval (RAG):** Queries a Pinecone vector database (`career-indexes`) using the student profile to retrieve contextually relevant career paths.
3. **Deep LLM Reasoning:** Processes the retrieved data against the student's persona using advanced LLM reasoning (via NVIDIA/OpenAI APIs or Gemini).
4. **Multi-factor Analysis & Roadmap Generation:** Outputs a structured JSON response containing the top career recommendation, alternative paths, and actionable learning roadmaps (including specific resources and internship pipelines).

### Pipeline `v1`: Direct LLM Prompting (`/api/v1/recommend`)
Provides a purely zero-shot direct inference approach:
- Takes a raw JSON object of the student profile (skills, experience, education, interests).
- Injects it directly into a specialized system prompt template.
- Evaluates the profile strictly using the LLM's parametric memory, skipping the Pinecone vector retrieval step.

## 🚀 Tech Stack

* **Framework:** [FastAPI](https://fastapi.tiangolo.com/) (Python)
* **LLM Integration:** OpenAI Python SDK (configured for NVIDIA integration `microsoft/phi-4-mini-flash-reasoning` or Gemini `gemini-2.0-flash-lite`)
* **Vector Database:** Pinecone (`career-indexes` namespace)
* **Data Validation:** Pydantic

## ⚙️ Local Setup & Installation

> **Note:** We use `uv` for lightning-fast Python package management.

1. **Clone and navigate to the ML directory:**
   ```bash
   cd ML
   ```

2. **Set up the virtual environment and install dependencies using `uv`:**
   ```bash
   uv venv
   # Activate the virtual environment
   # Windows:
   .venv\Scripts\activate
   # macOS/Linux:
   source .venv/bin/activate
   
   uv pip install -r requirements.txt
   ```

3. **Configure Environment Variables:**
   Create a `.env` file in the root of the `ML` directory based on the `.env.example`:
   ```env
   # NVIDIA/OpenAI Configuration
   NVIDIA_API_KEY=your_nvidia_api_key
   OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1
   OPENAI_MODEL=microsoft/phi-4-mini-flash-reasoning

   # Optional: Gemini Configuration
   GEMINI_API_KEY=your_gemini_api_key
   GEMINI_MODEL=gemini-2.0-flash-lite

   # Pinecone Configuration
   PINECONE_API_KEY=your_pinecone_api_key
   PINECONE_INDEX_NAME=career-indexes
   PINECONE_NAMESPACE=career-data
   ```

4. **Run the Development Server:**
   ```bash
   uvicorn app.main:app --reload --port 8000
   ```

## 📡 API Endpoints

### `GET /health` or `GET /api/v1/health`
A simple health check to verify the service is running.

### `POST /api/v3/recommend`
**Advanced RAG & Reasoning Pipeline.**
* **Accepts:** A JSON body containing the synthesized student Q&A and profile data.
* **Returns:** A deeply reasoned, structured JSON output defining the recommended career, alternatives, and dynamic learning roadmap.

### `POST /api/v1/recommend`
**Direct LLM Prompting Pipeline.**
* **Accepts:** A JSON body containing raw skills, experience, education, and interests.
* **Returns:** A generated career recommendation based natively on the LLM's zero-shot capabilities.

## 🏗️ Architecture Notes
This service is designed as an independent microservice. It is intended to be called by your primary Backend/Middleware (Server-to-Server). This architecture inherently bypasses browser CORS restrictions, allowing secure, backend-authenticated communication between your primary servers and this ML engine.
