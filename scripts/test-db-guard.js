'use strict';
const {getApprovedTestConfig}=require('../src/config/database');
function assertTestWriterEnvironment(){if(process.env.ALLOW_TEST_DB_WRITE!=='true'||!['test','production'].includes(process.env.NODE_ENV))throw Error('explicit isolated test writer opt-in required');return getApprovedTestConfig(process.env)}
const approved=assertTestWriterEnvironment();
async function verifySequelize(s){if(!s||s.config.database!==approved.database||s.config.host!==approved.host||Number(s.config.port)!==approved.port)throw Error('Sequelize target mismatch');await s.authenticate();const [r]=await s.query('SELECT DATABASE() db,@@hostname host,@@port port');if(r[0].db!==approved.database||String(r[0].host).toLowerCase()!==process.env.TEST_DB_EXPECTED_SERVER.toLowerCase()||Number(r[0].port)!==approved.port)throw Error('actual database identity mismatch')}
module.exports=verifySequelize;module.exports.assertTestWriterEnvironment=assertTestWriterEnvironment;
