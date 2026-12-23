'use strict';
const { spawnSync } = require('node:child_process');
const { Sequelize } = require('sequelize');
const { getApprovedTestConfig } = require('../src/config/database');
async function main() {
  const args=process.argv.slice(2);
  if(!args.length||args.some(a=>['--url','--env','--config'].includes(a)||/^--(url|env|config)=/.test(a))) throw new Error('CLI target override refused');
  if(process.env.ALLOW_TEST_DB_WRITE!=='true'||!['test','production'].includes(process.env.NODE_ENV)) throw new Error('Explicit isolated DB opt-in required');
  const cfg=getApprovedTestConfig(process.env); const db=new Sequelize(cfg); try{await db.authenticate()}finally{await db.close()}
  const cli=require.resolve('sequelize-cli/package.json',{paths:[process.cwd()]}).replace(/package\.json$/, 'lib/sequelize');
  const dir=require('node:fs').mkdtempSync(require('node:path').join(require('node:os').tmpdir(),'d5-cli-')); const conf=require('node:path').join(dir,'config.js');
  require('node:fs').writeFileSync(conf,`const c=require(${JSON.stringify(require.resolve('../src/config/database'))});module.exports={test:c.test,development:c.test,production:c.test};`);
  const r=spawnSync(process.execPath,[cli,...args,'--env','test','--config',conf],{stdio:'inherit',env:{...process.env,NODE_ENV:'test'}});
  require('node:fs').rmSync(dir,{recursive:true,force:true}); if(r.error)throw r.error; process.exitCode=r.status||0;
}
main().catch(e=>{console.error(`Safe DB CLI refused/failed: ${e.message}`);process.exitCode=1});
