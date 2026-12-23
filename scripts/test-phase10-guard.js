'use strict';
const assert=require('node:assert/strict');
const {getApprovedTestConfig}=require('../src/config/database');
const {spawnSync}=require('node:child_process');
const source=require('node:fs').readFileSync(require.resolve('./db-cli-safe'),'utf8');
const base={NODE_ENV:'production',ALLOW_TEST_DB_WRITE:'true',TEST_DB_HOST:'db',TEST_DB_PORT:'3306',TEST_DB_NAME:'d5_barracks_test',TEST_DB_USER:'d5_test',TEST_DB_PASSWORD:'synthetic-only',TEST_DB_EXPECTED_SERVER:'d5-barracks-test-mysql-rotated'};
const cases=[['approved isolated target',base,true],['missing host',{...base,TEST_DB_HOST:''},false],['wrong DB',{...base,TEST_DB_NAME:'warehouse'},false],['wrong server',{...base,TEST_DB_EXPECTED_SERVER:'TRANQUOCANH'},false],['no write opt-in',{...base,ALLOW_TEST_DB_WRITE:'false'},false],['invalid port',{...base,TEST_DB_PORT:'bad'},false],['production host not db',{...base,TEST_DB_HOST:'localhost'},false]];
let fails=0;for(const [n,e,ok] of cases){try{const c=getApprovedTestConfig(e);assert.equal(ok,true);assert.equal(c.database,'d5_barracks_test');assert.equal(typeof c.hooks.afterConnect,'function');console.log('PASS',n)}catch(err){if(ok){fails++;console.error('FAIL',n,err.message)}else console.log('PASS',n,'rejected')}}
const probe=e=>spawnSync(process.execPath,['-e',"require('./scripts/test-db-guard')"],{cwd:require('node:path').resolve(__dirname,'..'),env:{...process.env,...e},encoding:'utf8'});
for(const [name,e,ok] of [['writer accepts test target',base,true],['writer rejects development',{...base,NODE_ENV:'development'},false],['writer rejects unset opt-in',{...base,ALLOW_TEST_DB_WRITE:'false'},false]]){const r=probe(e);if((r.status===0)===ok)console.log('PASS',name);else{fails++;console.error('FAIL',name)}}
if(!source.includes('getApprovedTestConfig')||!source.includes("'--env','test'")) {fails++;console.error('FAIL safe CLI source contract')} else console.log('PASS safe CLI config/explicit test env');
if(/\.sync\(|sync\(\{\s*alter/.test(source)){fails++;console.error('FAIL unsafe sync')}else console.log('PASS no sync/alter');
console.log(`SUMMARY ${cases.length+5-fails}/${cases.length+5}`);if(fails)process.exitCode=1;
