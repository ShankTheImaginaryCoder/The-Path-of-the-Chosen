const NodeCache = require('node-cache');
const crypto = require('crypto');
const logger = require('../utils/logger');

const REC_TTL = process.env.REC_TTL_SECONDS ? parseInt(process.env.REC_TTL_SECONDS) : 86400;

const cache = new NodeCache({
  stdTTL: REC_TTL,
  checkperiod: Math.floor(REC_TTL / 2),
  useClones: true
});

/**
 * Generate a deterministic cache key from an object.
 * Sorts keys so identical payloads always produce the same hash.
 */
function generateKey(prefix, obj) {
  const sorted = JSON.stringify(obj, Object.keys(obj).sort());
  const hash = crypto.createHash('md5').update(sorted).digest('hex');
  return `${prefix}:${hash}`;
}

function get(key) {
  const value = cache.get(key);
  if (value !== undefined) {
    logger.info('Cache hit', { key });
  }
  return value;
}

function set(key, value, ttl) {
  cache.set(key, value, ttl || REC_TTL);
  logger.info('Cache set', { key, ttl: ttl || REC_TTL });
}

function del(key) {
  cache.del(key);
}

function flush() {
  cache.flushAll();
}

module.exports = { generateKey, get, set, del, flush };
