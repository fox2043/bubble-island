const cacheID='bubble-island-1.1.0-r1'
const root=new URL('./',self.location.href)
const included=['index.html','icon-180.png','icon-192.png','icon-512.png','manifest.webmanifest']
self.addEventListener('install',e=>e.waitUntil((async()=>{
  const c=await caches.open(cacheID)
  await c.addAll(included.map(name=>new Request(new URL(name,root),{cache:'reload'})))
  await self.skipWaiting()
})()))
self.addEventListener('activate',e=>e.waitUntil((async()=>{
  for(const name of await caches.keys())if(name.startsWith('bubble-island-')&&name!==cacheID)await caches.delete(name)
  await self.clients.claim()
})()))
self.addEventListener('fetch',e=>{
  const u=new URL(e.request.url)
  if(e.request.method!=='GET'||!u.href.startsWith(root.href))return
  const file=u.pathname.slice(root.pathname.length)||'index.html'
  if(!included.includes(file))return
  e.respondWith((async()=>{
    const c=await caches.open(cacheID)
    return await c.match(new URL(file,root).href)||fetch(e.request)
  })())
})
