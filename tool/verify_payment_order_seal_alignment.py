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
        # Long registered names wrap. The rendered seal is anchored to the
        # right end of the final printed line, not the first matching span.
        expected_name = company_name * (20 if name == 'invoice-order-acceptance-long.pdf' else 4 if name == 'payment-long.pdf' else 1)
        chars = [c for b in page.get_text('rawdict')['blocks']
                 for line in b.get('lines', []) for span in line['spans']
                 if span.get('color', 0) == 0 for c in span['chars']
                 if not c['c'].isspace()]
        visible = ''.join(c['c'] for c in chars)
        start = visible.find(expected_name)
        if start < 0:
            raise AssertionError(f'{name}: complete issuer company name missing')
        printed = chars[start:start + len(expected_name)]
        final_y = max((c['bbox'][1] + c['bbox'][3]) / 2 for c in printed)
        boxes = [c['bbox'] for c in printed
                 if abs((c['bbox'][1] + c['bbox'][3]) / 2 - final_y) < 2]
        name_box = (min(b[0] for b in boxes), min(b[1] for b in boxes),
                    max(b[2] for b in boxes), max(b[3] for b in boxes))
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
