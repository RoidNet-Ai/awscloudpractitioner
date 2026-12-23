# -*- coding: utf-8 -*-
"""Copy lifted from store/make_store_graphics.py so the gates can read it.

Extracted by AST from the repo's own compositor, not retyped. The frames are
drawn by store/make_store_graphics.py. This file is the copy side only, so the gates run without a renderer.
"""

T = {'en': {'h': [('Pass your', 'CLF-C02 exam'),
              ('Every answer', 'explained'),
              ('Practice like', 'exam day'),
              ('Track your', 'readiness'),
              ('Real sources.', 'Real prep.')],
        'c1': [('1,200+', 'original questions'),
               ('Four domains', 'and all endorsements')],
        'c2': [('CLF-C02', 'official source shown')],
        'c3': [('700/1000', 'the real pass mark')],
        'c4': [('73%', 'accuracy'), ('51/65', 'full mock passed')],
        't5': [('1,200+', 'original practice questions'),
               ('AWS exam guide', 'a source for every answer'),
               ('Works offline', 'no account needed'),
               ('Four domains', 'plus all endorsements')],
        'note': 'Original practice questions. Not official exam questions.',
        'fg1': 'Pass your AWS Cloud Practitioner exam',
        'fg2': '1,200+ original questions'},
 'ar': {'h': [('اجتز اختبار', 'CLF-C02 بثقة'),
              ('كل إجابة', 'مع شرحها'),
              ('تدرّب كأنه', 'يوم الامتحان'),
              ('تابع', 'جاهزيتك'),
              ('مصادر حقيقية.', 'تحضير حقيقي.')],
        'c1': [('١٢٠٠+', 'سؤال تدريب أصلي'),
               ('المجالات الأربعة', 'الفئتان وكل الاختصاصات')],
        'c2': [('CLF-C02', 'المصدر الرسمي لكل إجابة')],
        'c3': [('700/1000', 'درجة النجاح الحقيقية')],
        'c4': [('73%', 'نسبة الدقة'), ('51/65', 'محاكاة كاملة ناجحة')],
        't5': [('١٢٠٠+', 'سؤال تدريب أصلي'),
               ('AWS exam guide', 'مصدر لكل إجابة'),
               ('بدون إنترنت', 'ولا حاجة لحساب'),
               ('المجالات الأربعة', 'الفئتان وكل الاختصاصات')],
        'note': 'أسئلة تدريب أصلية وليست أسئلة الامتحان الرسمية.',
        'fg1': 'اجتز اختبار AWS Cloud Practitioner',
        'fg2': 'أكثر من ١٢٠٠ سؤال تدريب أصلي'},
 'es': {'h': [('Pasa tu', 'examen CLF-C02'),
              ('Cada respuesta', 'explicada'),
              ('Practica como', 'el día del examen'),
              ('Sigue tu', 'preparación'),
              ('Fuentes reales.', 'Preparación real.')],
        'c1': [('1,200+', 'preguntas originales'),
               ('Cuatro dominios', 'todos cubiertos')],
        'c2': [('CLF-C02', 'guía del examen')],
        'c3': [('700/1000', 'la nota real de aprobado')],
        'c4': [('73%', 'de acierto'), ('51/65', 'simulacro aprobado')],
        't5': [('1,200+', 'preguntas originales'),
               ('CLF-C02', 'una fuente por respuesta'),
               ('Sin conexión', 'sin cuenta')],
        'note': 'Preguntas originales. No son preguntas oficiales. Las '
                'preguntas están en inglés.',
        'fg1': 'Pasa tu examen AWS Cloud Practitioner',
        'fg2': '1,200+ preguntas originales'}}



def _flat(x):
    if isinstance(x, str):
        return [x]
    if isinstance(x, dict):
        out = []
        for y in x.values():
            out += _flat(y)
        return out
    if isinstance(x, (list, tuple)):
        out = []
        for y in x:
            out += _flat(y)
        return out
    return []


def as_frames():
    frames = []
    for name, val in list(globals().items()):
        if name.startswith("_") or not isinstance(val, (dict, list)) or not val:
            continue
        pairs = val.items() if isinstance(val, dict) else [("", val)]
        for lang, rows in pairs:
            if isinstance(rows, dict):
                texts = _flat(rows)
                if texts:
                    frames.append({"lang": str(lang), "pill": texts[0], "sub": " ".join(texts[1:]),
                                   "lines": [[(t, True)] for t in texts[1:]]})
                continue
            if not isinstance(rows, (list, tuple)):
                continue
            for row in rows:
                t = _flat(row)
                if not t:
                    continue
                frames.append({"lang": str(lang), "pill": t[0], "sub": " ".join(t[1:]),
                               "lines": [[(x, True)] for x in t[1:]]})
    return frames


def as_brand():
    return {"brand": {}}
