"""Rebuild all fictional locale fixtures and enforce the editorial PDF contract."""
import json
import subprocess
import sys
import tempfile
from pathlib import Path
from test_build import synthetic_pdf

SKILL = Path(__file__).resolve().parents[1] / "mobile-travel-wallet"
CASES = SKILL / "assets/editorial-locales"
EXPECTED = {
    "en": ("HOME", "ltr"), "zh-Hans": ("首页", "ltr"),
    "zh-Hant": ("首頁", "ltr"), "ja": ("ホーム", "ltr"),
    "de": ("START", "ltr"), "ar": ("الرئيسية", "rtl"),
}


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    builder = folder / "wallet"
    subprocess.run(["swiftc", "-module-cache-path", str(Path(tempfile.gettempdir()) / "mobile-travel-wallet-swift-cache"),
                    str(SKILL / "scripts/build_editorial_pdf.swift"), "-o", str(builder)],
                   check=True)
    source = folder / "source.pdf"
    synthetic_pdf(source)

    def render(name, data, error=None):
        spec = folder / f"{name}.json"
        out = folder / f"{name}.pdf"
        qa = folder / f"{name}-qa"
        spec.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        run = subprocess.run([str(builder), str(spec), str(source), str(out), str(qa)],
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
        result = render(tag, data)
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
