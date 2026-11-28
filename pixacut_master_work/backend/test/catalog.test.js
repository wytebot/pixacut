import test from 'node:test';import assert from 'node:assert/strict';import fs from 'node:fs';import {filterMap,effectMap,animationMap} from '../src/render.js';
import {stickers,freeCatalogs,stickerGlyphMap} from '../src/catalog.js';
const source=fs.readFileSync(new URL('../../lib/services/pro_feature_catalog.dart',import.meta.url),'utf8');
function catalog(name){const m=source.match(new RegExp(`static const ${name} = <String>\\[([\\s\\S]*?)\\];`));assert.ok(m,`${name} list present`);return [...m[1].matchAll(/'([^']+)'/g)].map(x=>x[1]);}
for(const [name,map] of [['filters',filterMap],['effects',effectMap],['animations',animationMap]])test(`${name} 50 entries and explicit backend mappings`,()=>{const list=catalog(name);assert.equal(list.length,50);assert.equal(new Set(list).size,50);for(const item of list)assert.ok(map[item],`missing render mapping: ${item}`);});

test('50 stickers and correct free/pro split',()=>{assert.equal(stickers.length,50);assert.equal(new Set(stickers).size,50);assert.equal(freeCatalogs.stickers.size,25);assert.equal(Object.keys(stickerGlyphMap).length,50);assert.deepEqual(new Set(stickers),new Set(Object.keys(stickerGlyphMap)));});
