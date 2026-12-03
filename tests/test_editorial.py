"""Rebuild all fictional locale fixtures and enforce the editorial PDF contract."""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

SKILL = Path(__file__).resolve().parents[1] / "mobile-travel-wallet"
CASES = Path(__file__).resolve().parent / "fixtures/locales"
EXPECTED = {
    "en": ("HOME", "ltr"), "zh-Hans": ("首页", "ltr"),
    "zh-Hant": ("首頁", "ltr"), "ja": ("ホーム", "ltr"),
    "de": ("START", "ltr"), "ar": ("الرئيسية", "rtl"),
}


def synthetic_pdf(path):
    # A geometric fixture, NOT a QR/Aztec barcode or usable ticket.
    marks = ['0 g']
    for i in range(20):
        for j in range(20):
            if (i * 7 + j * 11) % 5 < 2:
                marks.append(f'{40+i*6} {400+j*6} 5 5 re f')
    marks.append('BT /F1 18 Tf 40 700 Td (SYNTHETIC - NOT A TICKET) Tj ET')
    stream = '\n'.join(marks).encode()
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>',
               b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
               b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
               b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
               b'<< /Length '+str(len(stream)).encode()+b' >>\nstream\n'+stream+b'\nendstream']
    data = bytearray(b'%PDF-1.4\n'); offsets = [0]
    for i, obj in enumerate(objects, 1):
        offsets.append(len(data));data.extend(f'{i} 0 obj\n'.encode()+obj+b'\nendobj\n')
    start = len(data);data.extend(f'xref\n0 {len(objects)+1}\n0000000000 65535 f \n'.encode())
    for offset in offsets[1:]:data.extend(f'{offset:010d} 00000 n \n'.encode())
    data.extend(f'trailer\n<< /Size {len(objects)+1} /Root 1 0 R >>\nstartxref\n{start}\n%%EOF'.encode())
    path.write_bytes(data)



def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    builder = folder / "wallet"
    subprocess.run(["swiftc", "-module-cache-path", str(Path(tempfile.gettempdir()) / "mobile-travel-wallet-swift-cache"),
                    str(SKILL / "scripts/build_editorial_pdf.swift"), "-o", str(builder)],
                   check=True)
    source = folder / "source.pdf"
    synthetic_pdf(source)

    def render(name, data, error=None, evidence=None):
        spec = folder / f"{name}.json"
        out = folder / f"{name}.pdf"
        qa = folder / f"{name}-qa"
        spec.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        run = subprocess.run([str(builder), str(spec), str(source) if evidence is None else evidence, str(out), str(qa)],
                             text=True, capture_output=True)
        if error:
            assert run.returncode != 0 and error in run.stderr, run.stderr
            assert not out.exists()
            return None
        assert run.returncode == 0, run.stdout + run.stderr
        assert out.read_bytes().startswith(b"%PDF-")
        return json.loads((qa / "validation.json").read_text())

    for tag, (home, direction) in EXPECTED.items():
        data = json.loads((CASES / f"{tag}.json").read_text())
        result = render(tag, data, evidence="-")
        assert result["labels"]["home"] == home, result
        assert result["layoutDirection"] == direction, result
        assert result["authored"] == result["bookmarks"] == 3
        assert result["verifiedLinks"] == 11
        assert max(result["bodyBottom"].values()) < 748
        print(f"{tag}: 3 pages; 11 links; {direction}")

    base = json.loads((CASES / "de.json").read_text())
    base["pages"][0]["blocks"].extend([
        {"kind": "link", "target": "overview", "text": "Eine längere deutschsprachige Beschriftung für den Vergleich mehrerer Reiseabschnitte"},
        {"kind": "daygrid", "items": [{"label": "Eine lange Überschrift, die in die nächste Zeile umbricht", "target": "codes"}]},
    ])
    base["originals"] = [{"id": "source", "title": "Unveränderte Originalseite", "page": 1}]
    result = render("long-labels", base)
    assert result["verifiedLinks"] == 13 and result["untouchedOriginals"] == 1
    render("missing-evidence", base, "An evidence PDF is required", evidence="-")
    marked = json.loads(json.dumps(base))
    marked["pages"][2]["blocks"].insert(0, {"kind": "code", "target": "source", "crop": [30,390,140,140]})
    result = render("preserve-pattern", marked)
    assert result["untouchedOriginals"] == 1 and result["verifiedByPixels"] == 1
    marked["pages"][2]["blocks"][0]["crop"] = [0,0,900,900]
    render("bad-crop", marked, "Invalid code crop")

    base["locale"] = "es"
    render("missing-labels", base, "Provide localized labels")
    base["labels"] = {"home": "Inicio", "tickets": "Billetes", "proof": "Justificantes", "localTimes": "Guía de viaje / hora local"}
    assert render("custom-ltr", base)["labels"]["home"] == "Inicio"

    base["pages"][0]["blocks"].append({"kind": "body", "text": "Exceso de contenido. " * 400})
    render("overflow", base, "overflows body")
    print("PASS: all locale fixtures, long-label reflow, custom language, source preservation, and overflow rejection")


if __name__ == "__main__":
    if len(sys.argv) == 2:
        main(Path(sys.argv[1]).resolve())
    else:
        with tempfile.TemporaryDirectory(prefix="travel-wallet-editorial-") as folder:
            main(Path(folder))
