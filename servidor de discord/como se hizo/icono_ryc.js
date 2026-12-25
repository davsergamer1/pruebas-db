const {createCanvas,loadImage,GlobalFonts}=require('module').createRequire('C:/Users/davse/Bot Discord PRUEBASDB/')('@napi-rs/canvas'),fs=require('fs');
GlobalFonts.registerFromPath('C:/Windows/Fonts/ariblk.ttf','Negra');
const poli=(x,p)=>{x.beginPath();p.forEach(([a,b],i)=>i?x.lineTo(a,b):x.moveTo(a,b));x.closePath()};
(async()=>{const rec=await loadImage('recorte.png'),ban=await loadImage('C:/Users/davse/.claude/projects/C--Users-davse/memory/discord-pruebas-db/shenkai_banner.jpg');
// letras con relieve negro como las del logo: [letra, x, base, tamano, giro, color]
const letras=(x,L,g)=>{const pinta=(f)=>L.forEach(([t,a,b,s,r,c])=>{x.save();x.translate(a,b);x.rotate(r);x.scale(.92,1.12);x.font=`${s}px Negra`;x.textAlign='center';x.lineJoin='round';f(t,s,c);x.restore()});
 for(let k=0;k<=g;k++){x.save();x.translate(k*.7,k);pinta((t,s)=>{x.lineWidth=s*.17;x.strokeStyle='#0b0b0b';x.strokeText(t,0,0)});x.restore()}
 pinta((t,s,c)=>{x.lineWidth=s*.035;x.strokeStyle=c;x.strokeText(t,0,0);x.fillStyle=c;x.fillText(t,0,0)})};
const AM='#ffd91a',RO='#e01b1b';
const cabeza=[[1004,0],[1600,0],[1600,560],[1130,560],[1130,440],[1004,440]];
const base=(cx,cy,l)=>{const c=createCanvas(1024,1024),x=c.getContext('2d');x.imageSmoothingQuality='high';x.scale(1024/l,1024/l);x.translate(-cx,-cy);return[c,x]};
// A: mordido
const [A,a]=base(985,62,500);a.drawImage(ban,0,0);
a.save();poli(a,[[985,0],[1004,0],[1004,440],[1130,440],[1130,640],[985,640]]);a.clip();a.drawImage(ban,20,20,260,300,960,60,520,600);a.restore();
a.save();poli(a,cabeza);a.clip();a.drawImage(rec,0,0);a.restore();
letras(a,[['R',1172,508,150,-.06,AM],['&',1277,506,108,.02,RO],['C',1384,508,150,.06,AM]],9);
for(const p of [[[1150,200],[1500,200],[1500,330],[1366,330],[1362,366],[1345,376],[1331,408],[1322,378],[1296,372],[1270,405],[1262,366],[1245,362],[1200,352],[1150,335]],[[1233,512],[1250,480],[1264,508],[1284,510],[1308,484],[1304,528],[1296,556],[1238,556]]]){a.save();poli(a,p);a.clip();a.drawImage(rec,0,0);a.restore()}
// B: nubes delante, dragon detras
const [B,b]=base(0,0,1024);b.drawImage(ban,1215,15,330,330,0,0,1024,1024);

const drag=(p)=>{b.save();b.translate(-1738,-85);b.scale(1.74,1.74);poli(b,p);b.clip();b.drawImage(rec,0,0);b.restore()};
drag(cabeza);
const nube=(o,col,lin)=>{for(const[r,f]of[[8,lin],[0,col]]){b.fillStyle=f;for(const[u,v,w]of o){b.beginPath();b.arc(u,v,w+r,0,7);b.fill()}}};
nube([[60,770,130],[200,850,130],[340,860,130],[520,850,120],[700,860,130],[850,840,130],[980,770,120],[300,1000,190],[720,1000,190],[512,1000,190],[60,960,150],[980,960,150]],'#fdf3da','#26343c');
letras(b,[['R',282,838,325,-.07,AM],['&',520,850,245,.02,RO],['C',748,838,325,.07,AM]],20);
drag([[1150,200],[1500,200],[1500,330],[1366,330],[1362,366],[1345,376],[1331,410],[1322,379],[1296,373],[1270,408],[1262,367],[1245,362],[1200,352],[1150,335]]);
nube([[90,960,85],[230,985,85],[375,1000,85],[520,985,90],[665,1000,85],[810,985,85],[950,960,85],[512,1080,150]],'#fffaf0','#26343c');
const v=createCanvas(1500,760),w=v.getContext('2d');w.fillStyle='#2b2d31';w.fillRect(0,0,1500,760);w.imageSmoothingQuality='high';
[B].forEach((k,i)=>{fs.writeFileSync('rc_final'+'.png',k.toBuffer('image/png'));for(const[s,X,Y]of[[620,20+750*i,10],[96,20+750*i,650],[48,150+750*i,675]]){w.save();w.beginPath();w.arc(X+s/2,Y+s/2,s/2,0,7);w.clip();w.drawImage(k,X,Y,s,s);w.restore()}});
fs.writeFileSync('vista_rc2.png',v.toBuffer('image/png'))})()
