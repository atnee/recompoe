/* Recompõe: funciona offline e mostra os lembretes de água */
const CACHE='recompoe-v11';
const CORE=['./','index.html','manifest.webmanifest','lib/pdf.min.js','lib/pdf.worker.min.js','lib/supabase.js','config.js','icons/icon-192.png','icons/icon-512.png','icons/apple-touch-icon.png','lib/fonts/archivo.woff2','lib/fonts/big-shoulders.woff2'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(CACHE).then(c=>c.addAll(CORE.map(u=>new Request(u,{cache:'reload'})))));self.skipWaiting()});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{const r=e.request;if(r.method!=='GET')return;
  const url=new URL(r.url);
  // página: rede primeiro (pega atualizações), cache se offline
  if(r.mode==='navigate'){e.respondWith(fetch(r,{cache:'no-store'}).then(res=>{const cp=res.clone();caches.open(CACHE).then(c=>c.put('index.html',cp));return res}).catch(()=>caches.match('index.html')));return}
  // configuração da nuvem: rede primeiro, para mudanças chegarem sem trocar a versão
  if(url.origin===location.origin&&url.pathname.endsWith('/config.js')){e.respondWith(fetch(r,{cache:'no-store'}).then(res=>{const cp=res.clone();caches.open(CACHE).then(c=>c.put(r,cp));return res}).catch(()=>caches.match(r)));return}
  // resto (scripts, ícones, fontes do Google): cache primeiro
  e.respondWith(caches.match(r).then(hit=>hit||fetch(r).then(res=>{if(res.ok&&(url.origin===location.origin||/fonts\.(googleapis|gstatic)\.com$/.test(url.hostname))){const cp=res.clone();caches.open(CACHE).then(c=>c.put(r,cp))}return res})))});
self.addEventListener('notificationclick',e=>{const n=e.notification,treino=n.tag==='treino';
  if(treino&&e.action){e.waitUntil(self.clients.matchAll({type:'window',includeUncontrolled:true}).then(cs=>{if(cs.length){cs.forEach(c=>c.postMessage({type:'treino',action:e.action}))}else return self.clients.openWindow('./#treinar')}));return}
  n.close();e.waitUntil(self.clients.matchAll({type:'window',includeUncontrolled:true}).then(cs=>cs.length?cs[0].focus():self.clients.openWindow(treino?'./#treinar':'./#diario')))});
