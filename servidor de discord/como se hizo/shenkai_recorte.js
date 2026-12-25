const {createCanvas,loadImage}=require('module').createRequire('C:/Users/davse/Bot Discord PRUEBASDB/')('@napi-rs/canvas'),fs=require('fs');
const W=1600,H=639,N=W*H,M='C:/Users/davse/.claude/projects/C--Users-davse/memory/discord-pruebas-db/shenkai_banner.jpg';
let QUITA=[],PON=[];try{({QUITA,PON}=require('./retoques.js'))}catch{}
const dentro=(p,x,y)=>{let r=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if((p[i][1]>y)!==(p[j][1]>y)&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])r=!r;return r};
const dil=(m,r)=>{const o=new Uint8Array(N),v=[];for(let a=-r;a<=r;a++)for(let b=-r;b<=r;b++)if(a*a+b*b<=r*r+.5)v.push([a,b]);for(let i=0;i<N;i++)if(m[i]){const X=i%W,Y=i/W|0;for(const[a,b]of v){const p=X+a,q=Y+b;if(p>=0&&q>=0&&p<W&&q<H)o[q*W+p]=1}}return o};
const no=m=>m.map(v=>v?0:1),comp=(m,min)=>{const s=new Uint8Array(N),o=new Uint8Array(N);let best=[];for(let i=0;i<N;i++)if(m[i]&&!s[i]){const l=[i];s[i]=1;for(let k=0;k<l.length;k++){const p=l[k],X=p%W;for(const q of[p-W,p+W,X?p-1:-1,X<W-1?p+1:-1])if(q>=0&&q<N&&m[q]&&!s[q]){s[q]=1;l.push(q)}}if(min?l.length>=min:l.length>best.length){if(min)l.forEach(q=>o[q]=1);else best=l}}if(!min)best.forEach(q=>o[q]=1);return o};
(async()=>{const im=await loadImage(M),c=createCanvas(W,H),x=c.getContext('2d');x.drawImage(im,0,0);const id=x.getImageData(0,0,W,H),d=id.data;
const linea=new Uint8Array(N),verde=new Uint8Array(N),azul=new Uint8Array(N),letra=new Uint8Array(N);
for(let i=0;i<N;i++){const r=d[4*i],g=d[4*i+1],b=d[4*i+2],mx=Math.max(r,g,b);linea[i]=mx<88;azul[i]=b>g+30&&b>r+60&&b>120;verde[i]=g>r+22&&g>b+30;const X=i%W,Y=i/W|0;letra[i]=X>160&&X<1000&&Y>95&&Y<600&&((r>200&&g>160&&b<90)||(r>170&&g<70&&b<70))}
const cuerpo=comp(dil(verde,1)),prot=new Uint8Array(N);for(let i=0;i<N;i++)prot[i]=(cuerpo[i]&&verde[i])||letra[i];
const marco=i=>{const X=i%W,Y=i/W|0;return X<13||X>1586||Y<12||Y>626};
const bg=new Uint8Array(N),l=[],az=comp(azul,40);for(let i=0;i<N;i++){const X=i%W,Y=i/W|0;if(marco(i)||az[i]||X<155||X>1412||QUITA.some(p=>dentro(p,X,Y))){bg[i]=1;l.push(i)}}
const pon=new Uint8Array(N);for(let i=0;i<N;i++)if(PON.some(p=>dentro(p,i%W,i/W|0))){pon[i]=1;bg[i]=0}
for(let k=0;k<l.length;k++){const p=l[k],X=p%W;for(const q of[p-W,p+W,X?p-1:-1,X<W-1?p+1:-1])if(q>=0&&q<N&&!bg[q]&&!linea[q]&&!prot[q]&&!pon[q]){bg[q]=1;l.push(q)}}
let fg=no(bg);const er=no(dil(no(fg),2));let ab=comp(dil(er,2));const cerca=dil(ab,3);for(let i=0;i<N;i++)fg[i]=fg[i]&&cerca[i];fg=comp(fg);
{const hue=no(fg),g=comp(hue,60);for(let i=0;i<N;i++)fg[i]=g[i]?0:1}
// silueta con borde negro y suavizado
const S=2,borde=dil(fg,3),mk=(m)=>{const k=createCanvas(W,H),y=k.getContext('2d'),o=y.createImageData(W,H);for(let i=0;i<N;i++)o.data[4*i+3]=m[i]?255:0;y.putImageData(o,0,0);const b=createCanvas(W,H),z=b.getContext('2d');z.filter='blur(0.8px)';z.drawImage(k,0,0);return b};
const out=createCanvas(W,H),o=out.getContext('2d');const f=createCanvas(W,H),z=f.getContext('2d');z.drawImage(mk(fg),0,0);z.globalCompositeOperation='source-in';z.drawImage(im,0,0);o.drawImage(mk(borde),0,0);o.globalCompositeOperation='source-atop';o.fillStyle='#0b0b0b';o.fillRect(0,0,W,H);o.drawImage(f,0,0);
fs.writeFileSync('recorte.png',out.toBuffer('image/png'));
let a=[W,H,0,0];for(let i=0;i<N;i++)if(borde[i]){const X=i%W,Y=i/W|0;a=[Math.min(a[0],X),Math.min(a[1],Y),Math.max(a[2],X),Math.max(a[3],Y)]}console.log('caja',a);
const v=createCanvas(1600,1278),w=v.getContext('2d');w.fillStyle='#d040d0';w.fillRect(0,0,1600,1278);w.drawImage(out,0,0);w.fillStyle='#26343c';w.fillRect(0,639,1600,639);w.drawImage(out,0,639);fs.writeFileSync('vista.png',v.toBuffer('image/png'))})()
