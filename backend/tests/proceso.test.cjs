// Proceso Prolog aislado: ocupación, fallos, respuestas inválidas y limpieza tras timeout.
const assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),net=require('node:net');
const {spawn}=require('node:child_process');
const {once}=require('node:events');
async function main(){
 const root=path.resolve(__dirname,'../..');
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'whatif-process-contract-'));
 const runtime=path.join(dir,'runtime');fs.mkdirSync(runtime);
 const marker=path.join(dir,'running');
 const noLee=path.join(dir,'no-lee-stdin');
 const script=path.join(dir,'motor.pl');
 fs.writeFileSync(script,`:- use_module(library(http/json)).
:- initialization(main,main).
main :- getenv('WHATIF_TEST_NO_READ',M),(exists_file(M)->sleep(90);true),json_read_dict(current_input,P),prueba(P.presupuesto).
prueba(1001) :- !,getenv('WHATIF_TEST_MARKER',M),setup_call_cleanup(open(M,write,S),write(S,running),close(S)),sleep(3),resultado.
prueba(1002) :- !.
prueba(1003) :- !,write('null').
prueba(1004) :- !,write('[]').
prueba(1005) :- !,write('{invalido').
prueba(1006) :- !,write('{}').
prueba(1007) :- !,format(user_error,'Error del motor de prueba',[]),halt(2).
prueba(1008) :- !,format(user_error,'Time limit exceeded',[]),halt(2).
prueba(1009) :- !,resultado,write(' basura').
prueba(1010) :- !,sleep(90),resultado.
prueba(1011) :- !,write('{"alternativas":[null],"productos":[],"costo":750,"posible":false}').
prueba(1012) :- !,write('{"alternativas":[{}],"productos":[],"costo":750,"posible":false}').
prueba(1013) :- !,write('{"alternativas":[],"productos":[null],"costo":750,"posible":false}').
prueba(1014) :- !,write('{"alternativas":[],"productos":[],"costo":-1,"posible":false}').
prueba(1015) :- !,write('{"alternativas":[{"costo":1,"productos":[],"asignaciones":[null]}],"productos":[],"costo":750,"posible":false}').
prueba(1016) :- !,write('{"alternativas":[],"productos":[],"costo":750,"posible":false,"ampliacion":{}}').
prueba(1017) :- !,write('{"alternativas":[],"productos":[],"costo":750,"posible":false,"pareto":[null]}').
prueba(1018) :- !,write('{"alternativas":[],"productos":[{"producto":"comida","nombre":"Comida","unidad":"kg","categoria":"comida","cantidad":-1,"subtotal":100}],"costo":750,"posible":false}').
prueba(1019) :- !,write('{"alternativas":[],"productos":[],"costo":750,"posible":false,"coberturaParcial":{"productos":[],"costo":"750"}}').
prueba(1020) :- !,write('{"alternativas":[],"productos":[],"costo":750,"posible":false,"siguienteOpcion":[]}').
prueba(1021) :- !,write('{"alternativas":[],"productos":[],"costo":1e309,"posible":false}').
prueba(1022) :- !,set_stream(user_error,encoding(octet)),put_code(user_error,233),halt(2).
prueba(1023) :- !,set_stream(user_error,encoding(octet)),put_code(user_error,233),format(user_error,' Time limit exceeded',[]),halt(2).
prueba(1024) :- !,set_stream(user_output,encoding(octet)),write('{"alternativas":[],"productos":[],"costo":750,"posible":false,"extra":"'),put_code(233),write('"}').
prueba(_) :- resultado.
resultado :- json_write_dict(current_output,_{alternativas:[],productos:[],costo:750,posible:false}),nl.
`);
 const catalogo=[
  {id:'comida',nombre:'Comida',categoria:'comida',precio:1000,porciones:4,unidad:'kg',sinGluten:true,alcohol:false,dieta:'vegano',paso:0.25},
  {id:'agua',nombre:'Agua',categoria:'bebida',precio:500,porciones:4,unidad:'botella',sinGluten:true,alcohol:false,dieta:'vegano',paso:1}
 ];
 const archivo=path.join(dir,'catalogo.json');fs.writeFileSync(archivo,JSON.stringify(catalogo));
 const listener=net.createServer();await new Promise(r=>listener.listen(0,'127.0.0.1',r));
 const port=listener.address().port;await new Promise(r=>listener.close(r));const base='http://127.0.0.1:'+port;
 const javaPath=process.env.JAVA_EXECUTABLE||(process.env.JAVA_HOME?path.join(process.env.JAVA_HOME,'bin',process.platform==='win32'?'java.exe':'java'):'java');
 const java=spawn(javaPath,['-Djava.io.tmpdir='+runtime,'-jar',path.join(root,'backend/target/whatif-0.1.0.jar'),'--server.port='+port,'--logging.level.root=WARN'],{
  cwd:path.join(root,'backend'),windowsHide:true,env:{...process.env,CATALOGO_PATH:archivo,PROLOG_SCRIPT:script,PROLOG_EXECUTABLE:process.env.PROLOG_EXECUTABLE||'swipl',WHATIF_TEST_MARKER:marker,WHATIF_TEST_NO_READ:noLee},stdio:['ignore','pipe','pipe']});
 const stopped=once(java,'close');let logs='',spawnError;java.on('error',e=>{spawnError=e});java.stdout.on('data',d=>{logs=(logs+d).slice(-8000)});java.stderr.on('data',d=>{logs=(logs+d).slice(-8000)});
 try{
  let ready=false;
  for(let i=0;i<150;i++){if(spawnError)throw spawnError;if(java.exitCode!==null)throw Error(logs);try{ready=(await fetch(base+'/api/salud')).ok}catch{}if(ready)break;await new Promise(r=>setTimeout(r,100))}
  assert.ok(ready,'API no inició: '+logs);let checks=0;
  async function request(presupuesto,status){
   const r=await fetch(base+'/api/pedidos/evaluar',{method:'POST',headers:{'Content-Type':'application/json'},signal:AbortSignal.timeout(60000),body:JSON.stringify({personas:1,presupuesto,items:[{producto:'comida',cantidad:0.25},{producto:'agua',cantidad:1}]})});
   const data=await r.json();assert.equal(r.status,status,JSON.stringify(data));
   if(status>=400)assert.ok(typeof data.message==='string'&&data.message.length>10);
   checks++;return data;
  }
  function sinArchivosDeConsulta(){assert.deepEqual(fs.readdirSync(runtime).filter(x=>x.startsWith('whatif-')),[],'Quedaron archivos temporales del motor');}
  const primera=request(1001,200);
  for(let i=0;i<100&&!fs.existsSync(marker);i++)await new Promise(r=>setTimeout(r,20));
  assert.ok(fs.existsSync(marker),'El motor no inició la consulta de prueba');
  await Promise.all(Array.from({length:4},()=>request(1000,429)));
  await primera;sinArchivosDeConsulta();
  for(const [presupuesto,status] of [[1002,502],[1003,502],[1004,502],[1005,502],[1006,502],[1007,502],[1008,504],[1009,502],[1011,502],[1012,502],[1013,502],[1014,502],[1015,502],[1016,502],[1017,502],[1018,502],[1019,502],[1020,502],[1021,502],[1022,502],[1023,504],[1024,502]]){
   await request(presupuesto,status);sinArchivosDeConsulta();
   await request(1000,200);sinArchivosDeConsulta();
  }
  console.log('OK: concurrencia, fallos y respuestas inválidas; comprobando el límite real de 50 segundos.');
  // Más que la capacidad de la pipe: antes el write a stdin se bloqueaba antes de iniciar waitFor.
  const amplio=[...catalogo,...Array.from({length:1200},(_,n)=>({...catalogo[0],id:'extra_'+n,nombre:'Producto adicional '+n}))];
  fs.writeFileSync(archivo,JSON.stringify(amplio));fs.writeFileSync(noLee,'no leer');
  const inicio=performance.now();await request(1010,504);
  assert.ok(performance.now()-inicio<56000,'El límite incluye la entrega de la entrada al motor');
  fs.unlinkSync(noLee);fs.writeFileSync(archivo,JSON.stringify(catalogo));sinArchivosDeConsulta();
  await request(1000,200);sinArchivosDeConsulta();
  console.log('OK: '+checks+' verificaciones del proceso, consulta ocupada sin cola, salida inválida, timeout, recuperación y archivos temporales eliminados.');
 }finally{
  if(java.exitCode===null)java.kill();await stopped;
  assert.ok(path.resolve(dir).startsWith(path.resolve(os.tmpdir())+path.sep)&&path.basename(dir).startsWith('whatif-process-contract-'));
  fs.rmSync(dir,{recursive:true,force:true});
 }
}
main().catch(e=>{console.error(e);process.exitCode=1});