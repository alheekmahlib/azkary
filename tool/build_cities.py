"""Builds assets/geo/cities.tsv and countries.tsv.

Usage: python3 -I tool/build_cities.py <cities15000.txt> <names.json> <methods.json>

cities.tsv columns: name, Arabic name, country, latitude, longitude, spelling.
countries.tsv columns: code, Arabic, English, Spanish, method, madhab.

- cities15000.txt: GeoNames dump (CC BY 4.0, https://www.geonames.org)
- names.json: {"countries": {"SA": [arabic, english, spanish]}} from CLDR
- methods.json: country calculation defaults, shared with the aqim app
"""
import csv
import json
import os
import re
import sys

ARAB = set('SA EG IQ MA DZ TN LY SD SY JO PS YE KW QA AE OM BH LB MR SO DJ KM EH'.split())
MIN_POPULATION = 50000
# Neighbourhoods, historical and abandoned places would repeat real cities
SKIPPED = {'PPLX', 'PPLH', 'PPLQ', 'PPLW', 'PPLCH'}
ARABIC = re.compile('^[\u0621-\u063a\u0641-\u064a ]+$')
MARKS = re.compile('[\u064b-\u0652\u0640]')

# Where the listed aliases are ambiguous or misspelt
NAMES = {
    'Casablanca': 'الدار البيضاء',
    'Algiers': 'الجزائر',
    'Khartoum': 'الخرطوم',
    'Khartoum North': 'الخرطوم بحري',
    'Madinah': 'المدينة المنورة',
    'Sharjah': 'الشارقة',
    'Tangier': 'طنجة',
    'Kassala': 'كسلا',
    'El Obeid': 'الأبيض',
    'Ţarţūs': 'طرطوس',
    'Ajman': 'عجمان',
    'Ras Al Khaimah': 'رأس الخيمة',
    'Ibb': 'إب',
    'Hafar Al-Batin': 'حفر الباطن',
    'Unaizah': 'عنيزة',
    '6th of October City': 'السادس من أكتوبر',
    'Lusail': 'لوسيل',
    'Kosti': 'كوستي',
    'Erbil': 'أربيل',
    'Sétif': 'سطيف',
    'Al Qāmishlī': 'القامشلي',
    'Tyre': 'صور',
    'Barcelona': 'برشلونة',
    'Montréal': 'مونتريال',
    'Santo Domingo': 'سانتو دومينغو',
    'Tehran': 'طهران',
    'Istanbul': 'إسطنبول',
    'Tripoli': 'طرابلس',
    'Temara': 'تمارة',
    'Gaziantep': 'غازي عنتاب',
    'Benin City': 'مدينة بنين',
    'Conakry': 'كوناكري',
    'Rome': 'روما',
    'Khemisset': 'الخميسات',
    'Berrechid': 'برشيد',
    'El Eulma': 'العلمة',
    'Ait Melloul': 'آيت ملول',
    'Ksar El Kebir': 'القصر الكبير',
    'Aley': 'عاليه',
    '‘Ibrī': 'عبري',
    'Tashkent': 'طشقند',
    'Belo Horizonte': 'بيلو هوريزونتي',
    'Lomé': 'لومي',
    'Chicago': 'شيكاغو',
    'Jakarta': 'جاكرتا',
    'Los Angeles': 'لوس أنجلوس',
    'Guelmim': 'كلميم',
    'Makkah': 'مكة المكرمة',
    'Jerusalem': 'القدس',
    'Kom Ombo': 'كوم أمبو',
    'Al Khuşūş': 'الخصوص',
}


# Common English spellings that differ from the listed name
ALIASES = {'Makkah': 'Mecca', 'Madinah': 'Medina', 'Basrah': 'Basra'}


def latin(row):
    """The plain-letter spelling, when the name has marks: Fès -> Fes."""
    return ALIASES.get(row[1]) or (row[2] if row[2] != row[1] else '')


def arabic(row):
    if row[1] in NAMES:
        return NAMES[row[1]]
    names = {}
    for alias in row[3].split(','):
        plain = MARKS.sub('', alias).strip()
        if ARABIC.match(plain) and len(plain) > 2:
            key = re.sub('^ال', '', plain)
            key = re.sub('[أإآ]', 'ا', key).replace('ة', 'ه').replace('ى', 'ي')
            names.setdefault(key, []).append(plain)
    if not names:
        return ''
    # The spelling most aliases agree on, then the fuller form of it
    best = max(names.values(), key=lambda v: (len(v), -len(v[0])))
    return max(best, key=lambda n: (n.startswith('ال'), 'ة' in n,
                                    len(re.findall('[أإآ]', n)), n))


def main(cities, names, methods):
    csv.field_size_limit(10 ** 9)
    with open(cities, encoding='utf-8') as f:
        rows = list(csv.reader(f, delimiter='\t', quoting=csv.QUOTE_NONE))
    kept = [r for r in rows if r[7] not in SKIPPED
            and (r[8] in ARAB or int(r[14]) >= MIN_POPULATION)]
    kept.sort(key=lambda r: -int(r[14]))
    os.makedirs('assets/geo', exist_ok=True)
    with open('assets/geo/cities.tsv', 'w', encoding='utf-8') as out:
        for r in kept:
            out.write('\t'.join([r[1], arabic(r), r[8], f'{float(r[4]):.3f}',
                                 f'{float(r[5]):.3f}', latin(r)]) + '\n')
    defaults = {}
    for m in json.load(open(methods, encoding='utf-8')):
        # The Emirates are listed twice; their own method is the later one
        if m['code'] and (m['code'] not in defaults or m['code'] == 'AE'):
            defaults[m['code']] = (m['params'], m['madhab'].lower())
    countries = json.load(open(names, encoding='utf-8'))['countries']
    countries['PS'][0] = 'فلسطين'
    countries['IL'] = ['', '', '']  # Its cities are shown by name alone
    used = {r[8] for r in kept}
    with open('assets/geo/countries.tsv', 'w', encoding='utf-8') as out:
        for code in sorted(used):
            method, madhab = defaults.get(code, ('muslim_world_league', 'shafi'))
            out.write('\t'.join([code, *countries[code], method, madhab]) + '\n')
    print(len(kept), 'cities,', sum(1 for r in kept if arabic(r)), 'with Arabic names,',
          len(used), 'countries')


main(*sys.argv[1:])
