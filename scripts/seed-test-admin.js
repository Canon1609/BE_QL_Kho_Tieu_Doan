'use strict';
// Test-only account bootstrap: generate random password in-process, write privately outside repo.
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),crypto=require('node:crypto'),{spawnSync}=require('node:child_process');
if(process.env.NODE_ENV!=='production'||process.env.ALLOW_TEST_DB_WRITE!=='true'||process.env.TEST_DB_NAME!=='d5_barracks_test')throw Error('Refusing: explicit isolated test DB required');
const password=crypto.randomBytes(24).toString('base64url');
const envPath=path.join(os.tmpdir(),`d5-test-admin-${crypto.randomBytes(12).toString('hex')}.env`);
fs.writeFileSync(envPath,`INITIAL_ADMIN_PASSWORD=${password}\n`,{mode:0o600,flag:'wx'});
try{const r=spawnSync(process.execPath,[require.resolve('sequelize-cli/lib/sequelize'), 'db:seed:all','--env','test','--config',(()=>{const d=fs.mkdtempSync(path.join(os.tmpdir(),'d5-cfg-'));const f=path.join(d,'config.js');fs.writeFileSync(f,`const c=require(${JSON.stringify(require.resolve('../src/config/database'))});module.exports={test:c.test,development:c.test,production:c.test};`);return f})()],{stdio:'ignore',env:{...process.env,INITIAL_ADMIN_PASSWORD:password}});if(r.status!==0)throw Error('Seed process failed; details intentionally suppressed');const out=path.join(process.cwd(),'test-admin-credentials.txt');fs.writeFileSync(out,`username=admin\npassword=${password}\n`,{mode:0o600,flag:'wx'});console.log(`Test admin created; credentials stored privately at ${out}`);}finally{try{fs.unlinkSync(envPath)}catch{}}
