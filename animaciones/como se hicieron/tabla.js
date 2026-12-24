// combo.json (todos los cuadros) -> tabla corta para Roblox, con suma de control
const fs=require('fs'),D=__dirname,c=JSON.parse(fs.readFileSync(D+'/combo.json'));
const F=[[0,2,4,6,8,12,16,20,24,28,33],[0,2,4,6,8,12,16,20,24,28,33],[0,2,4,6,8,12,16,20,24,28,33],[0,2,4,6,9,12,16,20,24,28,33],[0,2,4,6,8,12,18,24,30,36,42]];
let s=0,n=0,out='';
c.forEach((cl,i)=>{out+='\t{\n';F[i].forEach(f=>{const m=cl[f],v=[f];
 v.push(...m[0].slice(0,3),...m[0].slice(3).map(x=>Math.round(x/10)));v.push(...m[1].slice(3).map(x=>Math.round(x/10)));
 for(const k of [2,3]){const p=m[k];v.push(p[0],...p.slice(3).map(x=>Math.round(x/10)));}
 for(const k of [4,5])v.push(...m[k].slice(3).map(x=>Math.round(x/10)));
 v.forEach(x=>{n++;s=(s*31+x+1000)%1000003;});out+='\t\t{'+v.map(x=>Object.is(x,-0)?0:x).join(',')+'},\n';});out+='\t},\n';});
fs.writeFileSync(D+'/tabla.txt',out);console.log(out);console.log('suma',s,'n',n);
