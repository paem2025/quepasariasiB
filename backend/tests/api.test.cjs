// Contrato HTTP con un proceso y un catálogo temporales; nunca toca datos/catalogo.json.
const assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),net=require('node:net');
const {spawn}=require('node:child_process');
const {once}=require('node:events');
async function main(){
 const root=path.resolve(__dirname,'../..'),dir=fs.mkdtempSync(path.join(os.tmpdir(),'whatif-api-contract-'));
 const catalogo=[
  {id:'comida',nombre:'Comida',categoria:'comida',precio:1000,porciones:4,unidad:'kg',sinGluten:true,alcohol:false,dieta:'vegano',paso:0.25},
  {id:'agua',nombre:'Agua',categoria:'bebida',precio:500,porciones:4,unidad:'botella',sinGluten:true,alcohol:false,dieta:'vegano',paso:1}
 ];
 const archivo=path.join(dir,'catalogo.json');fs.writeFileSync(archivo,JSON.stringify(catalogo));
 const listener=net.createServer();await new Promise(r=>listener.listen(0,'127.0.0.1',r));
 const port=listener.address().port;await new Promise(r=>listener.close(r));const base='http://127.0.0.1:'+port;
 const javaPath=process.env.JAVA_EXECUTABLE||(process.env.JAVA_HOME?path.join(process.env.JAVA_HOME,'bin',process.platform==='win32'?'java.exe':'java'):'java');
 const swipl=process.env.PROLOG_EXECUTABLE||'swipl';
 const java=spawn(javaPath,['-jar',path.join(root,'backend/target/whatif-0.1.0.jar'),'--server.port='+port,'--logging.level.root=WARN'],{
  cwd:path.join(root,'backend'),windowsHide:true,env:{...process.env,CATALOGO_PATH:archivo,PROLOG_SCRIPT:path.join(root,'prolog/principal.pl'),PROLOG_EXECUTABLE:swipl},stdio:['ignore','pipe','pipe']});
 const stopped=once(java,'close');let logs='',spawnError;java.on('error',e=>{spawnError=e});java.stdout.on('data',d=>{logs=(logs+d).slice(-8000)});java.stderr.on('data',d=>{logs=(logs+d).slice(-8000)});
 try{
  let ready=false;
  for(let i=0;i<150;i++){if(spawnError)throw spawnError;if(java.exitCode!==null)throw Error(logs);try{ready=(await fetch(base+'/api/salud')).ok}catch{}if(ready)break;await new Promise(r=>setTimeout(r,100))}
  assert.ok(ready,'API no inició: '+logs);
  const catResponse=await fetch(base+'/api/catalogo');assert.equal(catResponse.status,200);const version=catResponse.headers.get('X-Catalogo-Version');
  const p={personas:1,presupuesto:2000,sinGluten:false,permitirQuitar:true,items:[{producto:'comida',cantidad:0.25,fijo:false},{producto:'agua',cantidad:1,fijo:false}],invitados:[],versionCatalogo:version,criterio:'costo',maxCambios:null};
  let checks=0;
  async function request(route,body,status,method='POST'){
   const r=await fetch(base+route,{method,headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
   const d=await r.json();assert.equal(r.status,status,JSON.stringify(d));
   if(status>=400)assert.ok(typeof d.message==='string'&&d.message.length>10,'Falta explicación del error');
   checks++;return {data:d,response:r};
  }
  // El contrato JSON no debe aceptar dos valores contradictorios para un campo ni cuerpos concatenados.
  for(const body of [JSON.stringify(p)+' {}', JSON.stringify(p).replace('"presupuesto":2000','"presupuesto":1,"presupuesto":2000')]){
   const r=await fetch(base+'/api/pedidos/evaluar',{method:'POST',headers:{'Content-Type':'application/json'},body});
   const d=await r.json();assert.equal(r.status,400,'JSON ambiguo aceptado: '+JSON.stringify(d));assert.equal(typeof d.message,'string');checks++;
  }
  const ok=await request('/api/pedidos/evaluar',p,200);assert.equal(ok.data.alternativas[0].costo,750);
  await request('/api/pedidos/evaluar',{personas:1,presupuesto:2000,items:p.items.map(({producto,cantidad})=>({producto,cantidad}))},200);
  assert.ok(ok.data.traza?.pasos?.length);assert.ok(ok.data.trazaTecnica?.eventos?.length);
  for(const [field,value] of [['personas',1.5],['personas',null],['presupuesto',2000.5],['presupuesto',null],['maxCambios',1.5],['maxCambios',-1],['personas',0],['personas',21],['criterio','desconocido']]){
   await request('/api/pedidos/evaluar',{...p,[field]:value},400);
  }
  for(const items of [[],[...p.items,p.items[0]],[{...p.items[0],cantidad:0}], [{...p.items[0],cantidad:0.1}], [{...p.items[0],cantidad:1e-8}], [{...p.items[0],cantidad:0.2500001}], [{...p.items[0],cantidad:0.24999999}], [{...p.items[0],producto:'inexistente'}]]){
   await request('/api/pedidos/evaluar',{...p,items},400);
  }
  const desactualizado=await request('/api/pedidos/evaluar',{...p,versionCatalogo:'vieja'},409);assert.match(desactualizado.data.message,/Recargá la página/);
  const g={nombre:'Paul',dieta:'vegano',gustos:{comida:'prefiere'}};
  const reparto=await request('/api/pedidos/evaluar',{...p,invitados:[g]},200);assert.equal(reparto.data.alternativas[0].asignaciones[0].nombre,'Paul');
  for(const invitados of [[g,g],[{...g,gustos:{}}],[{...g,gustos:{comida:'rechaza'}}],[{...g,nombre:''}]]){
   await request('/api/pedidos/evaluar',{...p,invitados},400);
  }
  for(const [field,value] of [['precio',1000.99],['precio',null],['porciones',1.5],['porciones',null],['paso',0.3]]){
   await request('/api/catalogo',{version,productos:[{...catalogo[0],[field]:value},catalogo[1]]},400,'PUT');
  }
  for(const productos of [[],[catalogo[0]],[catalogo[1]], [...catalogo,catalogo[0]]]){
   await request('/api/catalogo',{version,productos},400,'PUT');
  }
  const actualizado=await request('/api/catalogo',{version,productos:[{...catalogo[0],precio:1200},catalogo[1]]},200,'PUT');
  assert.notEqual(actualizado.response.headers.get('X-Catalogo-Version'),version);
  await request('/api/catalogo',{version,productos:catalogo},409,'PUT');
  await request('/api/pedidos/evaluar',p,409);
  assert.equal(JSON.parse(fs.readFileSync(archivo,'utf8'))[0].precio,1200);
  const nuevaVersion=actualizado.response.headers.get('X-Catalogo-Version');
  const ediciones=await Promise.all([1300,1400].map(precio=>fetch(base+'/api/catalogo',{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify({version:nuevaVersion,productos:[{...catalogo[0],precio},catalogo[1]]})})));
  assert.deepEqual(ediciones.map(r=>r.status).sort(),[200,409],'Dos ediciones simultáneas no pueden sobrescribirse');
  const ganadora=await ediciones.find(r=>r.status===200).json();
  assert.deepEqual(JSON.parse(fs.readFileSync(archivo,'utf8')),ganadora);
  assert.deepEqual(fs.readdirSync(dir).filter(n=>n.endsWith('.tmp')),[],'Quedó una escritura temporal del catálogo');
  checks+=2;
  // Los archivos de catálogo externos o antiguos también deben validarse al leer.
  const guardado=fs.readFileSync(archivo);
  const corruptos=['null','[null]',JSON.stringify([{...catalogo[0],paso:0},catalogo[1]]),JSON.stringify([{...catalogo[0],precio:-1},catalogo[1]]),JSON.stringify([catalogo[0],catalogo[0],catalogo[1]]),JSON.stringify([catalogo[0]]),JSON.stringify(catalogo)+' []'];
  for(const corrupto of corruptos){
   fs.writeFileSync(archivo,corrupto);
   for(const route of ['/api/catalogo','/api/pedidos/evaluar']){
    const r=await fetch(base+route,route.includes('evaluar')?{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({...p,versionCatalogo:undefined})}:{});
    const d=await r.json();assert.equal(r.status,503,'Catálogo inválido no rechazado: '+corrupto+' '+JSON.stringify(d));assert.match(d.message,/catálogo|catalogo/);checks++;
   }
  }
  fs.writeFileSync(archivo,guardado);assert.equal((await fetch(base+'/api/catalogo')).status,200);checks++;
  console.log('OK: '+checks+' verificaciones HTTP, enteros sin truncar, cantidades fraccionarias, perfiles, traza y control de versión.');
 } finally {
  if(java.exitCode===null)java.kill();
  await stopped;
  // Solo se elimina el directorio temporal exacto creado por esta prueba.
  assert.ok(path.resolve(dir).startsWith(path.resolve(os.tmpdir())+path.sep)&&path.basename(dir).startsWith('whatif-api-contract-'));
  fs.rmSync(dir,{recursive:true,force:true});
 }
}
main().catch(e=>{console.error(e);process.exitCode=1});
