# -*- coding: utf-8 -*-
"""Gate: every CFR section the rendered text asserts must appear in the sources line.
Option strings count only when they are the question's correct answer (a distractor is not a claim)."""

# Bump when this gate learns a shape it could not judge before: every declaration
# naming the old value goes STALE and has to be re-checked.
GATE_VERSION = '2'
import io, re, sys

def _strings_file(app):
    # 104 apps keep the table at lib/core/strings.dart, 15 at lib/core/l10n/strings.dart and one
    # at lib/l10n/strings.dart. A hard-coded path crashed the gate on those 16 instead of reading
    # them, so find the file and fail naming it when it is absent.
    import glob, os
    hits = sorted(glob.glob(app + '/lib/**/strings.dart', recursive=True))
    if not hits:
        return None
    pref = [h for h in hits if h.endswith('/core/strings.dart')]
    return (pref or hits)[0]


def main(app):
    app = app.rstrip('/')
    f = _strings_file(app)
    if not f:
        print('FAIL %s: no lib/**/strings.dart, so this gate has no table to read' % app)
        return 1
    print('table: %s' % f[len(app):].lstrip('/'))
    s = io.open(f, encoding='utf-8').read()
    # Both quote styles: Dart uses double quotes for any value containing an apostrophe,
    # and the old single-quote-only parse made this gate skip (and pass) on such an app.
    pairs = []
    for mm in re.finditer(r"'([A-Za-z0-9_]+)':\s*(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", s):
        pairs.append((mm.group(1), mm.group(2) if mm.group(2) is not None else mm.group(3)))
    # The nested-table apps name the citation line differently: 'sources' in the flat family,
    # 'sourcesBody' in most of the sixteen whose table is a per-language map. Reading only
    # 'sources' made this gate report "nothing to check" on an app that does carry a line.
    CITE_KEYS = ('sources', 'sourcesBody', 'sourceBody', 'sources_body')
    src = [v for k, v in pairs if k in CITE_KEYS]
    if not src:
        import gate_scope
        return gate_scope.declare_or_fail(app, 'sources', GATE_VERSION,
            'FAIL %s: no sources line in the table (looked for %s), so this gate has nothing to check'
            % (app, ', '.join(CITE_KEYS)))
    cd = io.open(app + '/lib/core/course_data.dart', encoding='utf-8').read()
    m = re.search(r'quizCorrect\s*=\s*\[([^\]]*)\]', cd)
    qc = [int(x) for x in m.group(1).replace('\n', ' ').split(',') if x.strip()] if m else []
    PUBLISHERS = ('CDC', 'NCI', 'NIH', 'FDA', 'EPA', 'NIOSH', 'OSHA', 'SBA', 'EEOC', 'HHS',
                  'ACS', 'AHA', 'AAP', 'ACOG', 'WHO', 'USPSTF')
    cited, other, skipped, pubs = {}, set(), 0, set()
    for k, v in pairs:
        if k in CITE_KEYS:
            continue
        mo = re.match(r'q(\d+)_a(\d+)$', k)
        if mo:
            n, i = int(mo.group(1)), int(mo.group(2))
            if n < len(qc) and qc[n] != i:
                skipped += 1
                continue
        for mm in re.finditer(r'\b(1910|1926)\.(\d+)', v):
            sec = '%s.%s' % (mm.group(1), mm.group(2))
            cited[sec] = cited.get(sec, 0) + 1
        for mm in re.finditer(r'\b(CDC|NCI|NIH|FDA|EPA|NIOSH|OSHA|SBA|EEOC|HHS|ACS|AHA|AAP|ACOG|WHO|USPSTF)\b', v):
            pubs.add(mm.group(1))
        for mm in re.finditer(r'\b(NFPA|ANSI|ISO)\s+[A-Z0-9][A-Z0-9.\-/]*', v):
            other.add(mm.group(0).rstrip('.'))
    missing = ['%s (cited %dx)' % (sec, n) for sec, n in sorted(cited.items())
               if not any(re.search(r'(?<![\d.])' + re.escape(sec) + r'(?!\d)', x) for x in src)]
    if other:
        print('  note %s: consensus refs, not enforced: %s' % (app, ', '.join(sorted(other))))
    if missing:
        print('FAIL %s: sources line omits %s' % (app, '; '.join(missing))); return 1
    # A publisher is only owed a place in the sources line when the app cites one of its
    # pages. A body sentence that names a regulator while reporting what a cited CDC page
    # says is not a citation of that regulator, and demanding it credited a publisher the
    # app never read (chickenpoxbasics EPA, covid19basics FDA). So required publishers come
    # from the domains of the lesson source URLs, not from every name in the prose.
    DOMAIN_PUB = (
        ('cdc.gov', 'CDC'), ('fda.gov', 'FDA'), ('epa.gov', 'EPA'), ('nih.gov', 'NIH'),
        ('osha.gov', 'OSHA'), ('hhs.gov', 'HHS'), ('eeoc.gov', 'EEOC'), ('sba.gov', 'SBA'),
        ('who.int', 'WHO'), ('heart.org', 'AHA'), ('cancer.org', 'ACS'), ('aap.org', 'AAP'),
        ('acog.org', 'ACOG'), ('uspreventiveservicestaskforce.org', 'USPSTF'),
    )
    url_pubs = set()
    for k, v in pairs:
        if not re.search(r'_s$', k):
            continue
        for m in re.finditer(r'https?://([^/\s]+)', v):
            host = m.group(1).lower()
            for dom, pub in DOMAIN_PUB:
                if host == dom or host.endswith('.' + dom):
                    url_pubs.add(pub)
    # An agency may be credited by its full name or by one of its institutes: a sources line
    # that says "National Eye Institute" names the publisher of nei.nih.gov better than "NIH" does.
    ALIASES = {
        'NIH': ('NIH', 'National Institutes of Health', 'National Eye Institute', 'NEI',
                'National Cancer Institute', 'NCI', 'NHLBI', 'NIAID', 'NIMH'),
        'CDC': ('CDC', 'Centers for Disease Control'),
        'FDA': ('FDA', 'Food and Drug Administration'),
        'EPA': ('EPA', 'Environmental Protection Agency'),
        'OSHA': ('OSHA', 'Occupational Safety and Health Administration'),
        'NIOSH': ('NIOSH', 'National Institute for Occupational Safety and Health'),
        'HHS': ('HHS', 'Health and Human Services'),
        'EEOC': ('EEOC', 'Equal Employment Opportunity Commission'),
        'SBA': ('SBA', 'Small Business Administration'),
        'WHO': ('WHO', 'World Health Organization'),
        'USPSTF': ('USPSTF', 'Preventive Services Task Force'),
    }
    def _named(pub):
        names = ALIASES.get(pub, (pub,))
        return any(n in y for n in names for y in src)
    miss_pub = sorted(x for x in url_pubs if not _named(x))
    body_only = sorted(x for x in pubs if x not in url_pubs and not _named(x))
    if body_only:
        print('  note %s: named in the prose but not cited by a URL, so not owed a sources entry: %s'
              % (app, ', '.join(body_only)))
    if miss_pub:
        print('FAIL %s: sources line omits publisher(s) %s, whose pages the app cites by URL'
              % (app, ', '.join(miss_pub))); return 1
    print('OK %s: names all %d cited CFR sections and %d publisher(s) (%d distractor strings ignored)'
          % (app, len(cited), len(pubs), skipped))
    return 0

rc = 0
for a in sys.argv[1:]:
    rc |= main(a)
sys.exit(rc)
