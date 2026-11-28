// Fails the build early when the installed app would ship without a usable server address.
const base=(process.env.PIX_API_BASE_URL||'').trim();
if(!base){console.error('PIX_API_BASE_URL is not set. The installed app needs your server address, e.g. https://api.example.com');process.exit(1);}
let u;try{u=new URL(base);}catch{console.error('PIX_API_BASE_URL is not a valid URL: '+base);process.exit(1);}
if(u.protocol!=='https:'){console.error('PIX_API_BASE_URL must use https:// (cleartext traffic is disabled in the app).');process.exit(1);}
if(/^(localhost|127\.|10\.|192\.168\.)/.test(u.hostname)){console.error('PIX_API_BASE_URL points at a local address; a phone cannot reach it: '+u.hostname);process.exit(1);}
console.log('API base OK: '+u.origin);
