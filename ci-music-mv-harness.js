const fs = require('fs');
const preludePath = process.argv[2];
const extension = `
async function getConfig() { return JSON.stringify({}); }
async function search() { return JSON.stringify({list: []}); }
async function getSongInfo() { return JSON.stringify({url: 'https://example.invalid/song.mp3'}); }
async function getMusicVideo() { return JSON.stringify({url: 'https://example.invalid/mv.mp4', quality: '720p'}); }
async function getMusicVideos() { return JSON.stringify({list: [{name: 'MV', singer: 'S', cover: '', ext: 'x'}]}); }
`;
globalThis.__host = (name) => name === 'module' ? extension : null;
globalThis.local = { get: () => '', set: () => {}, delete: () => {} };
globalThis.ENV = { get: (k, f='') => f, set: () => {}, delete: () => {} };
globalThis.md5X = () => '';
eval(fs.readFileSync(preludePath, 'utf8'));
(async () => {
  const loaded = globalThis.__music.load('{}', {});
  console.log('registered:', loaded.functions.join(','));
  for (const name of ['getMusicVideo', 'getMusicVideos']) {
    const answer = await globalThis.__music.call(name, '{}', {});
    console.log(name, '->', JSON.stringify(answer));
  }
  const ok = loaded.functions.includes('getMusicVideo') && loaded.functions.includes('getMusicVideos');
  console.log(ok ? 'PASS both MV functions registered' : 'FAIL MV functions missing from registration');
  process.exit(ok ? 0 : 1);
})();
