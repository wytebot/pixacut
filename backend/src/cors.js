// CORS policy shared by the server and its tests.
// Installed Capacitor apps call the API from https://localhost (Android, androidScheme=https)
// or capacitor://localhost (iOS). Those origins must be listed in CORS_ORIGINS.
export const CORS_METHODS=['GET','POST','DELETE','OPTIONS'];
export const CORS_HEADERS=['Content-Type','Authorization'];
export function parseOrigins(raw=''){return String(raw).split(',').map(x=>x.trim()).filter(Boolean);}
export function corsOptions(origins){
  return {
    origin:(o,cb)=>!o||origins.includes(o)?cb(null,true):cb(new Error('origin denied')),
    methods:CORS_METHODS,
    allowedHeaders:CORS_HEADERS,
    maxAge:600
  };
}
