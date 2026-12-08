import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
const roots=['src/app','src/components'];
const forbidden=/#[0-9a-fA-F]{3,8}\b/g;
const errors=[];
async function walk(dir){for(const ent of await readdir(dir,{withFileTypes:true})){const path=join(dir,ent.name);if(ent.isDirectory())await walk(path);else if(/\.(tsx|ts)$/.test(path)){const source=await readFile(path,'utf8');if(forbidden.test(source))errors.push(`${path}: use semantic CSS tokens instead of literal hex colors`);forbidden.lastIndex=0;}}}
for(const root of roots)await walk(root);
if(errors.length){process.stderr.write(errors.join('\n')+'\n');process.exit(1)}
process.stdout.write('Design token scan passed: no literal hex colors in application components.\n');
