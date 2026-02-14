from typing import Dict, Any
from pathlib import Path
import json

def render_prompt(template: str, context: Dict[str, Any]) -> str:
    """Render a prompt template with context variables using safe string replacement.
    
    Uses simple string replacement instead of .format() to avoid issues with
    curly braces in JSON examples embedded in prompts.
    
    Args:
        template: Prompt template string with {placeholder} variables
        context: Dictionary of variables to substitute
    
    Returns:
        Rendered prompt string
    """
    # Prepare context with defaults for optional fields
    format_context = {
        "skills": format_value(context.get("skills", [])),
        "education": context.get("education", "Not specified"),
        "interests": format_value(context.get("interests", [])),
        "experience": context.get("experience", "Not specified"),
    }
    
    # Add any other keys from context that aren't already in format_context
    for key, value in context.items():
        if key not in format_context:
            format_context[key] = format_value(value)
    
    # Safe string replacement - replace {key} with value
    result = template
    for key, value in format_context.items():
        placeholder = "{" + key + "}"
        result = result.replace(placeholder, str(value))
    
    return result

def format_value(value: Any) -> str:
    """Format a value for prompt insertion.
    
    Args:
        value: Value to format
        
    Returns:
        String representation suitable for prompt insertion
    """
    if isinstance(value, list):
        if len(value) == 0:
            return "Not specified"
        return ", ".join(str(item) for item in value)
    return str(value)

class PromptRenderer:
    """Renders prompts by combining system and user templates with context"""
    
    def __init__(self, base_path: str = "app/prompts"):
        self.base_path = Path(base_path)
    
    def render(self, template: str, context: Dict[str, Any]) -> str:
        """Render prompt template with context variables
        
        Args:
            template: Path to template (e.g., 'career/v1')
            context: Dictionary of variables to substitute
        
        Returns:
            Rendered prompt string
        """
        template_dir = self.base_path / template
        
        # Load system and user prompts
        system_file = template_dir / "system.txt"
        user_file = template_dir / "user.txt"
        
        system_prompt = system_file.read_text() if system_file.exists() else ""
        user_prompt = user_file.read_text() if user_file.exists() else ""
        
        # Format with context
        system_prompt = system_prompt.format(**context)
        user_prompt = user_prompt.format(**context)
        
        return f"{system_prompt}\n\n{user_prompt}"
    
    def load_prompts_separate(self, template: str, context: Dict[str, Any]) -> tuple[str, str]:
        """Load and render system and user prompts separately
        
        Args:
            template: Path to template (e.g., 'career/v1')
            context: Dictionary of variables to substitute
        
        Returns:
            Tuple of (system_prompt, user_prompt)
        """
        template_dir = self.base_path / template
        
        # Load system and user prompts
        system_file = template_dir / "system.txt"
        user_file = template_dir / "user.txt"
        
        system_prompt = system_file.read_text() if system_file.exists() else ""
        user_prompt = user_file.read_text() if user_file.exists() else ""
        
        # Use render_prompt to safely replace variables
        system_prompt = render_prompt(system_prompt, context)
        user_prompt = render_prompt(user_prompt, context)
        
        return system_prompt, user_prompt
