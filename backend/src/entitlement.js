import crypto from 'node:crypto';
import {pool} from './db.js';

export async function ensureUser(user){
 await pool.query('INSERT INTO pixcut_users(uid,email) VALUES($1,$2) ON CONFLICT(uid) DO UPDATE SET email=EXCLUDED.email',[user.uid,user.email]);
 await pool.query('INSERT INTO pixcut_entitlements(uid) VALUES($1) ON CONFLICT DO NOTHING',[user.uid]);
}
export async function isPro(uid){
 const {rows}=await pool.query("SELECT pro_until,status FROM pixcut_entitlements WHERE uid=$1",[uid]);
 return rows[0]?.status==='active'&&rows[0]?.pro_until&&new Date(rows[0].pro_until)>new Date();
}
function signGrant(payload,secret){
 const encoded=Buffer.from(JSON.stringify(payload)).toString('base64url');
 return `${encoded}.${crypto.createHmac('sha256',secret).update(encoded).digest('base64url')}`;
}
/**
 * Atomic, idempotent trial consumption. The same project-operation retry returns
 * its original result and grant. Locking per user/device-feature serializes
 * concurrent requests so they cannot race past the 20-use ceiling.
 */
export async function consumeTrial(uid,feature,deviceHash,projectId,operationId,signingSecret){
 if(await isPro(uid))return {pro:true,used:0,remaining:null,trialAvailable:true};
 if(!deviceHash)throw new Error('device_hash_required');
 if(!projectId||!operationId)throw new Error('operation_identity_required');
 const client=await pool.connect();
 try{
  await client.query('BEGIN');
  await client.query('INSERT INTO pixcut_trial_usage(uid,feature,successful_uses) VALUES($1,$2,0) ON CONFLICT DO NOTHING',[uid,feature]);
  await client.query('INSERT INTO pixcut_device_trial_usage(device_hash,feature,successful_uses) VALUES($1,$2,0) ON CONFLICT DO NOTHING',[deviceHash,feature]);
  const u=await client.query('SELECT successful_uses FROM pixcut_trial_usage WHERE uid=$1 AND feature=$2 FOR UPDATE',[uid,feature]);
  const d=await client.query('SELECT successful_uses FROM pixcut_device_trial_usage WHERE device_hash=$1 AND feature=$2 FOR UPDATE',[deviceHash,feature]);
  const prior=await client.query('SELECT use_number,trial_available,grant_token FROM pixcut_trial_operation_usage WHERE uid=$1 AND project_id=$2 AND operation_id=$3 AND feature=$4',[uid,projectId,operationId,feature]);
  if(prior.rowCount){
   const row=prior.rows[0];const userUsed=Number(u.rows[0].successful_uses),deviceUsed=Number(d.rows[0].successful_uses);
   await client.query('COMMIT');
   return {pro:false,used:Number(row.use_number),remaining:Math.max(0,20-Math.max(userUsed,deviceUsed)),trialAvailable:row.trial_available,grant:row.grant_token||undefined,idempotent:true};
  }
  const userUsed=Number(u.rows[0].successful_uses),deviceUsed=Number(d.rows[0].successful_uses);
  if(userUsed>=20||deviceUsed>=20){
   const used=Math.max(userUsed,deviceUsed);
   await client.query('INSERT INTO pixcut_trial_operation_usage(uid,project_id,operation_id,feature,use_number,trial_available) VALUES($1,$2,$3,$4,$5,false)',[uid,projectId,operationId,feature,used]);
   await client.query('COMMIT');
   return {pro:false,used,remaining:0,trialAvailable:false};
  }
  const next=Math.max(userUsed,deviceUsed)+1;
  const grant=signingSecret?signGrant({uid,feature,used:next,projectId,operationId,deviceHash,issuedAt:Date.now()},signingSecret):null;
  await client.query('UPDATE pixcut_trial_usage SET successful_uses=$3,updated_at=now() WHERE uid=$1 AND feature=$2',[uid,feature,Math.min(20,next)]);
  await client.query('UPDATE pixcut_device_trial_usage SET successful_uses=$3,updated_at=now() WHERE device_hash=$1 AND feature=$2',[deviceHash,feature,Math.min(20,next)]);
  await client.query('INSERT INTO pixcut_trial_operation_usage(uid,project_id,operation_id,feature,use_number,trial_available,grant_token) VALUES($1,$2,$3,$4,$5,true,$6)',[uid,projectId,operationId,feature,next,grant]);
  if(grant){
   const tokenHash=crypto.createHash('sha256').update(grant).digest('hex');
   await client.query('INSERT INTO pixcut_trial_grants(token_hash,uid,project_id,operation_id,device_hash,feature,use_number) VALUES($1,$2,$3,$4,$5,$6,$7) ON CONFLICT DO NOTHING',[tokenHash,uid,projectId,operationId,deviceHash,feature,next]);
  }
  await client.query('COMMIT');
  return {pro:false,used:next,remaining:Math.max(0,20-next),trialAvailable:true,grant:grant||undefined};
 }catch(e){await client.query('ROLLBACK').catch(()=>{});throw e;}finally{client.release();}
}
export async function trialStatus(uid,deviceHash){
 const {rows}=await pool.query('SELECT feature,successful_uses FROM pixcut_trial_usage WHERE uid=$1',[uid]);
 const usage={filters:0,effects:0,animations:0,stickers:0,audio:0};rows.forEach(r=>usage[r.feature]=Number(r.successful_uses));
 if(deviceHash){const d=await pool.query('SELECT feature,successful_uses FROM pixcut_device_trial_usage WHERE device_hash=$1',[deviceHash]);d.rows.forEach(r=>usage[r.feature]=Math.max(usage[r.feature],Number(r.successful_uses)));}
 return {pro:await isPro(uid),usage,remaining:Object.fromEntries(Object.entries(usage).map(([k,v])=>[k,Math.max(0,20-v)]))};
}
