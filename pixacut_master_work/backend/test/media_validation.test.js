import test from 'node:test';import assert from 'node:assert/strict';import {sniffMedia,mimeCompatible} from '../src/media_validation.js';
test('media signature detection accepts common sample types',()=>{
 assert.equal(sniffMedia(Buffer.from([137,80,78,71,13,10,26,10])),'image/png');
 assert.equal(sniffMedia(Buffer.from([255,216,255,0])),'image/jpeg');
 assert.equal(sniffMedia(Buffer.from('GIF89a')),'image/gif');
 assert.equal(sniffMedia(Buffer.from('RIFF0000WAVE')),'audio/wav');
 assert.equal(sniffMedia(Buffer.from('OggS')),'audio/ogg');
 assert.equal(sniffMedia(Buffer.from('0000ftypM4A ')),'audio/mp4');
 assert.equal(sniffMedia(Buffer.from('0000ftypisom')),'video/mp4');
 assert.equal(sniffMedia(Buffer.from([0x1a,0x45,0xdf,0xa3])),'video/webm');
 assert.equal(sniffMedia(Buffer.from([0xff,0xf1,0x50,0x80]),'audio/aac'),'audio/aac');
 assert.equal(sniffMedia(Buffer.from('not a media signature')),null);
});
test('declared MIME must match detected media or use octet stream',()=>{
 assert.equal(mimeCompatible('image/jpeg','image/jpeg'),true);
 assert.equal(mimeCompatible('application/octet-stream','video/mp4'),true);
 assert.equal(mimeCompatible('image/png','audio/ogg'),false);
 assert.equal(mimeCompatible('video/quicktime','video/quicktime'),true);
 assert.equal(mimeCompatible('audio/webm','video/webm'),true);
 assert.equal(mimeCompatible('audio/aac','audio/aac'),true);
});
