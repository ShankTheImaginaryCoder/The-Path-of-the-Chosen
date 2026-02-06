import hashlib
import hmac
from typing import Union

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
