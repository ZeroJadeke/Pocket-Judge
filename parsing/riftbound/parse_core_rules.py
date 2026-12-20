import json
import re
from pathlib import Path

script_dir = Path(__file__).resolve().parent
filename = script_dir / 'core-rules.txt'
with open(filename, 'r', encoding='utf8') as f:
    data = f.read()

cards_file = script_dir.parents[1] / 'lib' / 'assets' / 'cards.json'
cards = json.loads(cards_file.read_text(encoding='utf8'))
blacklist_file = script_dir.parents[1] / 'lib' / 'assets' / 'blacklist.json'
blacklisted_names = {
    name.casefold()
    for name in json.loads(blacklist_file.read_text(encoding='utf8'))
    if isinstance(name, str)
}
plain_card_names = set()
subtitle_card_names = set()
names_with_subtitles = set()
for card_set in cards['data']['sets']:
    for card in card_set['cards']:
        name = card.get('name')
        if not isinstance(name, str) or not name:
            continue

        if name.casefold() in blacklisted_names:
            continue

        subtitle = card.get('subtitle')
        if isinstance(subtitle, str) and subtitle.strip():
            names_with_subtitles.add(name.casefold())
            name_and_subtitle = f'{name}, {subtitle.strip()}'
            if name_and_subtitle.casefold() not in blacklisted_names:
                subtitle_card_names.add(name_and_subtitle)
        else:
            plain_card_names.add(name)

card_names = subtitle_card_names | {
    name
    for name in plain_card_names
    if name.casefold() not in names_with_subtitles
    and name.casefold() not in blacklisted_names
}

card_name_pattern = re.compile(
    r'(?<![\w{])('
    + '|'.join(
        re.escape(name)
        for name in sorted(card_names, key=lambda name: (-len(name), name.casefold(), name))
    )
    + r')(?![\w}])',
    flags=re.IGNORECASE,
)


def link_card_names(text):
    return card_name_pattern.sub(r'{\1}', text)


pattern = r'^(\d{3,}(?:\.(?:\d+)?\.?(?:\w+)?){0,5}) (.+?)(?=^\d{3,}(?:\.(?:\d+)?\.?(?:\w+)?){0,5} |\Z)'
matches = re.findall(pattern, data, flags=re.DOTALL | re.MULTILINE)
rules = []

for match in matches:
    number = match[0]
    text = link_card_names(match[1])
    print(f'{number}: {text}')
    rules.append({
        'number': number,
        'text': text.replace('”', '"').rstrip()
    })

output = script_dir.parents[1] / 'lib' / 'assets' / 'core_rules.json'
output.write_text(json.dumps(rules, ensure_ascii=False, indent=2), encoding='utf8')