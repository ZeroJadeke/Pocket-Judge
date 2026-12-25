import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import parse_riftbound_faqs
from parse_riftbound_faqs import clean_text, gallery_sets, page_urls, parse_page


class RiftboundFaqParserTest(unittest.TestCase):
    def test_index_includes_all_markdown_categories_once(self):
        index = '''
[Card](https://www.riftboundfaq.com/rulings/cards/example.md)
[Mechanic](https://www.riftboundfaq.com/rulings/mechanics/example.md)
[Errata](https://www.riftboundfaq.com/rulings/card-text-updates.md)
[Duplicate](https://www.riftboundfaq.com/rulings/cards/example.md)
[Other](https://www.riftboundfaq.com/rulings/cards/llms-full.txt)
'''
        self.assertEqual(len(page_urls(index)), 3)

    def test_page_parsing_strips_link_destinations_and_excludes_preamble(self):
        markdown = '''# Sample Card

**[Current card text](https://www.riftboundfaq.com/card/ven/001/sample-card)**
Not an answer.

## First question? [#first]

Yes. (Ignore this (including nested text).)
[Another card](https://example.com/card) and [Hidden]. [CR 123.4](https://example.com/rules#R123.4)

## Second question? [#second]

No.
'''
        sets = gallery_sets([
            {'name': 'Sample Card', 'set': {'set_id': 'VEN'}},
            {'name': 'Sample Card', 'set': {'set_id': 'OGN'}},
        ])
        result = parse_page(markdown, 'https://www.riftboundfaq.com/rulings/cards/sample-card.md', sets)
        self.assertEqual(result['name'], 'Sample Card')
        self.assertEqual(result['set'], 'NULL')
        self.assertEqual(
            result['sourceUrl'],
            'https://www.riftboundfaq.com/rulings/cards/sample-card',
        )
        self.assertEqual(result['set'], 'NULL')
        self.assertEqual(len(result['faqs']), 2)
        self.assertEqual(result['faqs'][0]['question'], 'First question?')
        self.assertEqual(
            result['faqs'][0]['answer'],
            'Yes.\nAnother card and [Hidden]. CR 123.4',
        )
        self.assertNotIn('https://', result['faqs'][0]['answer'])
        self.assertEqual(result['faqs'][1]['answer'], 'No.')

    def test_non_card_page_has_no_set(self):
        page = '# Topic\n\n## Question? [#anchor]\n\nAnswer.\n'
        result = parse_page(page, 'https://www.riftboundfaq.com/rulings/mechanics/topic.md', {})
        self.assertEqual(result['set'], 'NULL')

    def test_clean_text_removes_parentheses_and_anchors(self):
        self.assertEqual(clean_text('Text (aside) [#anchor] [Keyword]'), 'Text [Keyword]')

    def test_missing_headings_are_errors(self):
        with self.assertRaises(ValueError):
            parse_page('# Title\n\nNo entries.', 'https://example.com/example.md', {})

    def test_main_writes_faq_format(self):
        page_url = 'https://www.riftboundfaq.com/rulings/cards/sample.md'
        responses = {
            parse_riftbound_faqs.INDEX_URL: f'[Sample]({page_url})',
            page_url: '# Sample\n\n## Question?\n\nAnswer.\n',
        }
        with tempfile.TemporaryDirectory() as temp_dir:
            gallery = Path(temp_dir) / 'gallery.json'
            output = Path(temp_dir) / 'faqs.json'
            gallery.write_text(
                json.dumps([{'name': 'Sample', 'set': {'set_id': 'VEN'}}]),
                encoding='utf-8',
            )
            with (
                patch.object(parse_riftbound_faqs, 'GALLERY_FILE', gallery),
                patch.object(parse_riftbound_faqs, 'OUTPUT_FILE', output),
                patch.object(parse_riftbound_faqs, 'fetch', side_effect=responses.__getitem__),
                contextlib.redirect_stdout(io.StringIO()),
            ):
                parse_riftbound_faqs.main()
            self.assertEqual(
                json.loads(output.read_text(encoding='utf-8')),
                [{'name': 'Sample', 'set': 'NULL',
                  'sourceUrl': 'https://www.riftboundfaq.com/rulings/cards/sample',
                  'faqs': [
                    {'question': 'Question?', 'answer': 'Answer.'},
                ]}],
            )


if __name__ == '__main__':
    unittest.main()
