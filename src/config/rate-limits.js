'use strict';
const definitions = {
  RATE_GLOBAL_LIMIT: [600, 1, 100000], RATE_GLOBAL_WINDOW_MS: [60000, 1000, 3600000],
  RATE_USER_LIMIT: [300, 1, 100000], RATE_USER_WINDOW_MS: [60000, 1000, 3600000],
  RATE_LOGIN_TOTAL_LIMIT: [60, 1, 100000], RATE_LOGIN_FAILURE_LIMIT: [10, 1, 100000], RATE_LOGIN_ACCOUNT_LIMIT: [10, 1, 100000], RATE_LOGIN_FAILURE_ACCOUNT_IP_LIMIT: [10, 1, 100000], RATE_LOGIN_WINDOW_MS: [300000, 1000, 86400000],
  RATE_RECOVERY_LIMIT: [5, 1, 100000], RATE_RECOVERY_WINDOW_MS: [900000, 1000, 86400000],
  RATE_IMPORT_LIMIT: [10, 1, 100000], RATE_EXPORT_LIMIT: [20, 1, 100000], RATE_SPECIAL_WINDOW_MS: [60000, 1000, 3600000],
  RATE_HEALTH_LIMIT: [120, 1, 100000], RATE_HEALTH_WINDOW_MS: [60000, 1000, 3600000],
};
function number(env, key) { const [fallback, min, max] = definitions[key]; const raw = env[key]; const value = raw === undefined || raw === '' ? fallback : Number(raw); if (!Number.isSafeInteger(value) || value < min || value > max) throw new Error(`Invalid ${key}: expected integer ${min}..${max}`); return value; }
function getRateLimitConfig(env = process.env) { const v={}; for(const k of Object.keys(definitions))v[k]=number(env,k); return {globalLimit:v.RATE_GLOBAL_LIMIT,globalWindowMs:v.RATE_GLOBAL_WINDOW_MS,userLimit:v.RATE_USER_LIMIT,userWindowMs:v.RATE_USER_WINDOW_MS,loginTotalLimit:v.RATE_LOGIN_TOTAL_LIMIT,loginFailureLimit:v.RATE_LOGIN_FAILURE_LIMIT,loginFailureAccountLimit:v.RATE_LOGIN_ACCOUNT_LIMIT,loginFailureAccountIpLimit:v.RATE_LOGIN_FAILURE_ACCOUNT_IP_LIMIT,loginWindowMs:v.RATE_LOGIN_WINDOW_MS,recoveryLimit:v.RATE_RECOVERY_LIMIT,recoveryWindowMs:v.RATE_RECOVERY_WINDOW_MS,importLimit:v.RATE_IMPORT_LIMIT,exportLimit:v.RATE_EXPORT_LIMIT,specialWindowMs:v.RATE_SPECIAL_WINDOW_MS,healthLimit:v.RATE_HEALTH_LIMIT,healthWindowMs:v.RATE_HEALTH_WINDOW_MS}; }
module.exports={getRateLimitConfig};
