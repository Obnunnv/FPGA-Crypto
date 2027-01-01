// Independent byte-oriented NIST SP 800-232 Ascon-AEAD128 reference checks.
// Run with: node fpga/sim/check_reference_vectors.js
const MASK = (1n << 64n) - 1n;
const RC = [0xf0n, 0xe1n, 0xd2n, 0xc3n, 0xb4n, 0xa5n,
            0x96n, 0x87n, 0x78n, 0x69n, 0x5an, 0x4bn];

function rotr(x, n) {
  const shift = BigInt(n);
  return ((x >> shift) | (x << (64n - shift))) & MASK;
}

function round(state, rc) {
  let [x0, x1, x2, x3, x4] = state;
  x2 ^= rc;
  const t0 = x0 ^ x4;
  const t1 = x1;
  const t2 = x2 ^ x1;
  const t3 = x3;
  const t4 = x4 ^ x3;
  const u0 = t0 ^ ((~t1) & t2 & MASK);
  const u1 = t1 ^ ((~t2) & t3 & MASK);
  const u2 = t2 ^ ((~t3) & t4 & MASK);
  const u3 = t3 ^ ((~t4) & t0 & MASK);
  const u4 = t4 ^ ((~t0) & t1 & MASK);
  x0 = u0 ^ u4;
  x1 = u1 ^ u0;
  x2 = (~u2) & MASK;
  x3 = u3 ^ u2;
  x4 = u4;
  return [
    x0 ^ rotr(x0, 19) ^ rotr(x0, 28),
    x1 ^ rotr(x1, 61) ^ rotr(x1, 39),
    x2 ^ rotr(x2, 1) ^ rotr(x2, 6),
    x3 ^ rotr(x3, 10) ^ rotr(x3, 17),
    x4 ^ rotr(x4, 7) ^ rotr(x4, 41),
  ];
}

function permute(state, rounds) {
  for (const rc of RC.slice(12 - rounds)) state = round(state, rc);
  return state;
}

function word(bytes) {
  let value = 0n;
  for (let i = bytes.length - 1; i >= 0; i--) value = (value << 8n) | BigInt(bytes[i]);
  return value;
}

function wordBytes(value) {
  const result = [];
  for (let i = 0; i < 8; i++) {
    result.push(Number(value & 0xffn));
    value >>= 8n;
  }
  return result;
}

function absorbAd(state, ad) {
  if (ad.length === 0) return state;
  let offset = 0;
  while (ad.length - offset >= 16) {
    const block = ad.slice(offset, offset + 16);
    state[0] ^= word(block.slice(0, 8));
    state[1] ^= word(block.slice(8, 16));
    state = permute(state, 8);
    offset += 16;
  }
  const tail = ad.slice(offset);
  const padded = tail.concat([1], Array(15 - tail.length).fill(0));
  state[0] ^= word(padded.slice(0, 8));
  state[1] ^= word(padded.slice(8));
  return permute(state, 8);
}

function encrypt(key, nonce, ad, plaintext) {
  const k0 = word(key.slice(0, 8));
  const k1 = word(key.slice(8));
  let state = permute([
    0x00001000808c0001n, k0, k1,
    word(nonce.slice(0, 8)), word(nonce.slice(8)),
  ], 12);
  state[3] ^= k0;
  state[4] ^= k1;
  state = absorbAd(state, ad);
  state[4] ^= 0x8000000000000000n;

  const ciphertext = [];
  let offset = 0;
  while (plaintext.length - offset >= 16) {
    const block = plaintext.slice(offset, offset + 16);
    state[0] ^= word(block.slice(0, 8));
    state[1] ^= word(block.slice(8));
    ciphertext.push(...wordBytes(state[0]), ...wordBytes(state[1]));
    state = permute(state, 8);
    offset += 16;
  }

  const tail = plaintext.slice(offset);
  const padded = tail.concat([1], Array(15 - tail.length).fill(0));
  state[0] ^= word(padded.slice(0, 8));
  state[1] ^= word(padded.slice(8));
  ciphertext.push(...wordBytes(state[0]).concat(wordBytes(state[1])).slice(0, tail.length));

  state[2] ^= k0;
  state[3] ^= k1;
  state = permute(state, 12);
  const tag = wordBytes(state[3] ^ k0).concat(wordBytes(state[4] ^ k1));
  return [Buffer.from(ciphertext).toString("hex").toUpperCase(),
          Buffer.from(tag).toString("hex").toUpperCase()];
}

const key = [...Array(16).keys()];
const nonce = [...Array(16).keys()].map((i) => i + 16);
const sequential = (n, start) => [...Array(n).keys()].map((i) => i + start);
const cases = [
  ["KAT 1", [], [], "", "4F9C278211BEC9316BF68F46EE8B2EC6"],
  ["KAT 2", [0x30, 0x31, 0x32], [], "", "D127CF7D2CD4DA8930616C70B3619F42"],
  ["KAT 3", [], [0, 1, 2], "C8E3FE", "3C67C7590E4D41685A032F5CBF5E91C6"],
  ["KAT 4", [0x30, 0x31, 0x32], [0, 1, 2], "46F0F5", "962A7C0720BB8575FD33C5440C58A62F"],
  ["multi-block", [0x30, 0x31, 0x32], sequential(18, 0x20),
    "66D0D52BF401C6DC1C0AD4DACD1D94C4F3F1", "7915AB4188784520AACC107FF4A82EC5"],
  ["exact 16-byte boundary", sequential(16, 0x40), sequential(16, 0x60),
    "A50ABCAE3B75AE89721FF821D917768B", "6ECE3F643D104E5FB282CA7D336A23C6"],
  ["17-byte boundary", sequential(17, 0x50), sequential(17, 0x70),
    "E219565B019A2D859E2CD956724E74AA79", "EF0E48CBA8BA960DCEB1395F93E7E585"],
];

let failed = false;
for (const [name, ad, plaintext, expectedCiphertext, expectedTag] of cases) {
  const [ciphertext, tag] = encrypt(key, nonce, ad, plaintext);
  if (ciphertext !== expectedCiphertext || tag !== expectedTag) {
    failed = true;
    console.error(`${name}: mismatch: ciphertext=${ciphertext} tag=${tag}`);
  } else {
    console.log(`${name}: PASS`);
  }
}
if (failed) process.exitCode = 1;
