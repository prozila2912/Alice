// The Wi-Fi link between Alice on this PC and the Alice app on the phone. It only passes questions and answers along:
// what may be done with a question is decided in HeyClaude.ps1, which starts this and talks to it through standard input and output,
// one JSON object per line. It exits when Alice does.
//
// Every message is encrypted with a key made from the pairing code (AES-256-GCM), so a device without the code can neither read,
// change nor send anything. A recorded message cannot be sent again: each question carries this run's session and a rising number.
'use strict';
const fs = require('node:fs'), path = require('node:path'), net = require('node:net'), dgram = require('node:dgram'), crypto = require('node:crypto'), os = require('node:os');
const LIMIT = 192 * 1024, PIECE = 2 * 1024 * 1024;
// The speech files the app needs for its wake word. They are too big to come with the app, and this is the only file it can fetch.
function speech(from) {
  const file = fs.openSync(path.join(__dirname, 'speech.zip'), 'r');
  try {
    const size = fs.fstatSync(file).size;
    if (!Number.isSafeInteger(from) || from < 0 || from > size) return { error: 'range' };
    const piece = Buffer.alloc(Math.min(PIECE, size - from)); const got = fs.readSync(file, piece, 0, piece.length, from);
    return { size, data: piece.subarray(0, got).toString('base64') };
  } finally { fs.closeSync(file); }
}

// The questions kept on this PC, the newest 1000, without the command lines in her answers. Read only.
// grouped (app 1.5 and later): as whole chats, the one used last first. A chat is { id, said: [[time, question, answer]] }, time 0 if not known.
// AliceDashboard.ps1 (Get-Chats) makes the same groups and ids.
function chats(grouped) {
  let text = ''; try { text = fs.readFileSync(path.join(__dirname, '..', 'Settings and chats', 'chats.txt'), 'utf8'); } catch { }
  const all = []; let question = null, at = '', chat = '';
  const groups = [], byId = new Map(); let last = null, lastGroup = null, n = 0;
  for (const line of text.split(/\r?\n/)) {
    if (line.startsWith('At: ')) { at = line.slice(4); chat = ''; }
    else if (line.startsWith('Chat: ')) chat = line.slice(6).trim();
    else if (line.startsWith('User: ')) question = line.slice(6);
    else if (line.startsWith('Claude: ') && question !== null) {
      // Since 1.4 two spaces end a command line. Before that its end was not saved, so only its beginning is taken off.
      const said = line.slice(8).replace(/\b(?:DO|PHONE): *\w+ *\| *.*?  /g, '').replace(/\b(?:DO|PHONE): *\w+ *\| */g, '').replace(/ +/g, ' ').trim();
      const q = question.slice(0, 2000), a = (said || 'Done.').slice(0, 6000);
      all.push([q, a]);
      const d = /^(\d{4})-(\d\d)-(\d\d) (\d\d):(\d\d)$/.exec(at), time = d ? new Date(+d[1], d[2] - 1, +d[3], +d[4], +d[5]).getTime() : 0;
      let group;
      if (chat) group = byId.get(chat);
      else if (last !== null && time && last && Math.abs(time - last) <= 600000) group = lastGroup;
      if (!group) {
        const id = chat || 'o' + crypto.createHash('sha256').update(`${at}|${question}`, 'utf8').digest('hex').slice(0, 16);
        group = { id, said: [] }; groups.push(group); if (!byId.has(id)) byId.set(id, group);
      }
      group.said.push([time, q, a]); group.order = n++;
      if (!chat) { last = time; lastGroup = group; }
      question = null; at = ''; chat = '';
    }
  }
  if (!grouped) return { chats: all.slice(-1000) };
  groups.sort((x, y) => y.order - x.order);
  const some = []; let count = 0;
  for (const g of groups) { count += g.said.length; if (count > 1000 && some.length) break; some.push({ id: g.id, said: g.said.slice(-1000) }); }
  return { groups: some };
}

const makeKey = (code) => crypto.pbkdf2Sync(code.toUpperCase().replace(/[^A-Z0-9]/g, ''), 'alice-link-v1', 200000, 32, 'sha256');
function seal(key, aad, object) {
  const nonce = crypto.randomBytes(12), c = crypto.createCipheriv('aes-256-gcm', key, nonce);
  c.setAAD(aad); return Buffer.concat([nonce, c.update(JSON.stringify(object), 'utf8'), c.final(), c.getAuthTag()]);
}
function open(key, aad, data) {
  if (data.length < 28) throw new Error('short');
  const d = crypto.createDecipheriv('aes-256-gcm', key, data.subarray(0, 12), { authTagLength: 16 });
  d.setAAD(aad); d.setAuthTag(data.subarray(data.length - 16));
  return JSON.parse(Buffer.concat([d.update(data.subarray(12, data.length - 16)), d.final()]).toString('utf8'));
}
// Only devices on the home network or the user's own private Tailscale network, never the open internet.
const isHome = (address) => /^(::ffff:)?(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|127\.)/.test(address || '');

// This PC's address on Tailscale, or '' without it. The phone is told, so it can find this PC when it is not at home.
function away() {
  for (const [name, list] of Object.entries(os.networkInterfaces())) if (/tailscale/i.test(name)) for (const a of list) if (a.family === 'IPv4' && /^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\./.test(a.address)) return a.address;
  return '';
}
const plain = (address) => String(address || '').replace(/^::ffff:/, '');
// Something that arrives at the Tailscale address can only come from the user's own Tailscale network.
const isOwn = (socket) => { const mine = away(); return mine !== '' && plain(socket.localAddress) === mine && /^100\./.test(plain(socket.remoteAddress)); };

function start(code, port, host, say) {
  const key = makeKey(code), session = crypto.randomBytes(12).toString('hex'), waiting = new Map();
  let last = 0, next = 1;
  const answer = (socket, nonce, object) => {
    const body = seal(key, Buffer.concat([Buffer.from('to-phone'), nonce]), object), head = Buffer.alloc(4);
    head.writeUInt32BE(body.length); socket.end(Buffer.concat([head, body]));
  };
  const server = net.createServer((socket) => {
    if (!isHome(socket.remoteAddress) && !isOwn(socket)) { socket.destroy(); return; }
    let got = Buffer.alloc(0), done = false;
    const slow = setTimeout(() => socket.destroy(), 8000);
    socket.on('error', () => { });
    socket.on('close', () => { clearTimeout(slow); for (const [id, w] of waiting) if (w.socket === socket) { waiting.delete(id); say({ event: 'cancel', id }); } });
    socket.on('data', (chunk) => {
      if (done) return;
      got = Buffer.concat([got, chunk]);
      if (got.length < 4) return;
      const size = got.readUInt32BE(0);
      if (size > LIMIT || size < 28) { socket.destroy(); return; }
      if (got.length < 4 + size) return;
      done = true; clearTimeout(slow);
      const body = got.subarray(4, 4 + size), nonce = Buffer.from(body.subarray(0, 12));
      let m; try { m = open(key, Buffer.from('to-pc'), body); } catch { socket.destroy(); say({ event: 'refused' }); return; }
      if (m.type === 'hello') { answer(socket, nonce, { ok: true, session, away: away() }); say({ event: 'phone', name: String(m.name || 'phone').slice(0, 40) }); return; }
      if (m.type === 'speech') { let r; try { r = speech(m.from); } catch { r = { error: 'missing' }; } answer(socket, nonce, r); return; }
      if (m.type === 'chats') { answer(socket, nonce, chats(m.grouped === true)); return; }
      if (m.type !== 'ask') { answer(socket, nonce, { error: 'unknown' }); return; }
      if (m.session !== session) { answer(socket, nonce, { error: 'session', session }); return; }
      if (!Number.isSafeInteger(m.n) || m.n <= last) { answer(socket, nonce, { error: 'repeated' }); return; }
      last = m.n;
      const text = typeof m.text === 'string' ? m.text.replace(/\s+/g, ' ').trim().slice(0, 1000) : '';
      if (!text) { answer(socket, nonce, { error: 'empty' }); return; }
      if (waiting.size) { answer(socket, nonce, { error: 'busy' }); return; }
      const apps = (Array.isArray(m.apps) ? m.apps : []).slice(0, 400).map((a) => String(a).replace(/[\r\n;|]+/g, ' ').trim().slice(0, 40)).filter(Boolean);
      // Which chat this belongs to, and what was said in it if the user went back to an old one.
      const chat = /^[a-z0-9-]{1,40}$/.test(m.chat) ? m.chat : undefined, one = (t, most) => String(t == null ? '' : t).replace(/\s+/g, ' ').trim().slice(0, most);
      const earlier = chat && Array.isArray(m.earlier) ? m.earlier.slice(-20).filter((e) => e && e.q).map((e) => ({ q: one(e.q, 2000), a: one(e.a, 6000) })) : undefined;
      const id = next++; waiting.set(id, { socket, nonce }); say({ event: 'ask', id, text, apps, chat, earlier });
    });
  });
  server.maxConnections = 8;
  server.on('error', (e) => { say({ event: 'problem', text: e.code === 'EADDRINUSE' ? 'another program is using its connection' : e.message }); process.exitCode = 3; setTimeout(() => process.exit(3), 100); });
  server.listen(port, host, () => say({ event: 'ready' }));

  // Lets the paired phone find this PC when its address has changed. Only a phone with the code can read the reply.
  const finder = dgram.createSocket('udp4');
  finder.on('error', () => { try { finder.close(); } catch { } });
  finder.on('message', (data, from) => {
    if (data.length !== 22 || data.toString('latin1', 0, 6) !== 'ALICE1' || !isHome(from.address)) return;
    finder.send(seal(key, Buffer.concat([Buffer.from('find'), data.subarray(6)]), { port }), from.port, from.address, () => { });
  });
  finder.bind(port, host);

  return {
    reply(id, object) { const w = waiting.get(id); if (!w) return; waiting.delete(id); answer(w.socket, w.nonce, { ...object, away: away() }); },
    stop() { server.close(); try { finder.close(); } catch { } for (const w of waiting.values()) w.socket.destroy(); },
  };
}

let link = null, rest = '';
const say = (object) => process.stdout.write(JSON.stringify(object) + '\n');
process.stdin.setEncoding('utf8');
process.stdin.on('data', (chunk) => {
  const lines = (rest + chunk).split('\n'); rest = lines.pop();
  for (const line of lines) {
    let m; try { m = JSON.parse(line.replace(/^\uFEFF/, '')); } catch { continue; }
    if (m.code && !link) link = start(m.code, m.port || 47821, m.host || '0.0.0.0', say);
    else if (m.reply && link) link.reply(m.id, m.reply);
  }
});
const quit = () => { if (link) link.stop(); process.exit(0); };
process.stdin.on('end', quit); process.stdin.on('error', quit);
