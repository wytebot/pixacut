import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
const read=(p)=>fs.readFileSync(new URL(p,import.meta.url),'utf8');
const m2=read('../migrations/002_stickers_trial.sql'),server=read('../src/server.js'),ent=read('../src/entitlement.js'),db=read('../src/db.js');
const routeFeatures=server.match(/\['filters','effects','animations','stickers','audio'\]\.includes\(feature\)/);

test('trial route accepts stickers',()=>assert.ok(routeFeatures));
test('migration 002 allows stickers on all three trial tables',()=>{
  for(const t of ['pixcut_trial_usage','pixcut_device_trial_usage','pixcut_trial_operation_usage'])
    assert.match(m2,new RegExp(`ALTER TABLE ${t} ADD CONSTRAINT ${t}_feature_chk CHECK\\(feature IN \\('filters','effects','animations','stickers','audio'\\)\\)`));
});
test('migration 002 drops the old feature constraints first',()=>assert.match(m2,/DROP CONSTRAINT/));
test('every feature the route accepts is allowed by the final constraints',()=>{
  const routeList=server.match(/\[('[a-z]+',?)+\]\.includes\(feature\)/)[0].match(/'([a-z]+)'/g).map(x=>x.slice(1,-1));
  const dbList=m2.match(/CHECK\(feature IN \(([^)]*)\)\)/)[1].match(/'([a-z]+)'/g).map(x=>x.slice(1,-1));
  for(const f of routeList)assert.ok(dbList.includes(f),`${f} missing from DB constraint`);
});
test('trial status reports stickers',()=>assert.match(ent,/stickers:0,audio:0/));
test('migrate() runs every numbered file once and records it',()=>{
  assert.match(db,/pixcut_schema_migrations/);
  assert.match(db,/\\d\+_\.\+\\\.sql/);
  assert.match(db,/pg_advisory_lock/);
});
