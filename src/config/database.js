require('dotenv').config();
const { Sequelize } = require('sequelize');

function getDatabaseConfig(env = process.env) {
  const common = { dialect: 'mysql', logging: false, define: { underscored: true, timestamps: true, createdAt: 'created_at', updatedAt: 'updated_at' } };
  if (env.ALLOW_TEST_DB_WRITE === 'true') return { ...getApprovedTestConfig(env), define: common.define };
  return { ...common, host: env.DB_HOST, port: Number(env.DB_PORT || 3306), database: env.DB_NAME, username: env.DB_USER, password: env.DB_PASSWORD || '', dialectOptions: env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL === 'true' ? { allowPublicKeyRetrieval: true } : undefined };
}

function getApprovedTestConfig(env = process.env) {
  if (!['test', 'production'].includes(env.NODE_ENV) || env.ALLOW_TEST_DB_WRITE !== 'true') throw new Error('Test DB writes require explicit isolated-target opt-in');
  if (env.TEST_DB_NAME !== 'd5_barracks_test' || !env.TEST_DB_HOST || !env.TEST_DB_USER || !env.TEST_DB_PASSWORD) throw new Error('Approved test DB identity and credentials are required');
  if (!['db', '127.0.0.1', 'localhost'].includes(env.TEST_DB_HOST)) throw new Error('Test DB host is not an approved local/test target');
  if (env.TEST_DB_HOST === 'db' && env.TEST_DB_EXPECTED_SERVER !== 'd5-barracks-test-mysql-rotated') throw new Error('Container test target requires explicit server identity');
  if (env.NODE_ENV === 'production' && env.TEST_DB_HOST !== 'db') throw new Error('Production-mode test writer is limited to the isolated Compose DB');
  const port = Number(env.TEST_DB_PORT || 3306);
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Invalid approved test DB port');
  return { host: env.TEST_DB_HOST, port, database: env.TEST_DB_NAME, username: env.TEST_DB_USER, password: env.TEST_DB_PASSWORD, dialect: 'mysql', logging: false,
    dialectOptions: { allowPublicKeyRetrieval: true },
    hooks: { afterConnect: connection => new Promise((resolve, reject) => connection.query('SELECT DATABASE() AS db, @@hostname AS host, @@port AS port', (error, rows) => {
      const row = rows?.[0];
      if (error || row?.db !== env.TEST_DB_NAME || String(row?.host).toLowerCase() !== env.TEST_DB_EXPECTED_SERVER.toLowerCase() || Number(row?.port) !== port) return reject(new Error('Refusing DB connection: actual connection identity did not match approved test target'));
      resolve();
    })) } };
}

const config = {
  development: { username: '', password: '', database: '', host: '', port: 3306, dialect: 'mysql', logging: false },
  test: (() => { try { return { ...getApprovedTestConfig(), define: { underscored: true, timestamps: true, createdAt: 'created_at', updatedAt: 'updated_at' } }; } catch { return { username: '', password: '', database: '', host: '', port: 3306, dialect: 'mysql', logging: false }; } })(),
  production: { username: '', password: '', database: '', host: '', port: 3306, dialect: 'mysql', logging: false },
};
let sequelize;
function getSequelize() { if (!sequelize) sequelize = new Sequelize(getDatabaseConfig()); return sequelize; }
config.test = (() => { try { return { ...getApprovedTestConfig(), define: { underscored: true, timestamps: true, createdAt: 'created_at', updatedAt: 'updated_at' } }; } catch { return config.test; } })();
module.exports = config;
module.exports.getDatabaseConfig = getDatabaseConfig;
module.exports.getApprovedTestConfig = getApprovedTestConfig;
module.exports.getSequelize = getSequelize;
