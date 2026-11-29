import net from 'node:net';

export function validateProviderEndpoint(raw, allowedHosts) {
  let url;
  try { url = new URL(String(raw || '')); } catch { return { ok:false, code:'invalid_endpoint' }; }
  const host=url.hostname.toLowerCase();
  if (url.protocol !== 'https:' || url.username || url.password || url.hash || url.port && url.port !== '443') return { ok:false, code:'https_endpoint_required' };
  if (net.isIP(host) || host==='localhost' || host.endsWith('.localhost') || host.endsWith('.local')) return { ok:false, code:'provider_host_not_allowed' };
  if (!allowedHosts.includes(host)) return { ok:false, code:'provider_host_not_allowed' };
  if (!url.pathname || url.pathname==='/') return { ok:false, code:'provider_path_required' };
  return { ok:true,url };
}
export function extractProviderText(provider, payload) {
  if (provider==='anthropic') return payload?.content?.filter(x=>x?.type==='text').map(x=>x.text).join('\n') || '';
  return payload?.choices?.[0]?.message?.content ?? payload?.output_text ?? '';
}
