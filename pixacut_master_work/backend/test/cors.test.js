import test from 'node:test';
import assert from 'node:assert/strict';
import {corsOptions,parseOrigins,CORS_METHODS} from '../src/cors.js';

const origins=parseOrigins('https://localhost, capacitor://localhost ,');
const check=(o)=>new Promise(res=>corsOptions(origins).origin(o,(err,ok)=>res({err,ok})));

test('parseOrigins trims and drops empties',()=>assert.deepEqual(origins,['https://localhost','capacitor://localhost']));
test('Capacitor Android origin is allowed',async()=>assert.equal((await check('https://localhost')).ok,true));
test('Capacitor iOS origin is allowed',async()=>assert.equal((await check('capacitor://localhost')).ok,true));
test('requests without an Origin header are allowed',async()=>assert.equal((await check(undefined)).ok,true));
test('unknown origins are denied',async()=>{const r=await check('https://evil.example');assert.ok(r.err);assert.notEqual(r.ok,true);});
test('DELETE and OPTIONS are allowed for media deletion preflight',()=>{assert.ok(CORS_METHODS.includes('DELETE'));assert.ok(CORS_METHODS.includes('OPTIONS'));});
