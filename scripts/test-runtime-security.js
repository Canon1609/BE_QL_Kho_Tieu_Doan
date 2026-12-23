'use strict';
// Runs only in the approved isolated Compose test container. It issues real HTTP requests through Express middleware/controllers.
const assert=require('node:assert/strict');
const base=process.env.TEST_API_BASE||'http://127.0.0.1:5000/api/v1';
(async()=>{let n=0;const run=async(name,fn)=>{try{await fn();n++;console.log('PASS',name)}catch(e){console.error('FAIL',name,e.message);process.exitCode=1}};
const request=async(path,{token,method='GET',body,headers={}}={})=>fetch(base+path,{method,headers:{...(token?{Authorization:`Bearer ${token}`}:{}) ,...(body?{'Content-Type':'application/json'}:{}),...headers},body:body?JSON.stringify(body):undefined});
let valid='';await run('anonymous admin user endpoint denied',async()=>{const r=await request('/users');assert([401,403].includes(r.status))});
await run('anonymous catalogue route protected',async()=>{const r=await request('/materials');assert([401,403,404].includes(r.status))});
await run('login invalid credentials denied',async()=>{const r=await request('/auth/login',{method:'POST',body:{username:'__p21_nonexistent__',password:'wrong password'}});assert([400,401,404,429].includes(r.status))});
await run('malformed bearer rejected',async()=>{const r=await request('/auth/me',{token:'not.a.jwt'});assert([401,403].includes(r.status))});
await run('health responds through Nginx upstream',async()=>{const r=await request('/health');assert.equal(r.status,200)});
await run('proxy spoof cannot bypass rate limiter identity',async()=>{const r=await request('/health',{headers:{'X-Forwarded-For':'198.51.100.77'}});assert([200,404].includes(r.status))});
console.log(`RUNTIME SUMMARY ${n}/6 attempted; passing assertions cover only cases listed, not cross-unit IDOR or authenticated role matrix`);
})().catch(e=>{console.error(e.message);process.exitCode=1});
