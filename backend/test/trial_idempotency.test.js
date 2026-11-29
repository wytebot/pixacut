import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
const schema=fs.readFileSync(new URL('../migrations/001_init.sql',import.meta.url),'utf8');
const implementation=fs.readFileSync(new URL('../src/entitlement.js',import.meta.url),'utf8');
const route=fs.readFileSync(new URL('../src/server.js',import.meta.url),'utf8');
test('trial schema records one successful result per project operation and category',()=>{
 assert.match(schema,/pixcut_trial_operation_usage/);
 assert.match(schema,/PRIMARY KEY\(uid, project_id, operation_id, feature\)/);
 assert.match(schema,/grant_token TEXT/);
});
test('trial consumption checks prior operation before spending and requires server signing secret',()=>{
 assert.match(implementation,/SELECT use_number,trial_available,grant_token FROM pixcut_trial_operation_usage/);
 assert.match(implementation,/idempotent:true/);
 assert.match(route,/if\(!pepper\|\|!secret\)return res\.status\(503\)/);
});
