#!/usr/bin/env python3
"""Godot 4.3 웹 내보내기 결과를 폰에서 열기 좋게 다듬는다.

- index.wasm(약 35MB)을 gzip으로 압축해 index.wasm.gz(약 8MB)로 바꾼다.
  페이지에서 fetch를 감싸 받은 뒤 브라우저의 DecompressionStream으로 풀어 Godot에 넘긴다.
  (호스팅이 Content-Encoding으로 이미 풀어서 보내도 동작하도록 첫 바이트로 판별한다.)
- user:// 영구 저장(IndexedDB)을 끈다. 샌드박스 iframe 등 저장소가 막힌 곳에서도 시작되게.
- 글꼴 라이선스 파일을 함께 넣는다.
- 세로 화면일 때 "가로로 돌려 주세요" 안내를 띄운다.

사용법: godot --headless --export-release "Web" build/web/index.html
        python3 tools/web_postprocess.py build/web
"""
import gzip
import pathlib
import shutil
import sys

SHIM = """<script>
(function () {
  // index.wasm 요청을 index.wasm.gz로 바꿔 받고, gzip이면 풀어서 돌려준다.
  const origFetch = window.fetch.bind(window);
  window.fetch = function (input, init) {
    const url = typeof input === 'string' ? input : (input && input.url) || '';
    if (!/\\.wasm$/.test(url.split('?')[0])) {
      return origFetch(input, init);
    }
    return origFetch(url + '.gz', init).then(function (res) {
      if (!res.ok) { return res; }
      return res.arrayBuffer().then(function (buf) {
        const b = new Uint8Array(buf, 0, 2);
        if (b[0] === 0x1f && b[1] === 0x8b) {
          if (!('DecompressionStream' in window)) {
            throw new Error('이 브라우저는 압축 해제를 지원하지 않아요. iOS 16.4 이상이나 최신 브라우저에서 열어 주세요.');
          }
          const stream = new Blob([buf]).stream().pipeThrough(new DecompressionStream('gzip'));
          return new Response(stream).arrayBuffer();
        }
        return buf;
      }).then(function (wasm) {
        return new Response(wasm, { status: 200, headers: { 'Content-Type': 'application/wasm', 'Content-Length': String(wasm.byteLength) } });
      });
    });
  };
})();
</script>
"""

ROTATE = """<style>
#rotate-hint{display:none;position:fixed;left:0;right:0;top:0;z-index:5;padding:10px 14px;text-align:center;
font:600 15px/1.4 system-ui,sans-serif;color:#7FE7DC;background:#0B1026d9;pointer-events:none}
@media (orientation:portrait) and (pointer:coarse){#rotate-hint{display:block}}
</style>
"""


def main(out_dir: str) -> None:
    out = pathlib.Path(out_dir)
    wasm = out / "index.wasm"
    html = out / "index.html"
    if wasm.exists():
        (out / "index.wasm.gz").write_bytes(gzip.compress(wasm.read_bytes(), compresslevel=9, mtime=0))
        wasm.unlink()
    text = html.read_text(encoding="utf-8")
    if "window.fetch = function" not in text:
        text = text.replace('<script src="index.js"></script>', SHIM + '<script src="index.js"></script>', 1)
    if "rotate-hint" not in text:
        text = text.replace("</head>", ROTATE + "</head>", 1)
        text = text.replace("<body>", '<body>\n\t\t<div id="rotate-hint">폰을 가로로 돌리면 화면이 커져요</div>', 1)
    text = text.replace('"gdextensionLibs":[]}', '"gdextensionLibs":[],"persistentPaths":[]}', 1)
    text = text.replace('<html lang="en">', '<html lang="ko">', 1)
    text = text.replace(
        "<title>project-game</title>",
        "<title>project-game 웹 빌드</title>\n\t\t<meta name=\"claude:search\" content=\"Godot 4로 만든 오리지널 벨트스크롤 액션 토이 프로젝트의 웹 빌드. "
        "달빛 정원에서 캐릭터를 좌우와 깊이 방향으로 움직이고, 폰에서는 화면 왼쪽을 끌어 가상 패드로 이동한다. "
        "횡스크롤 액션 게임 프로토타입.\">",
        1,
    )
    html.write_text(text, encoding="utf-8")
    # 글꼴 라이선스(OFL)는 글꼴이 들어간 배포본에 함께 넣어야 한다
    for lic in (pathlib.Path(__file__).resolve().parents[1] / "assets" / "fonts").glob("*-LICENSE.txt"):
        shutil.copy(lic, out / lic.name)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/web")
