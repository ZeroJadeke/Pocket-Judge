import json
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import urlparse
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parents[2]
INDEX_URL = 'https://www.riftboundfaq.com/llms.txt'
GALLERY_FILE = ROOT / 'lib' / 'assets' / 'scraped_gallery.json'
OUTPUT_FILE = ROOT / 'lib' / 'assets' / 'riftboundfaqs.json'

MARKDOWN_LINK = re.compile(r'\[([^\[\]]+)\]\((https?://[^\s)]+)\)')
ANCHOR = re.compile(r'\[#([^\]]*)\]')


def fetch(url):
    request = Request(url, headers={'User-Agent': 'Pocket-Judge-FAQ-Parser/1.0'})
    with urlopen(request, timeout=30) as response:
        return response.read().decode('utf-8')


def page_urls(index):
    urls = []
    for _, url in MARKDOWN_LINK.findall(index):
        parsed = urlparse(url)
        if parsed.scheme == 'https' and parsed.netloc == 'www.riftboundfaq.com' and parsed.path.endswith('.md'):
            if url not in urls:
                urls.append(url)
    if not urls:
        raise ValueError('No Markdown pages found in the FAQ index')
    return urls


def gallery_sets(cards):
    result = {}
    for card in cards:
        name = card.get('name')
        set_id = (card.get('set') or {}).get('set_id')
        if name and set_id:
            result.setdefault(name.casefold(), set()).add(set_id.upper())
    return result


def card_set(name, preamble, url, sets):
    if '/rulings/cards/' not in urlparse(url).path:
        return ''

    candidates = sets.get(name.casefold(), set())
    card_link = re.search(
        r'\[Current card text\]\(https://www\.riftboundfaq\.com/card/([^/]+)/',
        preamble,
        re.IGNORECASE,
    )
    source_set = card_link.group(1).upper() if card_link else None
    if source_set in candidates:
        return source_set
    if len(candidates) == 1:
        return next(iter(candidates))
    if not candidates and source_set:
        print(f'Warning: {name} not found in gallery; using source set {source_set}', file=sys.stderr)
        return source_set
    if not candidates:
        print(f'Warning: no set found for {name} ({url})', file=sys.stderr)
        return ''
    raise ValueError(f'Ambiguous gallery sets for {name}: {sorted(candidates)}')


def clean_text(text):
    text = MARKDOWN_LINK.sub(lambda match: match.group(1), text)
    text = ANCHOR.sub('', text)
    result = []
    depth = 0
    for char in text:
        if char == '(':
            depth += 1
        elif char == ')' and depth:
            depth -= 1
        elif not depth:
            result.append(char)
    text = ''.join(result)
    text = '\n'.join(re.sub(r'[ \t]+', ' ', line).strip() for line in text.splitlines())
    return re.sub(r'\n{3,}', '\n\n', text).strip()


def parse_page(markdown, url, sets):
    title = re.search(r'^# (.+?)\s*$', markdown, re.MULTILINE)
    if not title:
        raise ValueError(f'Missing page title: {url}')
    headings = list(re.finditer(r'^## (.+?)\s*$', markdown, re.MULTILINE))
    if not headings:
        raise ValueError(f'No FAQ entries found: {url}')

    name = clean_text(title.group(1))
    faqs = []
    for index, heading in enumerate(headings):
        end = headings[index + 1].start() if index + 1 < len(headings) else len(markdown)
        question = clean_text(heading.group(1))
        answer = clean_text(markdown[heading.end():end])
        if not question or not answer:
            raise ValueError(f'Empty FAQ question or answer on {url}')
        faqs.append({'question': question, 'answer': answer})

    return {
        'name': name,
        'set': 'NULL',
        'sourceUrl': url[:-3] if url.lower().endswith('.md') else url,
        'faqs': faqs,
    }


def main():
    cards = json.loads(GALLERY_FILE.read_text(encoding='utf-8'))
    sets = gallery_sets(cards)
    urls = page_urls(fetch(INDEX_URL))
    with ThreadPoolExecutor(max_workers=6) as pool:
        pages = list(pool.map(fetch, urls))
    entries = [parse_page(page, url, sets) for url, page in zip(urls, pages)]
    OUTPUT_FILE.write_text(
        json.dumps(entries, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print(f'Wrote {len(entries)} pages and {sum(len(entry["faqs"]) for entry in entries)} entries to {OUTPUT_FILE}')


if __name__ == '__main__':
    main()
