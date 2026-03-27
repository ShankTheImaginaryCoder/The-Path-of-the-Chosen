import hashlib
import hmac
from typing import Union, Literal

def sha256_hash(data: Union[str, bytes]) -> str:
    """Generate SHA-256 hash of input data"""
    if isinstance(data, str):
        data = data.encode()
    return hashlib.sha256(data).hexdigest()

def hmac_sha256(key: Union[str, bytes], message: Union[str, bytes]) -> str:
    """Generate HMAC-SHA256 hash"""
    if isinstance(key, str):
        key = key.encode()
    if isinstance(message, str):
        message = message.encode()
    return hmac.new(key, message, hashlib.sha256).hexdigest()

def hash_data(
    data: Union[str, bytes],
    method: Literal["sha256", "hmac"] = "sha256",
    key: Union[str, bytes, None] = None
) -> str:
    """
    Hash data using specified method.
    
    Args:
        data: The data to hash (string or bytes)
        method: Hashing method to use ("sha256" or "hmac"). Defaults to "sha256"
        key: Secret key for HMAC. Required if method is "hmac"
    
    Returns:
        Hexadecimal hash string
    
    Raises:
        ValueError: If HMAC method is selected but no key is provided
    """
    if method == "sha256":
        return sha256_hash(data)
    elif method == "hmac":
        if key is None:
            raise ValueError("Key is required for HMAC hashing")
        return hmac_sha256(key, data)
    else:
        raise ValueError(f"Unknown hashing method: {method}")
