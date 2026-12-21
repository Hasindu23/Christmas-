// Original vector artwork. The exported PNGs are included for dependency-free builds.
// To regenerate, install @resvg/resvg-js and run node Artwork/export.js.
const {Resvg}=require('@resvg/resvg-js'), fs=require('fs')
const linear=(id,a,b,dir='x2="0" y2="1"')=>`<linearGradient id="${id}" ${dir}><stop stop-color="#${a}"/><stop offset="1" stop-color="#${b}"/></linearGradient>`
const defs=linear('red','ff5c55','a40d32')+linear('gold','fff2a5','da7c29')+linear('green','4bb097','064540')+linear('fur','ffffff','b6dbed')+linear('brown','cb8252','683329')+linear('night','264577','101633')+
`<radialGradient id="light"><stop stop-color="#fffee3"/><stop offset=".34" stop-color="#ffef99"/><stop offset=".83" stop-color="#ffae36"/><stop offset="1" stop-color="#f57936"/></radialGradient>
<radialGradient id="halo"><stop stop-color="#ffb84a" stop-opacity=".82"/><stop offset="1" stop-color="#ffb84a" stop-opacity="0"/></radialGradient>`
const svg=(w,h,s)=>`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs>${defs}</defs><g stroke-linejoin="round" stroke-linecap="round">${s}</g></svg>`
function exportArt(name,w,h,s,scale=4){
 const vector=svg(w,h,s)
 const png=new Resvg(vector,{fitTo:{mode:'zoom',value:scale}}).render().asPng()
 fs.writeFileSync('Resources/'+name+'.png',png)
}
const sparkle=(x,y,r)=>`<path transform="translate(${x} ${y}) scale(${r})" fill="#fff8cf" d="M0 -1 Q.08 -.08 .85 0 Q.08 .08 0 1 Q-.08 .08 -.85 0 Q-.08 -.08 0 -1"/>`
const icon=`<rect x="7" y="7" width="114" height="114" rx="27" fill="url(#night)" stroke="#507495" stroke-width="1.4"/>
<circle cx="63" cy="71" r="60" fill="url(#halo)"/>
<g transform="rotate(14 64 64)">
<path d="M6 38 Q39 18 64 28 T113 16" fill="none" stroke="#07182b" stroke-width="4"/>
<path d="M8 36 Q39 16 64 26 T113 14" fill="none" stroke="#66998b" stroke-width="1.6"/>
<path d="M52 40 L53 30 Q64 24 75 30 L76 40Z" fill="url(#green)" stroke="#082331" stroke-width="2"/>
<rect x="50" y="37" width="28" height="11" rx="3" fill="url(#gold)"/>
<path d="M51 42H77" stroke="#9b5a26" stroke-width="2"/>
<path d="M53 47 C27 67 56 101 64 104 C72 101 101 67 75 47Z" fill="url(#light)" stroke="#ffe39b" stroke-width="2"/>
<path d="M54 56 Q48 64 54 76" fill="none" stroke="#fff" stroke-width="4"/></g>`+sparkle(32,50,9)+sparkle(90,83,12)+sparkle(95,47,5)+sparkle(30,90,5)
exportArt('Icon',128,128,icon,8)
const chunks=[]
for(const [key,sz] of Object.entries({icp4:16,icp5:32,icp6:64,ic07:128,ic08:256,ic09:512,ic10:1024,ic11:32,ic12:64,ic13:256,ic14:512})){
 const data=new Resvg(svg(128,128,icon),{fitTo:{mode:'width',value:sz}}).render().asPng()
 const header=Buffer.alloc(8); header.write(key); header.writeUInt32BE(data.length+8,4); chunks.push(header,data)
}
const icns=Buffer.concat([Buffer.from("icns    "),...chunks]); icns.writeUInt32BE(icns.length,4); fs.writeFileSync('Resources/Twinkle.icns',icns)

exportArt('Sleigh',126,84,`
<path d="M17 59 Q0 42 12 30 Q15 26 23 23 L17 12 L28 16 L38 10 L36 23 Q58 30 57 56" fill="url(#green)" stroke="#073b3b" stroke-width="2"/>
<path d="M23 24 L37 22" stroke="#ffd574" stroke-width="4"/>
<path d="M22 28 Q12 33 13 41" stroke="#80d58c" fill="none" stroke-width="2"/>${sparkle(34,34,6)}
<path d="M42 56 Q40 26 66 25 Q86 27 84 52 L95 56 L96 70H50Z" fill="url(#red)" stroke="#8c2036" stroke-width="2"/>
<path d="M44 47 Q58 54 82 47" fill="none" stroke="#382439" stroke-width="5"/>
<path d="M75 47 L81 46 L82 51 L76 52Z" fill="none" stroke="#ffdb75" stroke-width="2"/>
<path d="M78 53 Q97 56 95 49 L101 48 Q106 67 95 63 L80 63" fill="#382439"/>
<g stroke="#f3b84f" stroke-width="3" fill="none"><path d="M35 65 L28 77 M85 64 L93 77 M8 77 H103 Q124 77 121 65 Q120 59 115 63"/></g>
<path d="M4 41 Q23 40 36 53 Q60 70 94 60 Q100 57 100 51 Q98 45 94 50 Q94 40 104 44 Q113 49 104 64 Q101 70 86 70 H35 Q16 70 4 41Z" fill="url(#red)" stroke="#73243a" stroke-width="2"/>
<path d="M4 41 Q23 40 36 53 Q60 70 94 60 Q100 57 100 51 Q98 45 94 50 Q94 40 104 44 Q113 49 104 64" stroke="url(#gold)" stroke-width="3.5" fill="none"/>
<path d="M29 63 Q17 50 34 59 T48 65" stroke="#ffba4e" stroke-width="1.5" fill="none"/>
<path d="M39 12 Q61 -11 79 17 L53 22 Q54 11 39 12" fill="url(#red)" stroke="#91213a" stroke-width="1.5"/>
<circle cx="39" cy="13" r="5" fill="url(#fur)"/>
<path d="M55 21 Q48 37 65 38 Q76 47 82 30 Q86 29 79 20" fill="url(#fur)"/>
<ellipse cx="70" cy="23" rx="11" ry="8" fill="#ffbc8d"/>
<path d="M54 19 Q63 11 79 17" fill="none" stroke="url(#fur)" stroke-width="7"/>
<circle cx="75" cy="22" r="1.6" fill="#301d2e"/><circle cx="81" cy="26" r="3.3" fill="#f98165"/>
<path d="M66 30 Q71 26 79 29 Q84 27 87 31 Q82 34 77 32 Q72 36 66 30" fill="white"/>
<path d="M56 36 Q71 50 87 38" stroke="#8a1930" stroke-width="12" fill="none"/>
<path d="M56 34 Q71 48 87 36" stroke="#ee3c3b" stroke-width="10" fill="none"/>
<circle cx="91" cy="34" r="5.5" fill="#274850"/><path d="M83 34 L87 42" stroke="#fff" stroke-width="6"/>
${sparkle(19,55,5)}`)
exportArt('Deer',78,61,`
<g fill="none" stroke="#673b30" stroke-width="2.7"><path d="M54 21 Q32 15 36 4 M45 17 L44 7 M38 12 L29 8 M51 18 Q59 12 55 3 M56 12 L64 7"/></g>
<path d="M14 37 Q4 37 2 29 Q11 29 15 33" fill="url(#fur)" stroke="#8b563f"/>
<path d="M11 43 C6 32 17 29 29 31 Q43 35 50 21 Q58 14 62 28 L50 46 Q45 53 30 47 Q19 51 11 43" fill="url(#brown)" stroke="#592d27" stroke-width="1.7"/>
<path d="M44 45 Q54 40 57 28 L62 29 Q54 48 44 47" fill="url(#fur)"/>
<path d="M43 30 L54 36" stroke="#b61530" stroke-width="4"/><circle cx="54" cy="37" r="2.6" fill="url(#gold)"/>
<path d="M52 24 Q43 24 43 18 Q49 17 53 20 Q62 13 66 22 L73 24 Q75 32 60 31 Q51 32 52 24" fill="url(#brown)" stroke="#5d2f29" stroke-width="1.6"/>
<path d="M60 29 Q65 24 73 25 Q75 32 60 30" fill="#ffdfb6"/>
<circle cx="62" cy="22" r="1.7" fill="#291628"/><circle cx="73" cy="24" r="3.3" fill="#ff423f"/><circle cx="74" cy="23" r="1" fill="white"/>
<path d="M22 31L20 47 M37 33L36 48" stroke="#512633" stroke-width="3"/>
<path d="M22 37L37 39" stroke="#ffca66" stroke-width="2"/>
<circle cx="28" cy="35" r="2" fill="#fff0c3"/>`)

let branches='<rect x="46" y="88" width="9" height="32" rx="2" fill="url(#brown)"/>'
for(let i=0;i<5;i++){
 const w=45-i*7,y=103-i*17,h=49-i*4
 branches+=`<g transform="translate(50 ${y}) scale(${w/50} ${h/50})">
 <path d="M0 -50 Q-19 -19 -46 -13 L-37 -11 Q-40 -4 -50 0 Q-42 5 -29 1 L-33 5 Q-22 9 -11 5 L-13 8 Q0 13 14 7 L12 4 Q25 10 35 4 L32 1 Q42 5 50 -1 L39 -11 L45 -12 Q19 -18 0 -50Z" fill="url(#green)" stroke="#082f35" stroke-width="1.5"/>
 <path d="M-45 -12 Q-33 -12 -20 -23 M-17 -4 Q-8 -7 -5 -17 M20 -15 L35 -7 M19 0 L5 -10" stroke="#5cb78b" stroke-width="2.3" fill="none"/>
 <path d="M-50 0 Q-40 -4 -34 -12 Q-36 -6 -28 -6 Q-31 -3 -37 -3 Q-42 3 -50 0 M-22 2 Q-13 3 -5 -7 Q-4 1 7 3 Q-4 7 -9 4 Q-14 7 -22 2 M25 -8 Q32 -6 34 -14 Q41 -5 50 -1 Q40 3 35 -2 Q27 -1 25 -8" fill="url(#fur)"/>
 </g>`
}
exportArt('Pine',100,122,branches)
exportArt('Star',56,56,`<circle cx="28" cy="28" r="28" fill="url(#halo)"/>
<path d="M28 15 L31.5 24 L41 24 L33 30 L36 39 L28 34 L20 39 L23 30 L15 24 L24.5 24Z" fill="url(#light)" stroke="#fff4cb" stroke-width="1.5"/>${sparkle(28,27,9)}`)
for(let i=0;i<3;i++){
 const color=['red','gold','green'][i], tie=['#ffe594','#e12841','#ffd979'][i]
 exportArt('Gift'+i,24,26,`<g stroke="#402537" stroke-width="1">
 <rect x="2" y="9" width="20" height="16" rx="2" fill="url(#${color})"/>
 <rect x="1" y="7" width="22" height="6" rx="1" fill="url(#${color})"/></g>
 <path d="M10 7H14V25H10Z" fill="${tie}"/>
 <path d="M12 7 Q1 5 6 2 Q9 0 12 7 Q16 0 19 3 Q21 6 12 7" fill="none" stroke="${tie}" stroke-width="2.3"/>
 <path d="M3 8H9 M16 8H21" stroke="#fff7" stroke-width="1.3"/>`)
}
