// node tools/test-news-editor.cjs — 无额外依赖的导出兼容性检查
const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const path = require('node:path');
const root = path.join(__dirname, '..');
const html = fs.readFileSync(path.join(__dirname, 'news-editor.html'), 'utf8');
const elements = new Map();
function element() { return {value:'', files:[], children:[], append(...items){this.children.push(...items);},replaceChildren(){this.children=[];},setAttribute(){},removeAttribute(){},click(){}}; }
const sandbox = {console,TextEncoder,TextDecoder,Blob,URL,Uint8Array,DataView,atob,btoa,setTimeout:()=>0,clearTimeout(){},document:{getElementById(id){if(!elements.has(id))elements.set(id,element());return elements.get(id);},createElement:element},window:{addEventListener(){}}};
vm.createContext(sandbox);
const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];
new vm.Script(script);
vm.runInContext(script,sandbox);
sandbox.listSource=fs.readFileSync(path.join(root,'news.html'),'utf8');
sandbox.detailSource=fs.readFileSync(path.join(root,'news-detail.html'),'utf8');
vm.runInContext(`
const oldList=database(listSource,'NEWS_LIST').value, oldData=database(detailSource,'NEWS_DATA').value;
project={listSource,detailSource,list:oldList,data:oldData,id:Math.max(...oldList.map(n=>n.id))+1,files:new Map()};
$('title').value='测试 <标题> & "引号"';$('date').value='2026-11-20';$('author').value='测试作者';$('type').value='event';
cover={type:'image/png',name:'封面.png',data:'data:image/png;base64,aGVsbG8='};
blocks=[{tag:'h3',text:'小标题',caption:'',image:null},{tag:'p',text:'正文含 <script>纯文字与中文“引号”</'+'script>',caption:'',image:null},{tag:'img',text:'',caption:'图片 <注释>',image:cover},{tag:'img',text:'',caption:'',image:cover}];
const result=article(true);
const newListSource=replaceData(listSource,'NEWS_LIST',[((({content,author,...meta})=>meta)(result.news)),...oldList]);
const newDetailSource=replaceData(detailSource,'NEWS_DATA',{...oldData,[result.news.id]:result.news});
globalThis.result=result;globalThis.newListSource=newListSource;globalThis.newDetailSource=newDetailSource;
globalThis.oldListJSON=JSON.stringify(oldList);globalThis.oldDataJSON=JSON.stringify(oldData);
globalThis.newListJSON=JSON.stringify(database(newListSource,'NEWS_LIST').value);globalThis.newDataJSON=JSON.stringify(database(newDetailSource,'NEWS_DATA').value);
globalThis.archive=zip([['news.html',newListSource],['news-detail.html',newDetailSource],['images/news/test.png',new Uint8Array([1,2,3])]]);
`,sandbox);
const list=JSON.parse(sandbox.newListJSON),data=JSON.parse(sandbox.newDataJSON),news=sandbox.result.news;
assert.deepEqual(list.slice(1),JSON.parse(sandbox.oldListJSON));
for(const [id,entry] of Object.entries(JSON.parse(sandbox.oldDataJSON)))assert.deepEqual(data[id],entry);
assert.equal(list[0].id,news.id);assert.equal(data[news.id].content.length,4);
assert.equal(sandbox.result.assets.length,3);assert.equal(new Set(sandbox.result.assets.map(a=>a.path)).size,3);
assert.ok(!sandbox.newDetailSource.includes('<script>纯文字'));
// 在原版详情渲染器中实际渲染，校验纯文字安全及图片注释。
const page = {innerHTML:''};
const renderer = {document:{getElementById:()=>page,title:''},window:{location:{search:'?id='+news.id}},URLSearchParams};
vm.createContext(renderer);
const sourceScript = sandbox.newDetailSource.match(/<script>([\s\S]*?const NEWS_DATA[\s\S]*?)<\/script>/)[1];
const start=sourceScript.indexOf('const NEWS_DATA');
vm.runInContext(sourceScript.slice(start),renderer);
assert.ok(page.innerHTML.includes('&lt;标题&gt; &amp; &quot;引号&quot;'));
assert.ok(page.innerHTML.includes('图片 &lt;注释&gt;'));
assert.equal((page.innerHTML.match(/content-image-wrapper/g)||[]).length,2);
assert.equal((page.innerHTML.match(/content-image-caption/g)||[]).length,1);
for(const source of [sandbox.newListSource,sandbox.newDetailSource])for(const match of source.matchAll(/<script>([\s\S]*?)<\/script>/g))new vm.Script(match[1]);
// 读回 ZIP 本地文件头并检查 CRC32，确认内容与文件名。
(async()=>{const buf=Buffer.from(await sandbox.archive.arrayBuffer());let offset=0,count=0;while(buf.readUInt32LE(offset)===0x04034b50){const size=buf.readUInt32LE(offset+18),len=buf.readUInt16LE(offset+26),extra=buf.readUInt16LE(offset+28);const name=buf.subarray(offset+30,offset+30+len).toString();const body=buf.subarray(offset+30+len+extra,offset+30+len+extra+size);let crc=0xffffffff;for(const b of body){crc^=b;for(let j=0;j<8;j++)crc=crc&1?0xedb88320^(crc>>>1):crc>>>1;}assert.equal((crc^0xffffffff)>>>0,buf.readUInt32LE(offset+14));assert.ok(['news.html','news-detail.html','images/news/test.png'].includes(name));offset+=30+len+extra+size;count++;}assert.equal(count,3);assert.equal(buf.readUInt32LE(buf.length-22),0x06054b50);assert.equal(buf.readUInt16LE(buf.length-12),3);console.log('通过：数据无损保留、自动编号、图片与注释、原模板安全渲染、脚本语法、ZIP 内容与 CRC32。');})().catch(e=>{console.error(e);process.exitCode=1;});
