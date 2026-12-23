import 'dart:io';

import 'package:pocket_judge/card_search/card.dart' as card_model;
import 'package:pocket_judge/riot_api/riftbound_content.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.length > 2) {
    stderr.writeln(
      'Usage: dart run data_gen/riftbound_content_preview.dart '
      '<riot-response.json> [preview.html]',
    );
    exitCode = 64;
    return;
  }

  final content = RiftboundContent.decode(await File(args[0]).readAsString());
  final output = File(
    args.length == 2 ? args[1] : 'build/riftbound-content-preview.html',
  );
  await output.parent.create(recursive: true);
  await output.writeAsString(_renderPreview(content));
  stdout.writeln('Preview written to ${output.absolute.path}');
}

String _renderPreview(RiftboundContent content) {
  final sets = content.sets.map((set) {
    final cards = set.cards.map((card) {
      final model = card.toCardModel(set);
      final searchText = [
        model.name,
        model.subtitle,
        model.set.label,
        model.set.setId,
        model.text.rich,
        model.text.effect,
        model.text.flavour,
        model.classification.type?.join(' '),
        model.classification.domain?.join(' '),
        model.classification.rarity,
        model.tags?.join(' '),
      ].whereType<String>().join(' ').toLowerCase();
      final artwork = model.media.imageUrl;
      final imageUrl = _safeImageUrl(artwork);
      final image = imageUrl != null
          ? '<img src="${_escape(imageUrl)}" alt="${_escape(model.name)}" loading="lazy">'
          : artwork == null
          ? '<div class="image-placeholder">No artwork URL</div>'
          : '<div class="image-placeholder">Artwork path: ${_escape(artwork)}</div>';

      return '''
        <article class="card" data-search="${_escape(searchText)}">
          <div class="art">$image</div>
          <div class="body">
            <div class="eyebrow">${_escape(model.classification.rarity ?? 'Rarity unavailable')} · #${model.collectorNumber ?? '—'}</div>
            <h2>${_escape(model.name)}</h2>
            ${_field('Subtitle', model.subtitle)}
            ${_field('Type', model.classification.type?.join(', '))}
            ${_field('Faction', model.classification.domain?.join(', '))}
            ${_field('Stats', _stats(model))}
            ${_field('Tags', model.tags?.join(', '))}
            ${_field('Card ID', model.riftboundId)}
            <p class="description">${_escape(model.text.rich ?? 'No description')}</p>
            ${model.text.effect == null ? '' : '<p class="effect"><strong>Effect:</strong> ${_escape(model.text.effect!)}</p>'}
            ${model.text.flavour == null ? '' : '<p class="flavor">${_escape(model.text.flavour!)}</p>'}
          </div>
        </article>
      ''';
    }).join();

    return '''
      <section class="set">
        <h2 class="set-heading">${_escape(set.name)} <span>${_escape(set.id)} · ${set.cards.length} cards</span></h2>
        <div class="grid">$cards</div>
      </section>
    ''';
  }).join();

  final count = content.sets.fold<int>(
    0,
    (total, set) => total + set.cards.length,
  );

  return '''<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Riftbound API content preview</title>
  <style>
    :root { color-scheme: dark; font: 15px/1.45 system-ui, sans-serif; background: #101923; color: #e8edf2; }
    * { box-sizing: border-box; }
    body { margin: 0; }
    header { position: sticky; top: 0; z-index: 1; padding: 18px max(20px, calc((100% - 1440px) / 2)); background: #172431f2; border-bottom: 1px solid #354656; backdrop-filter: blur(12px); }
    h1 { margin: 0 0 5px; font-size: 22px; }
    .meta, .eyebrow { color: #a9bac8; }
    .toolbar { display: flex; gap: 16px; align-items: center; flex-wrap: wrap; margin-top: 12px; }
    input { width: min(440px, 100%); padding: 10px 12px; color: inherit; background: #0e171f; border: 1px solid #526575; border-radius: 7px; }
    main { max-width: 1440px; margin: auto; padding: 24px 20px; }
    .set { margin-bottom: 36px; }
    .set-heading { display: flex; align-items: baseline; gap: 12px; margin: 0 0 14px; color: #f0c77b; }
    .set-heading span { color: #a9bac8; font-size: 14px; font-weight: normal; }
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(270px, 1fr)); gap: 14px; }
    .card { display: grid; grid-template-columns: 108px minmax(0, 1fr); overflow: hidden; min-height: 180px; background: #192633; border: 1px solid #354656; border-radius: 10px; }
    .art { display: flex; align-items: center; justify-content: center; overflow: hidden; background: #111a22; }
    .art img { display: block; width: 100%; height: 100%; min-height: 180px; object-fit: cover; }
    .image-placeholder { padding: 8px; color: #a9bac8; text-align: center; font-size: 12px; }
    .body { padding: 12px; min-width: 0; }
    h2 { margin: 3px 0 8px; font-size: 16px; line-height: 1.25; }
    .eyebrow { font-size: 11px; text-transform: uppercase; letter-spacing: .04em; }
    .field { margin: 3px 0; color: #c6d1da; font-size: 12px; overflow-wrap: anywhere; }
    .field strong { color: #93a8b8; }
    .description, .effect, .flavor { margin: 9px 0 0; font-size: 13px; white-space: pre-wrap; overflow-wrap: anywhere; }
    .flavor { color: #a9bac8; font-style: italic; }
    [hidden] { display: none !important; }
    @media (max-width: 520px) { header { position: static; } .grid { grid-template-columns: 1fr; } }
  </style>
</head>
<body>
  <header>
    <h1>Riftbound API content preview</h1>
    <div class="meta">Version: ${_escape(content.version ?? '—')} · Updated: ${_escape(content.lastUpdated ?? '—')} · ${content.sets.length} sets · $count cards</div>
    <div class="toolbar"><input id="filter" type="search" placeholder="Filter by name, text, set, type, or faction"><span id="visible-count" class="meta">$count cards shown</span></div>
  </header>
  <main>$sets</main>
  <script>
    const filter = document.querySelector('#filter');
    const cards = [...document.querySelectorAll('.card')];
    const count = document.querySelector('#visible-count');
    filter.addEventListener('input', () => {
      const query = filter.value.trim().toLowerCase();
      let visible = 0;
      for (const card of cards) {
        const matches = card.dataset.search.includes(query);
        card.hidden = !matches;
        if (matches) visible++;
      }
      count.textContent = visible + ' cards shown';
      for (const section of document.querySelectorAll('.set')) {
        section.hidden = !section.querySelector('.card:not([hidden])');
      }
    });
  </script>
</body>
</html>
''';
}

String _stats(card_model.CardModel model) {
  final attributes = model.attributes;
  return [
    if (attributes.energy != null) 'Energy ${attributes.energy}',
    if (attributes.might != null) 'Might ${attributes.might}',
    if (attributes.cost != null) 'Cost ${attributes.cost}',
    if (attributes.power != null) 'Power ${attributes.power}',
    if (attributes.powerText != null) 'Power ${attributes.powerText}',
  ].join(' · ');
}

String _field(String label, String? value) {
  if (value == null || value.isEmpty) return '';
  return '<p class="field"><strong>${_escape(label)}:</strong> ${_escape(value)}</p>';
}

String? _safeImageUrl(String? value) {
  if (value == null || !_isHttpsImageUrl(value)) return null;
  return value;
}

bool _isHttpsImageUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

String _escape(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
