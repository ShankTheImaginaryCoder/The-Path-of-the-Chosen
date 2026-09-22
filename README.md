# The Path of the Chosen

An AI-powered career guidance platform that helps users explore career paths through profile management, skills and interests assessments, and personalized recommendations.

The project is organized as a three-part system:

- **Flutter application** — cross-platform client for authentication, assessments, profiles, preferences, and recommendations.
- **Node.js/Express backend** — authenticated REST API that manages users, profiles, preferences, and recommendation data.
- **FastAPI ML service** — independent recommendation service supporting direct LLM prompting and an advanced retrieval-augmented generation (RAG) pipeline.

## Features

- Firebase Authentication-based login and signup
- User profile creation and updates
- Multi-tier career assessments
- Skills, interests, education, and preference capture
- Career recommendations with match explanations
- Rule-based recommendation scoring in the backend
- LLM-powered recommendations through the ML service
- Pinecone vector search for career retrieval
- Light and dark themes with configurable font scaling
- API authentication, validation, rate limiting, security headers, compression, and request logging

## Architecture

```text
┌─────────────────────┐
│   Flutter Client     │
│                     │
│ Firebase Auth       │
│ Provider state      │
│ Assessments         │
└──────────┬──────────┘
           │ Authenticated HTTP/REST
           ▼
┌─────────────────────┐       ┌────────────────────────┐
│ Node.js / Express   │──────▶│ FastAPI ML Service      │
│ Backend API         │       │ LLM + Pinecone RAG      │
│                     │       └────────────────────────┘
│ Firebase Admin      │
│ Firestore           │
│ Recommendation data │
└─────────────────────┘
```

The Flutter client obtains a Firebase ID token and sends it as a Bearer token to the backend. The Express server verifies the token with Firebase Admin, reads and writes user data in Firestore, and serves recommendation endpoints. The ML service can be deployed independently and called server-to-server for more advanced AI recommendations.

## Repository Structure

```text
.
├── Backend/                    # Node.js and Express REST API
│   ├── config/                 # Firebase configuration
│   ├── controllers/            # Request handlers
│   ├── middleware/             # Authentication, validation, errors, rate limits
│   ├── routes/                 # API route definitions
│   ├── services/               # Profiles, caching, and recommendation logic
│   ├── server.js               # Backend entry point
│   └── seedCareers.js          # Career data seeding utility
├── Flutter/                    # Flutter client application
│   ├── lib/screens/            # Login, signup, home, profile, and settings screens
│   ├── lib/assessments_tier/   # Tier 1, 2, and 3 assessments
│   ├── lib/providers/          # Provider-based application state
│   ├── lib/services/           # Authenticated backend HTTP client
│   └── pubspec.yaml            # Flutter dependencies and configuration
├── ML/                         # FastAPI recommendation microservice
│   ├── app/api/                # Versioned API routes
│   ├── app/services/           # Recommendation pipelines
│   ├── app/llm/                # LLM client integration
│   ├── app/prompts/            # Prompt templates
│   ├── app/core/               # Settings, logging, and exceptions
│   ├── tests/                  # ML service tests
│   └── Dockerfile              # Container definition
├── BACKEND_INTEGRATION.md      # Detailed Flutter/backend integration guide
└── QUICK_REFERENCE.md          # API and local development cheat sheet
```

## Technology Stack

### Flutter client

- Dart and Flutter
- Firebase Core and Firebase Auth
- Provider for state management
- HTTP for REST API requests
- Shared Preferences for local settings
- Image Picker and Firebase Storage for media-related functionality

### Backend API

- Node.js and Express 5
- Firebase Admin SDK and Firestore
- Joi and Express Validator for validation
- Helmet and CORS for security and access control
- Express Rate Limit for request throttling
- Node Cache for recommendation caching
- Winston for logging

### ML service

- Python 3.11+
- FastAPI and Uvicorn
- Pydantic and pydantic-settings
- OpenAI-compatible LLM SDK
- NVIDIA or Gemini-compatible model configuration
- Pinecone vector database
- Docker support

## Getting Started

### Prerequisites

Install the following tools before starting:

- Flutter SDK
- Dart SDK compatible with the Flutter project
- Node.js and npm
- Python 3.11+ for the ML service
- Firebase project and credentials
- Optional: Pinecone account and an LLM provider API key

### 1. Start the backend

```bash
cd Backend
npm install
npm start
```

The backend listens on port `5000` by default.

Verify that it is running:

```bash
curl http://localhost:5000/api/health
```

Expected response:

```json
{"status":"ok"}
```

### 2. Start the Flutter application

```bash
cd Flutter
flutter pub get
flutter run
```

For the Android emulator, the default backend URL is:

```text
http://10.0.2.2:5000/api
```

For a physical device, change `baseUrl` in `Flutter/lib/services/backend_service.dart` to the host machine's local network address, for example:

```dart
static const String baseUrl = "http://192.168.1.100:5000/api";
```

### 3. Start the ML service

Using `uv`:

```bash
cd ML
uv venv

# macOS/Linux
source .venv/bin/activate

# Windows
# .venv\Scripts\activate

uv pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000
```

Or run it with Docker:

```bash
cd ML
docker build -t career-recommender .
docker run --env-file .env -p 8000:8000 career-recommender
```

The ML health endpoint is available at:

```text
http://localhost:8000/health
```

## Environment Configuration

### Backend

Create a `.env` file in `Backend/`:

```env
PORT=5000
NODE_ENV=development
ALLOWED_ORIGINS=http://10.0.2.2:5000,http://localhost:3000
RATE_WINDOW_MS=60000
RATE_MAX=100
REC_TTL_SECONDS=86400
```

Configure Firebase Admin credentials in the location expected by the backend, documented in `BACKEND_INTEGRATION.md`. Do not commit service-account keys or other secrets.

### ML service

Create `ML/.env` using `ML/.env.example` as a starting point. Typical settings include:

```env
NVIDIA_API_KEY=your_nvidia_api_key
OPENAI_BASE_URL=https://integrate.api.nvidia.com/v1
OPENAI_MODEL=microsoft/phi-4-mini-flash-reasoning

# Optional Gemini configuration
GEMINI_API_KEY=your_gemini_api_key
GEMINI_MODEL=gemini-2.0-flash-lite

PINECONE_API_KEY=your_pinecone_api_key
PINECONE_INDEX_NAME=career-indexes
PINECONE_NAMESPACE=career-data
```

Use environment variables for all API keys and credentials.

## API Overview

The backend API is mounted under `/api`. Protected endpoints require a Firebase ID token:

| Operation | Method | Endpoint | Auth |
|---|---:|---|:---:|
| Health check | `GET` | `/api/health` | No |
| Verify token | `POST` | `/api/auth/verify-token` | Yes |
| Create legacy user | `POST` | `/api/create-user` | Yes |
| Get legacy user profile | `GET` | `/api/user` | Yes |
| Update legacy user profile | `PUT` | `/api/user` | Yes |
| Create profile | `POST` | `/api/profile` | Yes |
| Get profile | `GET` | `/api/profile/:id` | Yes |
| Update profile | `PUT` | `/api/profile/:id` | Yes |
| Save preferences | `POST` | `/api/preferences` | Yes |
| Get preferences | `GET` | `/api/preferences` | Yes |
| Generate recommendation | `POST` | `/api/recommend` | Yes |
| Get stored recommendations | `GET` | `/api/recommendations` | Yes |
| Get recommendation insights | `GET` | `/api/insights` | Yes |

The ML service exposes versioned recommendation pipelines, including:

- `POST /api/v1/recommend` — direct LLM prompting
- `POST /api/v3/recommend` — profile synthesis, Pinecone retrieval, deep reasoning, and final response formatting
- `GET /health` — service health check

See `BACKEND_INTEGRATION.md` and `QUICK_REFERENCE.md` for request and response examples.

## Recommendation Pipelines

### Backend recommendation service

`Backend/services/recommendationService.js` currently calculates matches from career records stored in Firestore. Its scoring model considers:

- Skill matches: `+2`
- Interest matches: `+1`
- Education matches: `+1.5`
- Preference/tag matches: `+0.5`

The service returns the top results along with explanations describing matched skills and interests.

### ML v3 recommendation service

`ML/app/services/recommend_v3_service.py` implements a four-stage RAG workflow:

1. Synthesize a student profile using an LLM.
2. Generate an embedding and retrieve related careers from Pinecone.
3. Perform deeper reasoning over the profile and retrieved career context.
4. Format the final career recommendation and learning roadmap.

## Testing and Quality Checks

Run Flutter analysis and tests with:

```bash
cd Flutter
flutter analyze
flutter test
```

Run ML tests with:

```bash
cd ML
pytest
```

The backend package currently includes a placeholder npm test script. API behavior can be checked with the health endpoint and authenticated `curl` requests described in `QUICK_REFERENCE.md`.

## Security Notes

- Firebase ID tokens are verified server-side by Firebase Admin.
- Protected API routes require Bearer authentication.
- Rate limiting is applied to backend requests and recommendation endpoints.
- CORS origins should be restricted to trusted clients.
- Keep Firebase service-account files, LLM keys, Pinecone keys, and `.env` files out of version control.
- Validate user input before storing or sending it to recommendation services.

## Documentation

- [Backend integration guide](BACKEND_INTEGRATION.md)
- [Quick reference](QUICK_REFERENCE.md)
- [ML service documentation](ML/README.md)
- [Flutter project documentation](Flutter/README.md)

## License

This project is distributed under the license in [LICENSE](LICENSE).
