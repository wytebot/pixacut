import admin from 'firebase-admin';
let initialized=false;
export function firebase(){if(!initialized){const raw=process.env.FIREBASE_SERVICE_ACCOUNT_JSON;if(!raw)throw new Error('Firebase Admin credentials missing');admin.initializeApp({credential:admin.credential.cert(JSON.parse(raw))});initialized=true;}return admin;}
export async function requireAuth(req,res,next){try{const h=req.headers.authorization||'';if(!h.startsWith('Bearer '))return res.status(401).json({error:'auth_required'});const decoded=await firebase().auth().verifyIdToken(h.slice(7),true);req.user={uid:decoded.uid,email:decoded.email||null};next();}catch{return res.status(401).json({error:'invalid_token'});}}
