from typing import Dict, Any
from pathlib import Path

def render_prompt(template: str, context: Dict[str, Any]) -> str:
    """Render a prompt template with context variables
    
    Args:
        template: Prompt template string with {placeholders}
        context: Dictionary of variables to substitute
    
    Returns:
        Rendered prompt string
    """
    return template.format(**context)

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
        
        # Format with context
        system_prompt = system_prompt.format(**context)
        user_prompt = user_prompt.format(**context)
        
        return system_prompt, user_prompt
