"""Inspect the actual generated company-name seal overlay; no production access."""
from pathlib import Path
import sys
import fitz

proof = Path(sys.argv[1] if len(sys.argv) > 1 else 'build/payment-order-proof')
cases=[('payment-order.pdf',1,'株式会社発注'),('payment-long.pdf',1,'株式会社発注')]
if '--all' in sys.argv:
    cases += [('invoice-with-acceptance.pdf',1,'株式会社受注'),
              ('invoice-with-automatic-acceptance.pdf',1,'株式会社受注'),
              ('invoice-order-acceptance-long.pdf',0,'株式会社受注'),
              ('standalone-order.pdf',0,'株式会社自社'),
              ('standalone-acceptance.pdf',0,'株式会社自社')]
for name,page_index,company_name in cases:
    source = proof / name
    appendix = source.with_name(source.stem + '.appendix.pdf')
    if page_index == 1 and appendix.exists():
        source, page_index = appendix, 0
    with fitz.open(source) as document:
        page = document[page_index]
        spans = [s for b in page.get_text('dict')['blocks'] for l in b.get('lines', []) for s in l['spans']]
        names = [s for s in spans if company_name in s['text'] and s.get('color', 0) == 0]
        if not names:
            raise AssertionError(f'{name}: issuer company name missing')
        name_box = names[0]['bbox']
        image = page.get_pixmap(matrix=fitz.Matrix(1.5, 1.5), alpha=False)
        samples = image.samples
        red_points = []
        for y in range(image.height):
            start = y * image.stride
            for x in range(image.width):
                at = start + x * image.n
                if samples[at] > 170 and samples[at+1] < 110 and samples[at+2] < 110:
                    red_points.append((x/1.5, y/1.5))
        if not red_points:
            raise AssertionError(f'{name}: seal missing')
        left=min(x for x,y in red_points);right=max(x for x,y in red_points)
        top=min(y for x,y in red_points);bottom=max(y for x,y in red_points)
        if min(right,name_box[2]) <= max(left,name_box[0]) or min(bottom,name_box[3]) <= max(top,name_box[1]):
            raise AssertionError(f'{name}: registered seal does not overlap issuer company name')
        if abs((top+bottom)/2-(name_box[1]+name_box[3])/2)>10:
            raise AssertionError(f'{name}: seal is not vertically aligned to issuer company name')
print('PASS registered-seal overlay on exact issuer company name for',len(cases),'generated PDFs')
