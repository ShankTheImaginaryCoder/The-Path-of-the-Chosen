# Career Recommender API - Complete Architecture & Explanation

## 📋 Project Overview

This is a **FastAPI-based Career Recommendation Service** that uses Google Gemini LLM to generate personalized career recommendations based on user input (Q&A responses). The architecture follows a modular design with clear separation of concerns.

**Purpose:** Accept student/user questionnaire data → Process with AI → Return career suggestions

---

## 🏗️ Project Structure & Dependencies

### Root Directory Files

| File/Folder | Purpose | Dependencies |
|---|---|---|
| **requirements.txt** | Python package dependencies | pip |
| **Dockerfile** | Container configuration for deployment | Docker |
| **README.md** | Quick start guide & API overview | N/A |
| **BOILERPLATE_SETUP.md** | Detailed setup instructions | N/A |

---

## 🎯 Main Application Directory: `app/`

### Entry Point: `app/main.py`
**Purpose:** Initialize and run the FastAPI server

**What it does:**
- Creates the FastAPI application instance
- Registers routers (API endpoints at `/api`)
- Loads configuration settings on startup
- Provides basic `/health` endpoint for monitoring

**Dependencies:**
- FastAPI
- app.api.router
- app.core.config.Settings

**Code Flow:**
```
App starts → Load Settings → Register Routes → Ready for requests
```

---

## 📡 API Layer: `app/api/v1/`

### `app/api/v1/health.py`
**Purpose:** Health check endpoint

**Endpoint:** `GET /health`
**Returns:** `{"status": "ok"}`
**Use:** Monitor if server is running

---

### `app/api/v1/recommend.py`
**Purpose:** Main recommendation endpoint - orchestrates the entire request pipeline

**Endpoint:** `POST /api/v1/recommend`
**Input:** JSON body with user Q&A data (validated against `schemas/input/v1.json`)
**Output:** JSON with career recommendations (validated against `schemas/output/v1.json`)

**Request Flow:**
```
1. POST request arrives with user data
2. InputValidator checks data against schema
3. RecommendService generates recommendation
4. OutputValidator validates response format
5. Return result or error
```

**Dependencies:**
- FastAPI (routing)
- app.services.recommend_service.RecommendService
- app.validators.input_valid.InputValidator
- app.validators.output_valid.OutputValidator
- app.core.exceptions (error handling)

---

## ⚙️ Configuration Core: `app/core/`

### `app/core/config.py`
**Purpose:** Manage application settings and environment variables

**Configuration Variables:**
- `GEMINI_API_KEY` - API key for Google Gemini (from .env file)
- `GEMINI_MODEL` - Gemini model name (e.g., "flash 2.5")
- `OPENAI_API_KEY` - OpenAI key (for potential OpenAI integration)
- `OPENAI_MODEL` - OpenAI model (for future support)
- `DEFAULT_OUTPUT_FORMAT` - Response format (default: "json")

**How it works:**
- Reads from `.env` file in root directory
- Uses Pydantic BaseSettings for validation
- Falls back to default values if env vars not set

**Dependencies:**
- pydantic_settings
- python-dotenv

---

### `app/core/exceptions.py`
**Purpose:** Define custom exception classes for error handling

**Custom Exceptions:**
- `ValidationError` - Invalid input format
- `LLMError` - LLM API failures
- Other domain-specific errors

---

### `app/core/logging.py`
**Purpose:** Configure application logging system

**Features:**
- Structured logging setup
- Log level configuration
- Log formatting and output

---

## 🧠 LLM Integration: `app/llm/`

### `app/llm/base.py`
**Purpose:** Abstract base class for LLM providers

**Interface:**
```python
class LLMClient(ABC):
    async def call(prompt: str) -> Dict[str, Any]
```

**Why:** Allow easy switching between different LLM providers (Gemini, OpenAI, Claude, etc.)

---

### `app/llm/gemini_client.py`
**Purpose:** Concrete implementation for Google Gemini API

**What it does:**
1. Initializes Gemini client with API key from settings
2. Implements `call()` method to send prompts to Gemini
3. Handles response parsing to JSON
4. Retries failed requests automatically (via `@retry` decorator)

**Key Features:**
- Auto-retry with exponential backoff (3 attempts, 1s delay, 2x backoff)
- Error handling for API failures
- Response parsing to JSON

**Dependencies:**
- google-genai
- app.llm.retry (retry decorator)
- app.core.config.Settings
- app.core.exceptions.LLMError

**Initialize with:** `GeminiClient()` (pulls API key from environment)

---

### `app/llm/retry.py`
**Purpose:** Implement retry logic with exponential backoff

**Function:** `@retry(max_attempts=3, delay=1.0, backoff=2.0)`

**Behavior:**
- Retries failed API calls up to 3 times
- Waits 1 second before first retry
- Doubles delay after each attempt (1s → 2s → 4s)

**Example:** API fails → wait 1s → retry → fails → wait 2s → retry → etc.

---

## 📝 Prompt Templates: `app/prompts/career/v1/`

### `system.txt`
**Purpose:** System prompt that defines AI behavior

**Content:** Instructions for how the AI should behave (e.g., "You are a career advisor")

**Format:** Plain text with placeholders like `{variable_name}`

---

### `user.txt`
**Purpose:** User prompt template with placeholders for user data

**Content:** The actual question/context the AI receives

**Example Template:**
```
Based on the following student profile:
- Skills: {skills}
- Interests: {interests}
- Education: {education}

Recommend suitable career paths.
```

---

### `config.json`
**Purpose:** Metadata and configuration for the career/v1 prompt template

**Content:** Template version, description, required variables, etc.

---

## 🔍 Data Validation: `app/validators/`

### `app/validators/input_valid.py`
**Purpose:** Validate incoming user requests

**Process:**
1. Load JSON schema from `schemas/input/v1.json`
2. Check incoming request matches schema
3. Raise `ValidationError` if invalid

**Why:** Prevent invalid data from reaching the LLM

**Dependencies:**
- jsonschema library
- schemas/input/v1.json

---

### `app/validators/output_valid.py`
**Purpose:** Validate LLM responses

**Process:**
1. Load JSON schema from `schemas/output/v1.json`
2. Check LLM response matches expected structure
3. Raise `ValidationError` if invalid

**Why:** Ensure API responses are consistent and valid

**Dependencies:**
- jsonschema library
- schemas/output/v1.json

---

## 📊 JSON Schemas: `app/schemas/`

### `app/schemas/input/v1.json`
**Purpose:** Define expected input format

**Example Structure:**
```json
{
  "type": "object",
  "properties": {
    "skills": { "type": "array", "items": {"type": "string"} },
    "interests": { "type": "array", "items": {"type": "string"} },
    "education": { "type": "string" }
  },
  "required": ["skills", "interests"]
}
```

**Validation:** POST request body MUST match this schema

---

### `app/schemas/output/v1.json`
**Purpose:** Define expected LLM response format

**Example Structure:**
```json
{
  "type": "object",
  "properties": {
    "recommendations": { "type": "array", "items": {"type": "string"} },
    "explanation": { "type": "string" },
    "confidence": { "type": "number", "minimum": 0, "maximum": 1 }
  }
}
```

**Validation:** LLM response MUST match this schema before returning to user

---

## 💼 Business Logic: `app/services/`

### `app/services/recommend_service.py`
**Purpose:** Orchestrate the recommendation generation pipeline

**Main Method:** `async def generate_recommendation(request: Dict) -> Dict`

**Process:**
1. Initialize `GeminiClient()` for LLM access
2. Initialize `PromptRenderer()` for template processing
3. Render prompt using user data and templates
4. Call LLM with rendered prompt
5. Return LLM response (already validated later by endpoint)

**Key Components:**
- `GeminiClient` - Communicates with Gemini API
- `PromptRenderer` - Fills prompt templates with user data
- Loads `INPUT_SCHEMA` from JSON file (for reference)

**Dependencies:**
- app.llm.gemini_client.GeminiClient
- app.utils.prompt_renderer.PromptRenderer
- app.utils.json_loader.load_json
- schemas/input/v1.json

**Data Flow in Service:**
```
User Request → PromptRenderer fills template → 
GeminiClient sends prompt → LLM processes → 
Return response
```

---

## 🛠️ Utility Functions: `app/utils/`

### `app/utils/json_loader.py`
**Purpose:** Load and parse JSON files safely

**Function:** `load_json(filepath: str) -> Dict`

**Use Cases:**
- Load input schema: `load_json("schemas/input/v1.json")`
- Load output schema: `load_json("schemas/output/v1.json")`
- Load template config: `load_json("prompts/career/v1/config.json")`

---

### `app/utils/prompt_renderer.py`
**Purpose:** Combine system + user prompts with context variables

**Main Method:** `render(template: str, context: Dict) -> str`

**Process:**
1. Load `system.txt` and `user.txt` from template directory
2. Fill placeholders with context variables using `.format()`
3. Combine into single prompt string

**Example:**
```python
renderer = PromptRenderer()
prompt = renderer.render(
    template="career/v1",
    context={"skills": "Python, Data Analysis", "interests": "AI"}
)
# Returns combined and formatted prompt
```

**Templates Path:** `app/prompts/`

---

### `app/utils/hash.py`
**Purpose:** Provide hashing utilities (e.g., for caching, user identification)

**Potential Uses:**
- Hash user data for anonymization
- Create unique request IDs
- Cache responses based on input hash

---

## 🧪 Testing: `tests/`

**Purpose:** Contain unit, integration, and end-to-end tests

**Framework:** pytest + pytest-asyncio

**Test Locations:**
- API endpoint tests
- Service logic tests
- Validation tests
- LLM client mock tests

---

## 🔄 Complete Request Flow

```
┌─────────────────────────────────────────────────────────────┐
│                     USER SENDS REQUEST                       │
│  POST /api/v1/recommend                                      │
│  Body: { "skills": [...], "interests": [...] }              │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│                  INPUT VALIDATION                            │
│  InputValidator checks against schemas/input/v1.json        │
│  ❌ Invalid → 400 Error                                      │
│  ✅ Valid → Continue                                         │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│              RECOMMENDATION SERVICE                          │
│  1. Initialize GeminiClient (load API key)                  │
│  2. Initialize PromptRenderer                               │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│              PROMPT RENDERING                               │
│  1. Load system.txt & user.txt from prompts/career/v1/     │
│  2. Fill placeholders with user data                        │
│  3. Combine into final prompt                               │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│            GEMINI API CALL (with retry logic)               │
│  1. Send prompt to Gemini                                   │
│  2. If fails → Retry (max 3 times with backoff)            │
│  3. Parse response to JSON                                  │
│  ❌ Error → 500 Error                                       │
│  ✅ Success → LLM Response JSON                             │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│              OUTPUT VALIDATION                              │
│  OutputValidator checks against schemas/output/v1.json     │
│  ❌ Invalid → 400 Error (data corrupted from LLM)          │
│  ✅ Valid → Continue                                        │
└────────────────┬────────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────────┐
│               RETURN RESPONSE                               │
│  HTTP 200 OK                                                │
│  Body: LLM-generated career recommendations                 │
└─────────────────────────────────────────────────────────────┘
```

---

## 📦 Dependencies & Their Purposes

### Core Framework
- **FastAPI** - Modern web framework for building APIs
- **Uvicorn** - ASGI server to run FastAPI (used in: `uvicorn app.main:app`)

### Data Validation
- **Pydantic** - Data validation and settings management
- **jsonschema** - Validate JSON against schemas

### API Communication
- **httpx** - Async HTTP client (for making external API calls)
- **google-genai** - Google Gemini API client library

### Environment
- **python-dotenv** - Load environment variables from `.env` file

### Testing
- **pytest** - Testing framework
- **pytest-asyncio** - Support for async tests

### Configuration
- **pydantic-settings** - Environment-based settings management

---

## 🚀 How to Run

### 1. Setup Environment
```bash
# Create .env file in root
echo "GEMINI_API_KEY=your_actual_key_here" > .env

# Install dependencies
pip install -r requirements.txt
```

### 2. Start Server
```bash
uvicorn app.main:app --reload --port 8000
```

### 3. Test the API
```bash
# Health check
curl http://localhost:8000/health

# Make recommendation
curl -X POST http://localhost:8000/api/v1/recommend \
  -H "Content-Type: application/json" \
  -d '{"skills": ["Python"], "interests": ["AI"]}'
```

---

## 🔑 Key Design Patterns

### 1. **Abstract Base Class (LLM)**
- Base class: `LLMClient` in `app/llm/base.py`
- Implementation: `GeminiClient` in `app/llm/gemini_client.py`
- Benefit: Easy to swap LLM providers (add OpenAI, Claude, etc.)

### 2. **Service Layer Pattern**
- Business logic separated in `RecommendService`
- Clean separation from API routes
- Easy to test independently

### 3. **Validator Pattern**
- Separate validators for input/output
- Schema-based validation using JSON Schema
- Fail-fast approach

### 4. **Retry with Backoff**
- Handles transient API failures
- Exponential backoff prevents overwhelming the API
- Applied to all LLM calls via `@retry` decorator

### 5. **Template-Based Prompts**
- Prompts stored in separate files (system.txt, user.txt)
- Rendered with context variables at runtime
- Easy to modify AI behavior without code changes

---

## 📝 Configuration & Environment Variables

Create a `.env` file in the root directory:

```env
GEMINI_API_KEY=sk-xxxxxxxxxxxxx
GEMINI_MODEL=flash 2.5
OPENAI_API_KEY=sk-xxxxxxxxxxxxx
OPENAI_MODEL=gpt-4o-mini
DEFAULT_OUTPUT_FORMAT=json
```

These are loaded by `app/core/config.py` at startup.

---

## 🐛 Error Handling

| Error Type | HTTP Code | Cause | Solution |
|---|---|---|---|
| Invalid Input | 400 | User data doesn't match schema | Check `schemas/input/v1.json` |
| Invalid Output | 400 | LLM response format wrong | Check `schemas/output/v1.json` |
| API Key Error | 500 | Missing/invalid GEMINI_API_KEY | Set GEMINI_API_KEY in .env |
| Network Error | 500 | API unreachable (retries 3x first) | Check internet, LLM service |
| Server Error | 500 | Unexpected error | Check logs |

---

## 📈 Scalability & Future Improvements

### Current Architecture Supports:
- ✅ Multiple LLM providers (via base class)
- ✅ Schema versioning (v1, v2, etc.)
- ✅ Prompt template versions
- ✅ Async/await for concurrency
- ✅ Automatic retry with backoff

### Recommended Additions:
- 🔄 Caching layer (Redis) for duplicate requests
- 📊 Database (PostgreSQL) for storing recommendations
- 🔐 Authentication (JWT tokens)
- 📈 Rate limiting per user
- 📝 Audit logging
- 🧪 More comprehensive test coverage
- 🚀 Request/response logging for monitoring

---

## 📚 File Dependencies Summary

```
app/main.py
├── app/api/ (routes)
│   └── app/api/v1/recommend.py (handlers)
│       ├── app/services/recommend_service.py
│       │   ├── app/llm/gemini_client.py
│       │   │   ├── app/llm/retry.py
│       │   │   └── app/core/config.py
│       │   ├── app/utils/prompt_renderer.py
│       │   └── app/utils/json_loader.py
│       ├── app/validators/input_valid.py
│       │   └── schemas/input/v1.json
│       └── app/validators/output_valid.py
│           └── schemas/output/v1.json
├── app/core/
│   ├── app/core/config.py (.env)
│   ├── app/core/exceptions.py
│   └── app/core/logging.py
└── app/llm/base.py
```

---

## ✅ Summary

This is a **modular, extensible FastAPI application** that:
1. **Accepts** user Q&A data via HTTP API
2. **Validates** input against JSON schema
3. **Renders** prompt templates with user context
4. **Calls** Google Gemini LLM with automatic retry
5. **Validates** LLM response against output schema
6. **Returns** career recommendations as JSON

The architecture is designed for **easy maintenance, testing, and scaling** with clear separation of concerns and abstract interfaces for swapping components.
