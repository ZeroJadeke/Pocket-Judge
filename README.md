# Pocket Judge

A Riftbound Judge-focused mobile application with hyperlinked rules and policy documents. Examples and linked rules are formatted for accessibility, and each **FAQ** released by Riot is available in the app for ease of use.
Features a full Card Gallery with Errata and Bans accurately reflected, and a robust syntax search to obtain accurate card text without a hassle!

In Settings, disable animations to show recent searches immediately and remove
rule search highlights immediately after selecting a rule.

## Building the project

At minimum, you'll need to run `dart run build_runner build` to generate the rest of the models that the database uses.

## Previewing Riot content

Save a Riftbound content API response as JSON, then generate a searchable HTML preview:

```sh
dart run data_gen/riftbound_content_preview.dart path/to/riot-response.json
```

The preview is written to `build/riftbound-content-preview.html` by default. An optional second argument selects another output path. Card data is displayed after conversion to the app's `CardModel`.

**Note:** Certain portions of the project, including the key to sign bundles, are _not_ included.

## Privacy Policy

Pocket Judge does not collect any data, and it never will. 
**Google** may collect data listed under **Privacy.md.**

## Ownership

Originally created by Andrew Villarrubia and Tobias Vyseri (https://github.com/Villawhatever/pocket-judge)

As of 04/12/2026, I (Zero Jadeke) have taken over active development of this app, with the help of Tobais Vyseri.

## Legalese

Pocket Judge was created under Riot Games' "Legal Jibber Jabber" policy using assets owned by Riot Games.  Riot Games does not endorse or sponsor this project.
 
