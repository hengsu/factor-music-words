// ソースコード書き出し: 埋め込み済みの実装コード一式 (sourceArchive.ts) を
// ZIP (無圧縮 store 方式) にまとめてダウンロードできるようにする。
// 保存済みプロジェクト等の個人データは sourceArchive.ts に含まれていない。

import { SOURCE_FILES, type SourceFileEntry } from "./sourceArchive";

export { SOURCE_FILES, type SourceFileEntry };

export function sourceFileBytes(entry: SourceFileEntry): Uint8Array {
  if (entry.text !== undefined) {
    return new TextEncoder().encode(entry.text);
  }
  const binary = atob(entry.base64 ?? "");
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

export function sourceFileSize(entry: SourceFileEntry): number {
  return sourceFileBytes(entry).length;
}

export const SOURCE_TOTAL_BYTES = SOURCE_FILES.reduce(
  (sum, entry) => sum + sourceFileSize(entry),
  0,
);

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) {
      c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    }
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(bytes: Uint8Array): number {
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc = (CRC_TABLE[(crc ^ byte) & 0xff] ?? 0) ^ (crc >>> 8);
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function dosDateTime(date: Date): { time: number; day: number } {
  const year = Math.min(2107, Math.max(1980, date.getFullYear()));
  return {
    time:
      (date.getHours() << 11) |
      (date.getMinutes() << 5) |
      Math.floor(date.getSeconds() / 2),
    day:
      ((year - 1980) << 9) |
      ((date.getMonth() + 1) << 5) |
      date.getDate(),
  };
}

// ZIP (store 方式、UTF-8 ファイル名) を組み立てる。外部ライブラリは使わない。
export function buildSourceZip(now: Date = new Date()): Blob {
  const encoder = new TextEncoder();
  const { time, day } = dosDateTime(now);
  const localParts: Uint8Array[] = [];
  const centralParts: Uint8Array[] = [];
  let offset = 0;

  for (const entry of SOURCE_FILES) {
    const name = encoder.encode(entry.path);
    const data = sourceFileBytes(entry);
    const crc = crc32(data);

    const local = new DataView(new ArrayBuffer(30));
    local.setUint32(0, 0x04034b50, true); // local file header
    local.setUint16(4, 20, true); // version needed
    local.setUint16(6, 0x0800, true); // UTF-8 filename flag
    local.setUint16(8, 0, true); // store
    local.setUint16(10, time, true);
    local.setUint16(12, day, true);
    local.setUint32(14, crc, true);
    local.setUint32(18, data.length, true);
    local.setUint32(22, data.length, true);
    local.setUint16(26, name.length, true);
    local.setUint16(28, 0, true);
    localParts.push(new Uint8Array(local.buffer), name, data);

    const central = new DataView(new ArrayBuffer(46));
    central.setUint32(0, 0x02014b50, true); // central directory header
    central.setUint16(4, 20, true); // version made by
    central.setUint16(6, 20, true); // version needed
    central.setUint16(8, 0x0800, true);
    central.setUint16(10, 0, true);
    central.setUint16(12, time, true);
    central.setUint16(14, day, true);
    central.setUint32(16, crc, true);
    central.setUint32(20, data.length, true);
    central.setUint32(24, data.length, true);
    central.setUint16(28, name.length, true);
    // extra / comment / disk / attributes は 0 のまま
    central.setUint32(42, offset, true);
    centralParts.push(new Uint8Array(central.buffer), name);

    offset += 30 + name.length + data.length;
  }

  const centralSize = centralParts.reduce((sum, part) => sum + part.length, 0);
  const end = new DataView(new ArrayBuffer(22));
  end.setUint32(0, 0x06054b50, true); // end of central directory
  end.setUint16(8, SOURCE_FILES.length, true);
  end.setUint16(10, SOURCE_FILES.length, true);
  end.setUint32(12, centralSize, true);
  end.setUint32(16, offset, true);

  return new Blob(
    [...localParts, ...centralParts, new Uint8Array(end.buffer)] as BlobPart[],
    { type: "application/zip" },
  );
}
