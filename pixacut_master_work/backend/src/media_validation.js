export function sniffMedia(buffer,declared=''){ 
 if(!Buffer.isBuffer(buffer))return null;
 if(buffer.length>=8&&buffer.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10])))return 'image/png';
 if(buffer.length>=3&&buffer[0]===0xff&&buffer[1]===0xd8&&buffer[2]===0xff)return 'image/jpeg';
 if(buffer.length>=12&&buffer.toString('ascii',0,4)==='RIFF'&&buffer.toString('ascii',8,12)==='WEBP')return 'image/webp';
 if(buffer.length>=6&&['GIF87a','GIF89a'].includes(buffer.toString('ascii',0,6)))return 'image/gif';
 if(buffer.length>=4&&buffer.subarray(0,4).equals(Buffer.from([0x1a,0x45,0xdf,0xa3])))return 'video/webm';
 if(buffer.length>=12&&buffer.toString('ascii',4,8)==='ftyp'){
  const brand=buffer.toString('ascii',8,12);
  if(['M4A ','M4B ','M4P ','M4V '].includes(brand))return brand==='M4V '?'video/mp4':'audio/mp4';
  return brand==='qt  '?'video/quicktime':'video/mp4';
 }
 if(buffer.length>=4&&buffer.toString('ascii',0,4)==='OggS')return 'audio/ogg';
 if(buffer.length>=4&&buffer.toString('ascii',0,4)==='fLaC')return 'audio/flac';
 if(buffer.length>=12&&buffer.toString('ascii',0,4)==='RIFF'&&buffer.toString('ascii',8,12)==='WAVE')return 'audio/wav';
 if(buffer.length>=3&&buffer.toString('ascii',0,3)==='ID3')return 'audio/mpeg';
 if(buffer.length>=2&&buffer[0]===0xff&&(buffer[1]&0xe0)===0xe0){if(declared==='audio/aac'||declared==='audio/x-aac')return 'audio/aac';return 'audio/mpeg';}
 return null;
}
export function mimeCompatible(declared,detected){
 if(declared===detected)return true;
 if(declared==='application/octet-stream')return !!detected;
 if(declared==='video/quicktime'&&detected==='video/mp4')return true;
 if(['audio/webm','video/webm'].includes(declared)&&detected==='video/webm')return true;
 if(['video/x-m4v','video/m4v'].includes(declared)&&detected==='video/mp4')return true;
 if(['audio/x-aac','audio/aac'].includes(declared)&&detected==='audio/aac')return true;
 if(['audio/x-wav','audio/wav'].includes(declared)&&detected==='audio/wav')return true;
 if(['audio/x-m4a','audio/m4a'].includes(declared)&&detected==='audio/mp4')return true;
 return false;
}
