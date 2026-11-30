"""Synthetic contract checks. No personal booking files or valid ticket codes."""
import json
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BUILDER = ROOT / 'mobile-travel-wallet/scripts/build_mobile_pdf.swift'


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


def build(folder, spec, expected=True, output='wallet.pdf'):
    inp = folder / 'input.json';inp.write_text(json.dumps(spec))
    proc = subprocess.run(['swift', '-module-cache-path', '/tmp/mobile-travel-wallet-swift-cache', str(BUILDER), str(inp), str(folder/output)], text=True, capture_output=True)
    if (proc.returncode == 0) != expected:
        raise AssertionError(proc.stdout + proc.stderr)
    if expected:
        assert (folder/output).read_bytes().startswith(b'%PDF-')
    else:
        assert not (folder/output).exists(), 'Failure must not leave a completed output'
    return proc.stdout + proc.stderr


def main():
    with tempfile.TemporaryDirectory(prefix='travel-wallet-test-') as tmp:
        p=Path(tmp);synthetic_pdf(p/'source.pdf')
        spec={'title':'Synthetic Wallet', 'pages':[
            {'id':'home','eyebrow':'SYNTHETIC','title':'Wallet','blocks':[
                {'type':'link','text':'Ticket code','target':'code'},
                {'type':'link','text':'Example map','url':'https://www.google.com/maps/search/?api=1&query=Example%20Station'},
                {'type':'link','text':'Example call','url':'tel:+12025550100'},
                {'type':'text','text':'Readable synthetic content. '*500}]},
            {'id':'code','eyebrow':'NOT A VALID TICKET','title':'Synthetic pattern','blocks':[
                {'type':'code','original_id':'original','crop':[30,390,140,140]}]}],
            'navigation':[{'label':'HOME','target':'home'},{'label':'CODE','target':'code'}],
            'originals':[{'id':'original','path':'source.pdf','page':1,'title':'Original synthetic pattern'}]}
        log=build(p,spec)
        assert 'Verified original code region' in log and 'preserved code regions' in log
        # Existing outputs are protected.
        proc=subprocess.run(['swift','-module-cache-path','/tmp/mobile-travel-wallet-swift-cache',str(BUILDER),str(p/'input.json'),str(p/'wallet.pdf')],capture_output=True)
        assert proc.returncode != 0 and b'Output exists' in proc.stderr
        bad=json.loads(json.dumps(spec));bad['pages'][0]['blocks'][0]['target']='absent'
        assert 'Missing link target' in build(p,bad,False,'bad-link.pdf')
        bad=json.loads(json.dumps(spec));bad['pages'][1]['blocks'][0]['crop']=[0,0,900,900]
        assert 'outside original' in build(p,bad,False,'bad-crop.pdf')
        bad=json.loads(json.dumps(spec));bad['originals'][0]['page']=0
        assert 'Cannot read original' in build(p,bad,False,'bad-page.pdf')
        bad=json.loads(json.dumps(spec));bad['pages'][0]['blocks'][1]['url']='javascript:alert(1)'
        assert 'Only HTTPS' in build(p,bad,False,'bad-url.pdf')
        bad=json.loads(json.dumps(spec));bad['originals'][0]['id']='home'
        assert 'unique' in build(p,bad,False,'bad-id.pdf')
        demo=json.loads((ROOT/'mobile-travel-wallet/assets/example.json').read_text())
        assert '0 preserved code regions' in build(p,demo,True,'no-evidence.pdf')
        print(log)
        print('PASS: real PDF generation, overflow pagination, code preservation, original appendix, links, overwrite protection, and invalid-input rejection')

if __name__=='__main__':main()
