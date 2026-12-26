import fs from 'fs';
import path from 'path';
import zlib from 'zlib';

function crc32(buf) {
  let table = new Uint32Array(256);
  for (let i = 0; i < 256; i++) {
    let c = i;
    for (let k = 0; k < 8; k++) {
      c = ((c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1));
    }
    table[i] = c;
  }
  let crc = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    crc = (crc >>> 8) ^ table[(crc ^ buf[i]) & 0xff];
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function makeChunk(type, data) {
  const typeBuf = Buffer.from(type, 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(data.length, 0);

  const body = Buffer.concat([typeBuf, data]);
  const crc = crc32(body);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc, 0);

  return Buffer.concat([lenBuf, body, crcBuf]);
}

function createInstagramIconPng(size) {
  const width = size;
  const height = size;
  const rawData = Buffer.alloc(height * (1 + width * 3));

  let offset = 0;
  for (let y = 0; y < height; y++) {
    rawData[offset++] = 0; // Filter byte: 0 (None)
    for (let x = 0; x < width; x++) {
      // Normalized coordinates
      const nx = x / (width - 1);
      const ny = y / (height - 1);

      // Distance from center for rounded rect
      const rx = (x - width / 2) / (width / 2);
      const ry = (y - height / 2) / (height / 2);
      const dist = Math.sqrt(rx * rx * 0.8 + ry * ry * 0.8);

      // Instagram gradient: Pink/Magenta/Orange/Purple
      // Top-right orange, bottom-left purple/blue, center pink
      const r = Math.min(255, Math.floor(225 - 60 * ny + 50 * nx));
      const g = Math.min(255, Math.floor(48 + 120 * (1 - ny) * nx));
      const b = Math.min(255, Math.floor(108 + 140 * (1 - nx)));

      // Download arrow or glyph inside
      const cx = width / 2;
      const cy = height / 2;
      const dx = Math.abs(x - cx);
      const dy = y - cy;

      let isWhiteGlyph = false;

      // Draw downward download arrow
      const arrowShaftWidth = Math.max(1, Math.floor(size * 0.048));
      const arrowHeight = size * 0.31;
      const arrowHeadSize = size * 0.19;

      // Arrow shaft
      if (dx <= arrowShaftWidth && dy >= -arrowHeight && dy <= arrowHeadSize * 0.2) {
        isWhiteGlyph = true;
      }
      // Arrow head (triangle pointing down)
      if (dy > 0 && dy <= arrowHeadSize && dx <= (arrowHeadSize - dy) * 1.1) {
        isWhiteGlyph = true;
      }
      // Tray bar at the bottom
      const trayY = cy + size * 0.31;
      const trayWidth = size * 0.29;
      const trayThick = Math.max(1, Math.floor(size * 0.048));
      if (Math.abs(y - trayY) <= trayThick && dx <= trayWidth) {
        isWhiteGlyph = true;
      }
      if (Math.abs(dx - trayWidth) <= trayThick && y >= trayY - size * 0.1 && y <= trayY) {
        isWhiteGlyph = true;
      }

      rawData[offset++] = isWhiteGlyph ? 255 : r;
      rawData[offset++] = isWhiteGlyph ? 255 : g;
      rawData[offset++] = isWhiteGlyph ? 255 : b;
    }
  }  const deflated = zlib.deflateSync(rawData);

  // PNG Signature
  const signature = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

  // IHDR chunk
  const ihdrData = Buffer.alloc(13);
  ihdrData.writeUInt32BE(width, 0);
  ihdrData.writeUInt32BE(height, 4);
  ihdrData[8] = 8; // Bit depth: 8
  ihdrData[9] = 2; // RGB
  ihdrData[10] = 0; // Compression: 0
  ihdrData[11] = 0; // Filter: 0
  ihdrData[12] = 0; // Interlace: 0
  const ihdrChunk = makeChunk('IHDR', ihdrData);

  // IDAT chunk
  const idatChunk = makeChunk('IDAT', deflated);

  // IEND chunk
  const iendChunk = makeChunk('IEND', Buffer.alloc(0));

  return Buffer.concat([signature, ihdrChunk, idatChunk, iendChunk]);
}

fs.writeFileSync(new URL('./AppIcon.png', import.meta.url), createInstagramIconPng(1024));
