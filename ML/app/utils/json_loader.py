import json
from pathlib import Path
from typing import Any, Dict

def load_json(file_path: str) -> Dict[str, Any]:
    """Load JSON file and return as dictionary"""
    with open(file_path, 'r', encoding='utf-8') as f:
        return json.load(f)

def save_json(data: Dict[str, Any], file_path: str, indent: int = 2) -> None:
    """Save dictionary as JSON file"""
    Path(file_path).parent.mkdir(parents=True, exist_ok=True)
    with open(file_path, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=indent)
