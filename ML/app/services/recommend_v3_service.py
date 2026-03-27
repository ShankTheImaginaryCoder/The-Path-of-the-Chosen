import logging
import json
from datetime import datetime
from typing import Any, Dict, List
from pinecone import Pinecone
from app.llm.openai_client import OpenAIClient
from app.utils.prompt_renderer import PromptRenderer
from app.core.config import Settings
from app.core.exceptions import LLMError

logger = logging.getLogger(__name__)

class RecommendV3Service:
    def __init__(self):
        self.settings = Settings()
        self.llm_client = OpenAIClient()
        self.prompt_renderer = PromptRenderer()
        
        # Initialize Pinecone
        if self.settings.PINECONE_API_KEY and self.settings.PINECONE_API_KEY != "dummy":
            self.pc = Pinecone(api_key=self.settings.PINECONE_API_KEY)
            self.index = self.pc.Index(self.settings.PINECONE_INDEX_NAME)
        else:
            logger.warning("PINECONE_API_KEY not set. Pinecone search will be disabled.")
            self.pc = None
            self.index = None

    async def generate_recommendation(self, request: Dict[str, Any]) -> Dict[str, Any]:
        """Generate career recommendation using v3 pipeline
        
        Steps:
        1. Profile Synthesis (LLM)
        2. Vector Search (Pinecone)
        3. Deep Reasoning (LLM)
        4. Final Formatting (LLM)
        """
        try:
            # Step 1: Profile Synthesis
            logger.info("Step 1: Synthesizing Student Profile")
            student_profile = await self._synthesize_profile(request)
            
            # Step 2: Vector Search in Pinecone
            logger.info("Step 2: Performing Vector Search in Pinecone")
            pinecone_matches = await self._search_careers(student_profile)
            
            # Step 3: Deep Reasoning
            logger.info("Step 3: Deep Reasoning and Match Analysis")
            deep_analysis = await self._perform_deep_reasoning(student_profile, pinecone_matches)
            
            # Step 4: Final Formatting
            logger.info("Step 4: Formatting Final Recommendation")
            final_result = await self._format_final_recommendation(deep_analysis)
            
            # Add timestamp if missing
            if "timestamp" not in final_result.get("response", {}):
                final_result["response"]["timestamp"] = datetime.utcnow().isoformat()
            
            return final_result
            
        except Exception as e:
            logger.error(f"Error in v3 pipeline: {str(e)}", exc_info=True)
            raise

    async def _synthesize_profile(self, request: Dict[str, Any]) -> str:
        """Step 1: Create a detailed student profile narrative"""
        # Convert the structural request to a JSON string for the prompt
        format_context = {"student_data_json": json.dumps(request, indent=2)}
        
        system, user = self.prompt_renderer.load_prompts_separate(
            template="career/v3/profile_synthesis",
            context=format_context
        )
        
        # We need a text response, but GeminiClient handles JSON. 
        # We can wrap it in a simple JSON request or modify the prompt to return JSON with a 'profile' field.
        # For simplicity, I'll update the prompt to return JSON or handle the extraction if needed.
        # Actually, let's keep it as is and use a more flexible extraction or a dedicated text method.
        # I'll update the v3 prompts to ensure they return JSON as expected by GeminiClient.
        
        result = await self.llm_client.call(
            system=system,
            user=user,
            input_data=request
        )
        
        # Assuming we update the prompt to return {"profile": "..."}
        if isinstance(result.get("response"), dict):
            return result["response"].get("profile", str(result["response"]))
        return str(result.get("response", ""))

    async def _search_careers(self, student_profile: str) -> List[Dict[str, Any]]:
        """Step 2: Search for similar careers in Pinecone using integrated inference"""
        if not self.index:
            logger.warning("Pinecone index not initialized. Returning empty matches.")
            return []
            
        try:
            # First, generate the embedding using inference API
            emb = self.pc.inference.embed(
                model="multilingual-e5-large",
                inputs=[student_profile],
                parameters={"input_type": "query", "truncate": "END"}
            )
            # The structure of embedding response might be a list or an object depending on the SDK version
            vec = emb[0]['values'] if isinstance(emb, list) else emb.data[0].values
            
            response = self.index.query(
                namespace=self.settings.PINECONE_NAMESPACE,
                vector=vec,
                top_k=10,
                include_metadata=True
            )
            
            matches = []
            for hit in response.get("matches", []):
                matches.append({
                    "id": hit.get("id"),
                    "score": hit.get("score"),
                    "metadata": hit.get("metadata", {})
                })
            
            return matches
        except Exception as e:
            logger.error(f"Pinecone query failed: {str(e)}")
            return []

    async def _perform_deep_reasoning(self, student_profile: str, matches: List[Dict[str, Any]]) -> str:
        """Step 3: Analyze matches against profile"""
        context = {
            "student_profile": student_profile,
            "pinecone_matches": json.dumps(matches, indent=2)
        }
        
        system, user = self.prompt_renderer.load_prompts_separate(
            template="career/v3/deep_reasoning",
            context=context
        )
        
        result = await self.llm_client.call(
            system=system,
            user=user,
            input_data=context
        )
        
        if isinstance(result.get("response"), dict):
            return result["response"].get("analysis", str(result["response"]))
        return str(result.get("response", ""))

    async def _format_final_recommendation(self, deep_analysis: str) -> Dict[str, Any]:
        """Step 4: Convert analysis to final valid JSON"""
        context = {
            "deep_reasoning_analysis": deep_analysis
        }
        
        system, user = self.prompt_renderer.load_prompts_separate(
            template="career/v3/final_recommendation",
            context=context
        )
        
        return await self.llm_client.call(
            system=system,
            user=user,
            input_data=context
        )
