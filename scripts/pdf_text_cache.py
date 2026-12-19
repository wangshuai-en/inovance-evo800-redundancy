#!/usr/bin/env python3
"""Extract page text from a local PDF into a JSONL cache for offline search.

Usage: python pdf_text_cache.py <input.pdf> <cache.jsonl> [pdftotext.exe]

If a pdftotext executable is supplied it is preferred (much faster on the
5000+ page iFA manual). Otherwise falls back to pypdf. The cache is written
atomically. This helper only reads the PDF.
"""
import json
import os
import subprocess
import sys
import tempfile
import time


def via_pdftotext(pdf_path, pdftotext_path):
    fd, txt_path = tempfile.mkstemp(prefix="inovance-pdf-", suffix=".txt")
    os.close(fd)
    try:
        # -layout keeps table rows together; -enc UTF-8 keeps Chinese text.
        rc = subprocess.run([pdftotext_path, "-enc", "UTF-8", "-layout", pdf_path, txt_path], stderr=subprocess.DEVNULL).returncode
        if rc != 0:
            raise RuntimeError("pdftotext exited with code %s" % rc)
        with open(txt_path, "r", encoding="utf-8", errors="replace") as fh:
            pages = fh.read().split("\f")
        if len(pages) > 1 and not pages[-1].strip():
            pages = pages[:-1]
        return pages, "pdftotext"
    finally:
        try:
            os.unlink(txt_path)
        except OSError:
            pass


def via_pypdf(pdf_path):
    try:
        import pypdf.generic._font as _font
        from pypdf import PdfReader
    except Exception as exc:  # pragma: no cover - environment dependent
        raise RuntimeError("pypdf is required when pdftotext is unavailable: " + str(exc))
    # The bundled iFA Chinese manual has a large /Widths array (>256 entries).
    # pypdf's conservative Simple-font security limit blocks it; this is a
    # trusted local vendor manual, so relax only that constant for this process.
    if hasattr(_font, "MAX_SIMPLE_FONT_CHARACTER_CODE"):
        _font.MAX_SIMPLE_FONT_CHARACTER_CODE = 65535
    reader = PdfReader(pdf_path)
    pages = []
    for page in reader.pages:
        try:
            pages.append(page.extract_text() or "")
        except Exception as exc:  # keep page numbering stable
            print("page extraction warning: %s" % exc, file=sys.stderr)
            pages.append("")
    return pages, "pypdf"


def main() -> int:
    if len(sys.argv) not in (3, 4):
        print("usage: pdf_text_cache.py <input.pdf> <cache.jsonl> [pdftotext.exe]", file=sys.stderr)
        return 2
    pdf_path, cache_path = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
    pdftotext_path = sys.argv[3] if len(sys.argv) == 4 else None
    if not os.path.isfile(pdf_path):
        print("PDF not found: " + pdf_path, file=sys.stderr)
        return 2
    started = time.time()
    engine = ""
    try:
        if pdftotext_path and os.path.isfile(pdftotext_path):
            pages, engine = via_pdftotext(pdf_path, pdftotext_path)
        else:
            pages, engine = via_pypdf(pdf_path)
    except Exception as exc:
        print("extract failed: " + str(exc), file=sys.stderr)
        return 3
    os.makedirs(os.path.dirname(cache_path), exist_ok=True)
    tmp_path = cache_path + ".tmp-" + str(os.getpid())
    empty_pages = 0
    with open(tmp_path, "w", encoding="utf-8", newline="\n") as out:
        for number, text in enumerate(pages, 1):
            if not text.strip():
                empty_pages += 1
            out.write(json.dumps({"page": number, "text": text}, ensure_ascii=False) + "\n")
    os.replace(tmp_path, cache_path)
    print("CACHED engine=%s pages=%d empty=%d sec=%.1f file=%s" % (engine, len(pages), empty_pages, time.time() - started, os.path.basename(cache_path)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
