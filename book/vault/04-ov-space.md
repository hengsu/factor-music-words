# Space と外部実行版

作曲エディタ Space は、この体系の TypeScript 移植です。フレーズ提案、手入力（Factor DSL と ABC 記譜法の両方）、展開支援、和声チェック、その都度の視聴（Run/Stop/Loop）、楽譜 PDF と HTML の出力を備えます。Sonic Pi の「書いてすぐ鳴らす」体験を参考にしつつ、正本は Factor DSL と純正律・楽譜出力に置いています。

二重管理のずれを防ぐため、調律表・展開罰点・和声分類などのデータは本体の Factor 定数から生成され、ずれ検出がテストに接続されています。実際に、純正音程表のドリフトがこの仕組みで見つかりました。外部実行版は互換層により Muse の外で `bun install && bun run build && bun run start` で動きます。音色は Karplus-Strong 弦モデル＋ペダル持続で、生成側の Markdown 音声は FluidSynth＋MS Basic のレンダリング（無ければ合成にフォールバック）です。

## 証拠

- [code] `composition-editor/client/src/audio.ts:1` — 弦モデルとペダル持続が実装されている
- [code] `tools/sync-space-data.py:10` — 本体→Space 同期の生成器がある
- [doc] `composition-editor/README.md:65` — 外部実行の手順が README にある

次：[[05-ov-verify|検証の作法]]
