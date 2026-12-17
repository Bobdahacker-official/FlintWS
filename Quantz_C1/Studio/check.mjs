import {GLTFLoader} from "three/addons/loaders/GLTFLoader.js";
import {Box3,Vector3} from "three";
import fs from "node:fs";
const bytes=fs.readFileSync("C1-detail.glb");
const {scene}=await new GLTFLoader().parseAsync(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.byteLength),"");
scene.updateMatrixWorld(true);
const bounds={};
for (const layers of ["Board","Cover Tray Hatch","Cover Tray","Cooler","Cover Tray Hatch Board Caps Cooler"]){
 const box=new Box3();
 for (const o of scene.children){
   const key=o.name.split('_')[0];
   if(!['Board','Cover','Tray','Hatch','Cooler','Caps'].includes(key)) throw Error(o.name);
   if (layers.split(' ').includes(key)) box.expandByObject(o,true);
 }
 const dims=[box.min,box.max,box.getSize(new Vector3())].map(p=>p.toArray().map(n=>Math.round(n*1e5)/100));
 bounds[layers]=dims;
 console.log(layers,...dims);
}
const expected = {
 Board:[114.82,42.6,101.02],
 "Cover Tray Hatch":[120,45.45,102],
 "Cover Tray Hatch Board Caps Cooler":[120,49.45,102],
};
for(const [name,dims] of Object.entries(expected)){
 if(dims.some((n,i)=>Math.abs(bounds[name][2][i]-n)>.06))throw Error("Dimension mismatch: "+name)
}
