import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here so a locale
/// (e.g. Spanish) can be added later by adding one more map.
class Strings {
  Strings(this.code);
  final String code;

  /// Exposed for tests that audit locale coverage.
  static Map<String, Map<String, String>> get debugTable => _table;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    // Every numeral a user reads in Arabic is Arabic-Indic (fleet rule).
    return localizeDigits(value, code);
  }

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'appName': 'AWS Cloud Practitioner',
      'tabHome': 'Home',
      'tabPractice': 'Practice',
      'tabExam': 'Exam',
      'tabReview': 'Review',
      'tabStats': 'Stats',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',

      // Onboarding
      'onboardingTitle': 'What are you preparing for?',
      'onboardingSubtitle':
          'Pick your focus domains. We will order your study plan around them.',
      'onboardingClass': 'Study track',
      'classA': 'Full CLF-C02',
      'classADesc': 'All four exam domains',
      'classB': 'Services focus',
      'classBDesc': 'What every AWS service does',
      'classC': 'Security & billing',
      'classCDesc': 'Shared responsibility, IAM, pricing',
      'onboardingEndorsements': 'Focus domains',
      'onboardingDone': 'Build my plan',

      // Home
      'homeGreeting': 'Ready to pass the CLF-C02 exam?',
      'homeTodayPlan': 'Today\'s plan',
      'homeTodayPlanBody': 'Answer {n} questions, starting with your weakest area.',
      'homeTodayStart': 'Start today\'s plan',
      // Unused since 2026-12-13: the home page dropped the two quick actions that
      // pointed at the exam simulator and the missed questions list, because both
      // are bottom-navigation destinations on the same screen. Kept so the three
      // locale tables stay aligned; remove all three keys together if a later
      // pass is sure nothing wants them.
      'homeMore': 'More practice',
      'homeReadiness': 'Readiness',
      'homeOfBank': '{done} of {total} questions answered',
      'homeContinue': 'Continue',
      'homeDailyGoal': 'Daily goal',
      'homeDailyProgress': '{done} / {goal} today',
      'homeStreak': '{n}-day streak',
      'homeStreakOne': '1-day streak',
      'homeCategories': 'Study by category',
      'homeQuickExam': 'Exam simulator',
      'weakestTitle': 'Weakest area',
      'weakestAccuracy': '{pct}% accuracy',
      'homeQuickMissed': 'Missed questions',
      'homeQuickDaily': 'Question of the day',
      'readAloud': 'Read aloud (Pro)',
      'smartChallenge': 'Challenge',
      'smartChallengeSub': '20 timed questions from your weak spots',
      'smartChallengeBadge': 'Challenge badge earned: 90%+ twice',
      'practiceTileSub': '{n} questions  ·  {a}/{n} done  ·  {m} missed',
      'doneN': '{n} done',
      'reminderSetting': 'Daily study reminder',
      'reminderOff': 'Off',
      'reminderAt': 'Every day at {t}',
      'reminderTitle': 'Time to study',
      'reminderBody': 'A few AWS questions today keep your streak going.',
      'reminderDenied': 'Notifications are blocked. Allow them in system settings to use reminders.',
      'homeQuickBookmarks': 'Bookmarks',
      'homeQuickSearch': 'Search',
      'comingSoon': 'Coming soon',
      'sampleTag': 'Sample',
      'questionsCount': '{n} questions',

      // Practice
      'practiceTitle': 'Practice',
      'smartModes': 'Quick modes',
      'smartRandom': 'Random 20',
      'smartRandomSub': 'Mixed questions from every category',
      'smartHard': 'Hard questions',
      'smartHardSub': 'Questions you get wrong most often',
      'smartSaved': 'Saved questions',
      'smartSavedSub': 'Your bookmarks',
      'smartDiagnostic': 'Diagnostic test',
      'smartDiagnosticSub': '30 mixed questions, timed, no feedback until the end',
      'smartEmpty': 'Nothing here yet. Answer some questions first.',
      'homePassChance': 'Your practice accuracy',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'homePassChanceNeed': 'Answer 20 questions to see your practice accuracy',
      'homePassChanceNote': 'Your own accuracy from your practice, scaled by how much of the bank you covered. It does not predict any real exam result.',
      'practiceStart': 'Start practice',
      'practiceAll': 'All questions',
      'practiceUnseen': 'Unseen only',
      'practiceMissed': 'Previously missed',

      // Quiz
      'questionOf': 'Question {current} of {total}',
      'checkAnswer': 'Check',
      'nextQuestion': 'Next',
      'finishQuiz': 'Finish',
      'correctAnswer': 'Correct',
      'wrongAnswer': 'Incorrect',
      'explanation': 'Explanation',
      'sourceLabel': 'Source',
      'bookmark': 'Bookmark',
      'bookmarked': 'Bookmarked',
      'quitQuiz': 'End session?',
      'quitQuizBody': 'Your progress in this session will be lost.',
      'keepGoing': 'Keep going',
      'endSession': 'End session',
      'timeLeft': '{time} left',

      // Exam
      'examTitle': 'Exam simulator',
      'examSubtitle':
          'Timed, no feedback until the end. Passing score: {pct}%, like the real thing.',
      'examQuestions': '{n} questions',
      'examMinutes': '~{n} min',
      'examStart': 'Start exam',
      'examAllMixed': 'All categories mixed',
      'examFullMock': 'Full-length mock',
      'examFullMockNote':
          'The real paper is 65 questions in 90 minutes, and 15 of the 65 do not count. This mock has the same length, clock and unscored padding, split across the four domains the way the exam splits them.',
      'resultsUnscored':
          '{n} of these questions did not count, as on the real exam.',

      // Results
      'resultsPassed': 'You passed',
      'resultsFailed': 'Keep practicing',
      'resultsScore': '{correct} / {total} correct',
      'resultsPct': '{pct}%',
      'resultsReview': 'Review answers',
      'resultsRetryMissed': 'Retry missed',
      'resultsNewSession': 'New session',
      'resultsBackHome': 'Next: back to today\'s plan',
      'resultsTime': 'Time used: {time}',

      // Review
      'reviewMissed': 'Missed questions',
      'reviewBookmarks': 'Bookmarked',
      'reviewEmptyMissed': 'No missed questions. Nice work.',
      'reviewEmptyBookmarks': 'No bookmarks yet. Tap the bookmark icon on any question.',
      'reviewCleared': 'Removed from missed after two correct answers in a row',

      // Search
      'searchHint': 'Search questions, services, concepts...',
      'searchEmpty': 'No matches. Try another word.',

      // Stats
      'statsTitle': 'Your stats',
      'statsAnswered': 'Answered',
      'statsAccuracy': 'Accuracy',
      'statsByCategory': 'Accuracy by category',
      'statsExams': 'Exam history',
      'statsNoExams': 'No exams taken yet.',
      'statsPassed': 'Passed',
      'statsFailed': 'Failed',
      'statsBestCategory': 'Strongest topic',
      'statsWorstCategory': 'Needs work',

      // Settings
      'settingsTitle': 'Settings',
      'settingsTheme': 'Theme',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsDailyGoal': 'Daily goal',
      'settingsDailyGoalSub': '{n} questions per day',
      'settingsReset': 'Reset all progress',
      'settingsResetConfirm': 'This deletes every answer, streak and exam result. Sure?',
      'settingsResetYes': 'Reset everything',
      'cancel': 'Cancel',
      'settingsShare': 'Share this app',
      'settingsRate': 'Rate the app',
      'settingsAbout': 'About & disclaimer',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody':
          'Questions, answers and progress are stored on your phone and are not uploaded. No account is needed. The app shows ads through Google AdMob, which may use device identifiers and, where you allow it, personalized ads. In some regions you can change your ad choices when asked. Purchases are handled by the app store and RevenueCat; we do not see your payment details.',
      'developedBy': 'Developed by RoidNet',
      'customAppPitch': 'Request a custom mobile app for your business',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Website',
      'version': 'Version {v}',

      // Disclaimer
      'disclaimerTitle': 'About & disclaimer',
      'disclaimerBody':
          'This app contains practice questions written by RoidNet and aligned to the public AWS Certified Cloud Practitioner (CLF-C02) exam guide. They are NOT official exam questions, and no one outside AWS knows the exact questions on your test.\n\nAWS services and the exam guide change over time. Always confirm details with the official AWS documentation and exam guide before relying on them.\n\nEvery question shows its domain reference so you can verify it yourself.\n\nThis is an independent app. It is not affiliated with, sponsored by, or endorsed by Amazon Web Services, Inc. AWS is a trademark of Amazon.com, Inc. or its affiliates.',
      'disclaimerAccept': 'I understand',

      // Misc
      'ok': 'OK',
      'done': 'Done',
      'seeAll': 'See all',
      'emptyCategoryBody': 'Questions for this category are being written and will ship in an update.',

      // Billing, onboarding, languages
      'close': 'Close',
      'back': 'Back',
      'continue': 'Continue',
      'retry': 'Try again',
      'welcomeTitle': 'Pass the AWS Cloud Practitioner exam',
      'welcomeSub': 'Practice that follows your progress, with every answer explained and sourced.',
      'welcomeB1': 'Original questions aligned to the public CLF-C02 exam guide',
      'welcomeB2': 'Timed mock exams with the real passing score',
      'welcomeB3': 'See your practice accuracy and weak topics',
      'settingsLanguage': 'Language',
      'langSystem': 'Device language',
      'translatedNote': 'The app and the explanations are translated. Questions and answer choices stay in English, like the real test.',
      'dateTitle': 'When is your test?',
      'dateSub': 'We use this to set your study pace.',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'date_soon': 'Within 2 weeks',
      'date_month': 'Within a month',
      // Unused: no widget reads this key today. Kept rather than deleted, and
      // marked here so the next reader does not treat it as live copy.
      'date_later': 'In 1 to 3 months',
      'date_none': 'No date yet',
      'goalTitle': 'Pick a daily goal',
      'goalSub': 'A small daily habit beats a last-minute cram.',
      'goalPlan': '{n} questions a day covers all {total} questions in about {days} days.',
      'paywallTitle': 'Unlock everything for your test',
      'paywallLimitTitle': 'You used today\'s free mock exam',
      'paywallResultTitle': 'Ready for the next mock exam?',
      'paywallSub': 'Free keeps core practice and one mock exam a day. Pro removes the limits.',
      'paywallB1': 'Unlimited full mock exams',
      'paywallB2': 'Weak-area drills built from your mistakes',
      'paywallB3': 'Supports ongoing development',
      'paywallB4': 'Read aloud for every question',
      'plansUnavailable': 'Plans could not be loaded. Check your connection and try again.',
      'perWeek': '{price} per week',
      'perMonth': '{price} per month',
      'plan_pro_weekly': 'Weekly',
      'plan_pro_monthly': 'Monthly',
      'plan_pro_yearly': 'Yearly',
      'plan_pro_lifetime': 'Lifetime',
      'planLifetimeNote': 'One payment, yours for good',
      'planRenewsWeekly': 'Renews every week until cancelled',
      'planRenewsMonthly': 'Renews every month until cancelled',
      'planRecommended': 'Recommended',
      'ctaTrial': 'Start free trial',
      'ctaContinue': 'Continue',
      'purchaseFailed': 'The purchase did not go through. You have not been charged.',
      'restorePurchases': 'Restore purchases',
      'restoreOk': 'Purchases restored',
      'restoreNone': 'No purchases found to restore',
      'legalSub': 'Weekly, monthly and yearly plans renew automatically at the price shown until you cancel. Payment is charged to your store account. If it includes a free trial, you are charged when the trial ends unless you cancel before. The store shows the trial length and the charge date before you confirm. Manage or cancel any time in your store account settings.',
      'legalOneOff': 'One-time payment charged to your store account. It does not renew.',
      'welcomeOffer': 'One-time welcome offer',
      'proUpgrade': 'Upgrade to Pro',
      'proActive': 'Pro is active',
      'examSuffix': 'exam',
      'suffixNew': 'new',
      'suffixMissed': 'missed',
      'cat_concepts': 'Cloud Concepts',
      'cat_security': 'Security & Compliance',
      'cat_services': 'Technology & Services',
      'cat_billing': 'Billing, Pricing & Support',
      'questionsEnglishNote': 'Questions and explanations are in English, as on the real exam. Only the app itself is in your language.',
      'settingsWhatsNew': '''What's new''',
      'whatsNewTitle': '''What's new''',
      'whatsNewBody': '''This release grows the question bank to 1,231 original practice questions across the four CLF-C02 domains: cloud concepts, security & compliance, technology & services, and billing & pricing.

Every question carries its own explanation and a source reference to the exam domain or AWS documentation it aligns with.

New: a short study guide for each domain - find it under Settings > Study guides.''',
      'settingsGuides': '''Study guides''',
      'guidesTitle': '''Study guides''',
      'guidesSub': '''A short orientation for each exam domain before you start drilling.''',
      'guide_concepts_title': '''Cloud Concepts''',
      'guide_concepts_body': '''Cloud concepts cover the value of cloud: Regions and Availability Zones, elasticity vs scalability, the shared responsibility model, the Well-Architected pillars and migration strategies.

How to study: these questions are vocabulary with judgment. Learn each definition precisely, then practice spotting which concept a scenario describes - 'add instances automatically' is elasticity, 'bigger instance' is vertical scaling.

Watch for: shared-responsibility boundaries per service type, the six Well-Architected pillars, and the 6/7 Rs of migration.''',
      'guide_security_title': '''Security & Compliance''',
      'guide_security_body': '''Security is the biggest CLF-C02 domain: IAM, encryption, detective services (CloudTrail, Config, GuardDuty), network controls and compliance artifacts.

How to study: learn what each security service does in one sentence, then which scenario calls for it - 'record API calls' is CloudTrail, 'assess configurations against rules' is Config, 'detect threats' is GuardDuty. Root account hygiene and least privilege appear constantly.

Watch for: security groups (stateful, instance level) vs NACLs (stateless, subnet level), who patches what under shared responsibility, and KMS vs CloudHSM.''',
      'guide_services_title': '''Technology & Services''',
      'guide_services_body': '''This domain tests whether you can match a need to the right AWS service: compute, storage, databases, networking, messaging, analytics and AI/ML.

How to study: build a one-line mental card per service. S3 is object storage, RDS managed relational, DynamoDB key-value NoSQL, Lambda event-driven compute, SQS queues, SNS topics. Scenario questions name requirements that map to exactly one card.

Watch for: the common confusions - SNS vs SQS, EBS vs EFS vs S3, ALB vs NLB, and which services are serverless.''',
      'guide_billing_title': '''Billing & Pricing''',
      'guide_billing_body': '''Billing covers pricing models (On-Demand, Reserved, Spot, Savings Plans), cost tools (Cost Explorer, Budgets, CUR), support plans and the Free Tier.

How to study: anchor each purchasing option to a workload shape: steady 24/7 means Reserved or Savings Plans, interruptible batch means Spot, unpredictable experiments mean On-Demand. Learn which cost tool does which job.

Watch for: what consolidated billing pools, data-transfer pricing (inbound free, outbound billed), and which support plan unlocks which feature (TAM = Enterprise).''',
    },
    'es': {
      'appName': 'AWS Cloud Practitioner',
      'tabHome': 'Inicio',
      'tabPractice': 'Práctica',
      'tabExam': 'Examen',
      'tabReview': 'Repaso',
      'tabStats': 'Datos',
      'tabSettings': 'Ajustes',
      'pressBackAgain': 'Presiona atrás otra vez para salir',
      'onboardingTitle': '¿Para qué te preparas?',
      'onboardingSubtitle': 'Elige tus dominios de enfoque. Ordenaremos tu plan de estudio en torno a ellos.',
      'onboardingClass': 'Ruta de estudio',
      'classA': 'CLF-C02 completo',
      'classADesc': 'Los cuatro dominios del examen',
      'classB': 'Enfoque en servicios',
      'classBDesc': 'Qué hace cada servicio de AWS',
      'classC': 'Seguridad y facturación',
      'classCDesc': 'Responsabilidad compartida, IAM, precios',
      'onboardingEndorsements': 'Dominios de enfoque',
      'onboardingDone': 'Crear mi plan',
      'homeGreeting': '¿Listo para aprobar el examen CLF-C02?',
      'homeTodayPlan': 'Plan de hoy',
      'homeTodayPlanBody': 'Responde {n} preguntas, empezando por tu área más débil.',
      'homeTodayStart': 'Empezar el plan de hoy',
      'homeMore': 'Más práctica',
      'homeReadiness': 'Preparación',
      'homeOfBank': '{done} de {total} preguntas respondidas',
      'homeContinue': 'Continuar',
      'homeDailyGoal': 'Meta diaria',
      'homeDailyProgress': '{done} / {goal} hoy',
      'homeStreak': 'Racha de {n} días',
      'homeStreakOne': 'Racha de 1 día',
      'homeCategories': 'Estudiar por categoría',
      'homeQuickExam': 'Simulador de examen',
      'weakestTitle': 'Área más débil',
      'weakestAccuracy': '{pct}% de aciertos',
      'homeQuickMissed': 'Preguntas falladas',
      'homeQuickDaily': 'Pregunta del día',
      'readAloud': 'Leer en voz alta (Pro)',
      'smartChallenge': 'Desafío',
      'smartChallengeSub': '20 preguntas con tiempo de tus puntos débiles',
      'smartChallengeBadge': 'Insignia de desafío: 90 % o más dos veces',
      'practiceTileSub': '{n} preguntas  ·  {a}/{n} hechas  ·  {m} falladas',
      'doneN': '{n} hechas',
      'reminderSetting': 'Recordatorio diario de estudio',
      'reminderOff': 'Desactivado',
      'reminderAt': 'Todos los días a las {t}',
      'reminderTitle': 'Hora de estudiar',
      'reminderBody': 'Unas preguntas de AWS hoy mantienen tu racha.',
      'reminderDenied': 'Las notificaciones están bloqueadas. Permítelas en los ajustes del sistema para usar recordatorios.',
      'homeQuickBookmarks': 'Guardadas',
      'homeQuickSearch': 'Buscar',
      'comingSoon': 'Próximamente',
      'sampleTag': 'Muestra',
      'questionsCount': '{n} preguntas',
      'practiceTitle': 'Práctica',
      'smartModes': 'Modos rápidos',
      'smartRandom': 'Aleatorio 20',
      'smartRandomSub': 'Preguntas mezcladas de todas las categorías',
      'smartHard': 'Preguntas difíciles',
      'smartHardSub': 'Las preguntas que más fallas',
      'smartSaved': 'Preguntas guardadas',
      'smartSavedSub': 'Tus marcadores',
      'smartDiagnostic': 'Prueba diagnóstica',
      'smartDiagnosticSub': '30 preguntas mezcladas, con tiempo, sin respuestas hasta el final',
      'smartEmpty': 'Todavía no hay nada aquí. Responde algunas preguntas primero.',
      'homePassChance': 'Tu precisión en la práctica',
      'homePassChanceNeed': 'Responde 20 preguntas para ver tu precisión en la práctica',
      'homePassChanceNote': 'Se basa en tu precisión y en cuánto del banco has cubierto. Es una estimación, no una predicción.',
      'practiceStart': 'Empezar práctica',
      'practiceAll': 'Todas las preguntas',
      'practiceUnseen': 'Solo nuevas',
      'practiceMissed': 'Falladas antes',
      'questionOf': 'Pregunta {current} de {total}',
      'checkAnswer': 'Comprobar',
      'nextQuestion': 'Siguiente',
      'finishQuiz': 'Terminar',
      'correctAnswer': 'Correcto',
      'wrongAnswer': 'Incorrecto',
      'explanation': 'Explicación',
      'sourceLabel': 'Fuente',
      'bookmark': 'Guardar',
      'bookmarked': 'Guardada',
      'quitQuiz': '¿Terminar la sesión?',
      'quitQuizBody': 'Se perderá tu progreso de esta sesión.',
      'keepGoing': 'Seguir',
      'endSession': 'Terminar sesión',
      'timeLeft': 'Quedan {time}',
      'examTitle': 'Simulador de examen',
      'examSubtitle': 'Con tiempo y sin respuestas hasta el final. Puntaje para aprobar: {pct} %, como en el examen real.',
      'examQuestions': '{n} preguntas',
      'examMinutes': '~{n} min',
      'examStart': 'Empezar examen',
      'examAllMixed': 'Todas las categorías mezcladas',
      'examFullMock': 'Simulacro completo',
      'examFullMockNote':
          'El examen real tiene 65 preguntas en 90 minutos, y 15 de las 65 no cuentan. Este simulacro tiene la misma duración, reloj y relleno no puntuado, repartido entre los cuatro dominios como en el examen.',
      'resultsUnscored':
          '{n} de estas preguntas no contaron, como en el examen real.',
      'resultsPassed': 'Aprobaste',
      'resultsFailed': 'Sigue practicando',
      'resultsScore': '{correct} / {total} correctas',
      'resultsPct': '{pct} %',
      'resultsReview': 'Revisar respuestas',
      'resultsRetryMissed': 'Repetir falladas',
      'resultsNewSession': 'Nueva sesión',
      'resultsBackHome': 'Siguiente: plan de hoy',
      'resultsTime': 'Tiempo usado: {time}',
      'reviewMissed': 'Preguntas falladas',
      'reviewBookmarks': 'Guardadas',
      'reviewEmptyMissed': 'No hay preguntas falladas. Buen trabajo.',
      'reviewEmptyBookmarks': 'Aún no hay guardadas. Toca el icono de marcador en cualquier pregunta.',
      'reviewCleared': 'Se quita de falladas tras dos respuestas correctas seguidas',
      'searchHint': 'Busca preguntas, temas, reglas...',
      'searchEmpty': 'Sin resultados. Prueba con otra palabra.',
      'statsTitle': 'Tus datos',
      'statsAnswered': 'Respondidas',
      'statsAccuracy': 'Precisión',
      'statsByCategory': 'Precisión por categoría',
      'statsExams': 'Historial de exámenes',
      'statsNoExams': 'Aún no has hecho exámenes.',
      'statsPassed': 'Aprobado',
      'statsFailed': 'No aprobado',
      'statsBestCategory': 'Tema más fuerte',
      'statsWorstCategory': 'Necesita trabajo',
      'settingsTitle': 'Ajustes',
      'settingsTheme': 'Tema',
      'themeSystem': 'Sistema',
      'themeLight': 'Claro',
      'themeDark': 'Oscuro',
      'settingsDailyGoal': 'Meta diaria',
      'settingsDailyGoalSub': '{n} preguntas por día',
      'settingsReset': 'Borrar todo el progreso',
      'settingsResetConfirm': 'Esto borra todas las respuestas, la racha y los resultados de exámenes. ¿Seguro?',
      'settingsResetYes': 'Borrar todo',
      'cancel': 'Cancelar',
      'settingsShare': 'Compartir la app',
      'settingsRate': 'Calificar la app',
      'settingsAbout': 'Acerca de y aviso legal',
      'settingsPrivacy': 'Privacidad',
      'settingsPrivacyBody': 'Las preguntas, respuestas y el progreso se guardan en tu teléfono y no se suben. No necesitas cuenta. La app muestra anuncios mediante Google AdMob, que puede usar identificadores del dispositivo y, si lo permites, anuncios personalizados. En algunas regiones puedes cambiar tus opciones de anuncios cuando se te pida. Las compras las gestiona la tienda de aplicaciones y RevenueCat; no vemos los datos de tu pago.',
      'developedBy': 'Desarrollado por RoidNet',
      'customAppPitch': 'Solicita una app móvil a medida para tu negocio',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Sitio web',
      'version': 'Versión {v}',
      'disclaimerTitle': 'Acerca de y aviso legal',
      'disclaimerBody': 'Esta app contiene preguntas de práctica escritas por RoidNet y alineadas con la guía pública del examen AWS Certified Cloud Practitioner (CLF-C02). NO son preguntas oficiales del examen, y nadie fuera de AWS conoce las preguntas exactas de tu prueba.\n\nLos servicios de AWS y la guía del examen cambian con el tiempo. Confirma siempre los detalles con la documentación oficial de AWS y la guía del examen antes de confiar en ellos.\n\nCada pregunta muestra su referencia de dominio para que puedas verificarla.\n\nEsta es una app independiente. No está afiliada, patrocinada ni respaldada por Amazon Web Services, Inc. AWS es una marca registrada de Amazon.com, Inc. o sus filiales.',
      'disclaimerAccept': 'Entiendo',
      'ok': 'OK',
      'done': 'Listo',
      'seeAll': 'Ver todo',
      'emptyCategoryBody': 'Las preguntas de esta categoría se están redactando y llegarán en una actualización.',
      'close': 'Cerrar',
      'back': 'Atrás',
      'continue': 'Continuar',
      'retry': 'Reintentar',
      'welcomeTitle': 'Aprueba el examen AWS Cloud Practitioner',
      'welcomeSub': 'Práctica que sigue tu progreso, con cada respuesta explicada y con su fuente.',
      'welcomeB1': 'Preguntas originales alineadas con la guía pública del examen CLF-C02',
      'welcomeB2': 'Exámenes de práctica con tiempo y el puntaje real para aprobar',
      'welcomeB3': 'Mira tu precisión en la práctica y tus temas débiles',
      'settingsLanguage': 'Idioma',
      'langSystem': 'Idioma del dispositivo',
      'translatedNote': 'La app y las explicaciones están traducidas. Las preguntas y las opciones siguen en inglés, como el examen real.',
      'dateTitle': '¿Cuándo es tu examen?',
      'dateSub': 'Lo usamos para fijar tu ritmo de estudio.',
      'date_soon': 'En menos de 2 semanas',
      'date_month': 'En menos de un mes',
      'date_later': 'En 1 a 3 meses',
      'date_none': 'Aún sin fecha',
      'goalTitle': 'Elige una meta diaria',
      'goalSub': 'Un hábito pequeño cada día vale más que estudiar a última hora.',
      'goalPlan': 'Con {n} preguntas al día cubres las {total} preguntas en unos {days} días.',
      'paywallTitle': 'Desbloquea todo para tu examen',
      'paywallLimitTitle': 'Ya usaste el examen de práctica gratis de hoy',
      'paywallResultTitle': '¿Listo para el siguiente examen de práctica?',
      'paywallSub': 'Gratis incluye la práctica básica y un examen de práctica al día. Pro quita los límites.',
      'paywallB1': 'Exámenes de práctica completos sin límite',
      'paywallB2': 'Repasos de zonas débiles según tus errores',
      'paywallB3': 'Apoya el desarrollo continuo',
      'paywallB4': 'Lectura en voz alta de cada pregunta',
      'plansUnavailable': 'No se pudieron cargar los planes. Revisa tu conexión e inténtalo de nuevo.',
      'perWeek': '{price} por semana',
      'perMonth': '{price} por mes',
      'plan_pro_weekly': 'Semanal',
      'plan_pro_monthly': 'Mensual',
      'plan_pro_yearly': 'Anual',
      'plan_pro_lifetime': 'De por vida',
      'planLifetimeNote': 'Un solo pago, tuyo para siempre',
      'planRenewsWeekly': 'Se renueva cada semana hasta que cancelas',
      'planRenewsMonthly': 'Se renueva cada mes hasta que cancelas',
      'planRecommended': 'Recomendado',
      'ctaTrial': 'Empezar prueba gratis',
      'ctaContinue': 'Continuar',
      'purchaseFailed': 'La compra no se completó. No se te ha cobrado.',
      'restorePurchases': 'Restaurar compras',
      'restoreOk': 'Compras restauradas',
      'restoreNone': 'No hay compras para restaurar',
      'legalSub': 'Los planes semanal, mensual y anual se renuevan automáticamente al precio indicado hasta que los canceles. El pago se carga a tu cuenta de la tienda. Si incluye prueba gratis, se te cobra cuando termina la prueba, salvo que canceles antes. La tienda muestra la duración de la prueba y la fecha del cobro antes de que confirmes. Gestiona o cancela cuando quieras en los ajustes de tu cuenta de la tienda.',
      'legalOneOff': 'Pago único cargado a tu cuenta de la tienda. No se renueva.',
      'welcomeOffer': 'Oferta de bienvenida, una sola vez',
      'proUpgrade': 'Pasar a Pro',
      'proActive': 'Pro activo',
      'examSuffix': 'examen',
      'suffixNew': 'nuevas',
      'suffixMissed': 'falladas',
      'cat_concepts': 'Conceptos de la nube',
      'cat_security': 'Seguridad y cumplimiento',
      'cat_services': 'Tecnología y servicios',
      'cat_billing': 'Facturación, precios y soporte',
      'questionsEnglishNote': 'Las preguntas y las explicaciones están en inglés, como en el examen real. Solo la aplicación está en tu idioma.',
      'settingsWhatsNew': '''Novedades''',
      'whatsNewTitle': '''Novedades''',
      'whatsNewBody': '''Esta version amplia el banco a 1231 preguntas de practica originales en los cuatro dominios CLF-C02: conceptos de nube, seguridad y cumplimiento, tecnologia y servicios, y facturacion y precios.

Cada pregunta incluye su explicacion y una referencia al dominio del examen o a la documentacion de AWS con la que se alinea.

Nuevo: una guia de estudio breve por dominio, en Ajustes > Guias de estudio.''',
      'settingsGuides': '''Guias de estudio''',
      'guidesTitle': '''Guias de estudio''',
      'guidesSub': '''Una orientacion breve para cada dominio del examen antes de empezar a practicar.''',
      'guide_concepts_title': '''Conceptos de nube''',
      'guide_concepts_body': '''Los conceptos de nube cubren el valor del cloud: Regiones y Zonas de Disponibilidad, elasticidad frente a escalabilidad, el modelo de responsabilidad compartida, los pilares Well-Architected y las estrategias de migracion.

Como estudiar: estas preguntas son vocabulario con juicio. Aprende cada definicion con precision y luego practica identificar que concepto describe un escenario - 'agregar instancias automaticamente' es elasticidad, 'instancia mas grande' es escalado vertical.

Atencion a: los limites de responsabilidad compartida por tipo de servicio, los seis pilares Well-Architected y las 6/7 R de migracion.''',
      'guide_security_title': '''Seguridad y cumplimiento''',
      'guide_security_body': '''Seguridad es el dominio mas grande del CLF-C02: IAM, cifrado, servicios de deteccion (CloudTrail, Config, GuardDuty), controles de red y artefactos de cumplimiento.

Como estudiar: aprende que hace cada servicio de seguridad en una frase y luego que escenario lo invoca - 'registrar llamadas API' es CloudTrail, 'evaluar configuraciones contra reglas' es Config, 'detectar amenazas' es GuardDuty. La higiene de la cuenta root y el minimo privilegio aparecen constantemente.

Atencion a: security groups (con estado, a nivel de instancia) frente a NACL (sin estado, a nivel de subred), quien parchea que en la responsabilidad compartida, y KMS frente a CloudHSM.''',
      'guide_services_title': '''Tecnologia y servicios''',
      'guide_services_body': '''Este dominio evalua si sabes emparejar una necesidad con el servicio AWS correcto: computo, almacenamiento, bases de datos, redes, mensajeria, analitica e IA/ML.

Como estudiar: crea una ficha mental de una linea por servicio. S3 es almacenamiento de objetos, RDS relacional gestionado, DynamoDB NoSQL clave-valor, Lambda computo por eventos, SQS colas, SNS temas. Los escenarios nombran requisitos que apuntan a una sola ficha.

Atencion a: las confusiones habituales - SNS frente a SQS, EBS frente a EFS frente a S3, ALB frente a NLB, y que servicios son serverless.''',
      'guide_billing_title': '''Facturacion y precios''',
      'guide_billing_body': '''Facturacion cubre modelos de precios (On-Demand, Reserved, Spot, Savings Plans), herramientas de coste (Cost Explorer, Budgets, CUR), planes de soporte y el Free Tier.

Como estudiar: ancla cada opcion de compra a una forma de carga: 24/7 estable significa Reserved o Savings Plans, lotes interrumpibles significa Spot, experimentos impredecibles significa On-Demand. Aprende que hace cada herramienta de coste.

Atencion a: que agrupa la facturacion consolidada, los precios de transferencia de datos (entrada gratis, salida cobrada) y que plan de soporte desbloquea cada funcion (TAM = Enterprise).''',
    },
    'ar': {
      'appName': 'AWS Cloud Practitioner',
      'tabHome': 'الرئيسية',
      'tabPractice': 'التدريب',
      'tabExam': 'الاختبار',
      'tabReview': 'المراجعة',
      'tabStats': 'الإحصاءات',
      'tabSettings': 'الإعدادات',
      'pressBackAgain': 'اضغط رجوع مرة أخرى للخروج',
      'onboardingTitle': 'لماذا تستعد؟',
      'onboardingSubtitle': 'اختر مجالات التركيز، وسنرتب خطة دراستك حولها.',
      'onboardingClass': 'مسار الدراسة',
      'classA': 'CLF-C02 كاملاً',
      'classADesc': 'مجالات الاختبار الأربعة',
      'classB': 'تركيز الخدمات',
      'classBDesc': 'وظيفة كل خدمة من خدمات AWS',
      'classC': 'الأمان والفوترة',
      'classCDesc': 'المسؤولية المشتركة، IAM، التسعير',
      'onboardingEndorsements': 'مجالات التركيز',
      'onboardingDone': 'أنشئ خطتي',
      'homeGreeting': 'جاهز لاجتياز اختبار CLF-C02؟',
      'homeTodayPlan': 'خطة اليوم',
      'homeTodayPlanBody': 'أجب عن {n} سؤالاً، بدءاً بأضعف مجال لديك.',
      'homeTodayStart': 'ابدأ خطة اليوم',
      'homeMore': 'مزيد من التدريب',
      'homeReadiness': 'الجاهزية',
      'homeOfBank': 'أجبت عن {done} من {total} سؤالاً',
      'homeContinue': 'متابعة',
      'homeDailyGoal': 'الهدف اليومي',
      'homeDailyProgress': '{done} / {goal} اليوم',
      'homeStreak': 'سلسلة {n} يوماً',
      'homeStreakOne': 'سلسلة يوم واحد',
      'homeCategories': 'الدراسة حسب القسم',
      'homeQuickExam': 'محاكي الاختبار',
      'weakestTitle': 'أضعف مجال',
      'weakestAccuracy': 'دقة {pct}٪',
      'homeQuickMissed': 'الأسئلة الخاطئة',
      'homeQuickDaily': 'سؤال اليوم',
      'readAloud': 'قراءة بصوت عالٍ (Pro)',
      'smartChallenge': 'التحدي',
      'smartChallengeSub': '20 سؤالاً بوقت محدد من نقاط ضعفك',
      'smartChallengeBadge': 'نلت شارة التحدي: 90% أو أكثر مرتين',
      'practiceTileSub': '{n} سؤالاً  ·  أُنجز {a}/{n}  ·  {m} خاطئة',
      'doneN': 'أُنجز {n}',
      'reminderSetting': 'تذكير الدراسة اليومي',
      'reminderOff': 'متوقف',
      'reminderAt': 'كل يوم الساعة {t}',
      'reminderTitle': 'حان وقت الدراسة',
      'reminderBody': 'بضعة أسئلة AWS اليوم تحافظ على سلسلة التزامك.',
      'reminderDenied': 'الإشعارات محظورة. اسمح بها من إعدادات النظام لاستخدام التذكيرات.',
      'homeQuickBookmarks': 'المحفوظة',
      'homeQuickSearch': 'بحث',
      'comingSoon': 'قريباً',
      'sampleTag': 'عيّنة',
      'questionsCount': '{n} سؤالاً',
      'practiceTitle': 'التدريب',
      'smartModes': 'أوضاع سريعة',
      'smartRandom': 'عشوائي 20',
      'smartRandomSub': 'أسئلة متنوعة من كل الأقسام',
      'smartHard': 'الأسئلة الصعبة',
      'smartHardSub': 'الأسئلة التي تخطئ فيها أكثر',
      'smartSaved': 'الأسئلة المحفوظة',
      'smartSavedSub': 'إشاراتك المرجعية',
      'smartDiagnostic': 'اختبار تشخيصي',
      'smartDiagnosticSub': '30 سؤالاً متنوعاً بوقت محدد ودون عرض الإجابات حتى النهاية',
      'smartEmpty': 'لا شيء هنا بعد. أجب عن بعض الأسئلة أولاً.',
      'homePassChance': 'دقتك في التدريب',
      'homePassChanceNeed': 'أجب عن 20 سؤالاً لترى دقتك في التدريب',
      'homePassChanceNote': 'دقتك الفعلية في التدريب معدلة بمقدار ما غطيته من بنك الأسئلة. لا تتنبأ بأي نتيجة في الاختبار الحقيقي.',
      'practiceStart': 'ابدأ التدريب',
      'practiceAll': 'كل الأسئلة',
      'practiceUnseen': 'غير المعروضة فقط',
      'practiceMissed': 'التي أخطأت فيها سابقاً',
      'questionOf': 'السؤال {current} من {total}',
      'checkAnswer': 'تحقق',
      'nextQuestion': 'التالي',
      'finishQuiz': 'إنهاء',
      'correctAnswer': 'صحيح',
      'wrongAnswer': 'خطأ',
      'explanation': 'الشرح',
      'sourceLabel': 'المصدر',
      'bookmark': 'حفظ',
      'bookmarked': 'محفوظ',
      'quitQuiz': 'إنهاء الجلسة؟',
      'quitQuizBody': 'سيضيع تقدمك في هذه الجلسة.',
      'keepGoing': 'واصل',
      'endSession': 'إنهاء الجلسة',
      'timeLeft': 'المتبقي {time}',
      'examTitle': 'محاكي الاختبار',
      'examSubtitle': 'بوقت محدد ودون عرض الإجابات حتى النهاية. درجة النجاح: {pct}%، مثل الاختبار الحقيقي.',
      'examQuestions': '{n} سؤالاً',
      'examMinutes': '~{n} دقيقة',
      'examStart': 'ابدأ الاختبار',
      'examAllMixed': 'كل الأقسام مختلطة',
      'examFullMock': 'المحاكاة الكاملة',
      'examFullMockNote':
          'الورقة الحقيقية 65 سؤالًا في 90 دقيقة، و15 من الـ65 لا تُحتسب. هذه المحاكاة بالطول والمدة والحشو غير المحتسب نفسها، موزعة على المجالات الأربعة كما يوزعها الاختبار.',
      'resultsUnscored':
          '{n} من هذه الأسئلة لم تُحتسب، كما في الاختبار الحقيقي.',
      'resultsPassed': 'لقد نجحت',
      'resultsFailed': 'واصل التدريب',
      'resultsScore': '{correct} / {total} صحيحة',
      'resultsPct': '{pct}%',
      'resultsReview': 'مراجعة الإجابات',
      'resultsRetryMissed': 'أعد الخاطئة',
      'resultsNewSession': 'جلسة جديدة',
      'resultsBackHome': 'التالي: خطة اليوم',
      'resultsTime': 'الوقت المستغرق: {time}',
      'reviewMissed': 'الأسئلة الخاطئة',
      'reviewBookmarks': 'المحفوظة',
      'reviewEmptyMissed': 'لا توجد أسئلة خاطئة. عمل ممتاز.',
      'reviewEmptyBookmarks': 'لا توجد أسئلة محفوظة بعد. اضغط على أيقونة الحفظ في أي سؤال.',
      'reviewCleared': 'يُزال من الخاطئة بعد إجابتين صحيحتين متتاليتين',
      'searchHint': 'ابحث في الأسئلة والخدمات والمفاهيم...',
      'searchEmpty': 'لا نتائج. جرّب كلمة أخرى.',
      'statsTitle': 'إحصاءاتك',
      'statsAnswered': 'المُجاب عنها',
      'statsAccuracy': 'الدقة',
      'statsByCategory': 'الدقة حسب القسم',
      'statsExams': 'سجل الاختبارات',
      'statsNoExams': 'لم تؤدِّ أي اختبار بعد.',
      'statsPassed': 'نجاح',
      'statsFailed': 'رسوب',
      'statsBestCategory': 'أقوى موضوع',
      'statsWorstCategory': 'يحتاج إلى جهد',
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsDailyGoal': 'الهدف اليومي',
      'settingsDailyGoalSub': '{n} سؤالاً يومياً',
      'settingsReset': 'مسح كل التقدم',
      'settingsResetConfirm': 'سيحذف هذا كل الإجابات والسلسلة ونتائج الاختبارات. هل أنت متأكد؟',
      'settingsResetYes': 'امسح كل شيء',
      'cancel': 'إلغاء',
      'settingsShare': 'شارك التطبيق',
      'settingsRate': 'قيّم التطبيق',
      'settingsAbout': 'حول التطبيق وإخلاء المسؤولية',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'تُحفظ الأسئلة والإجابات والتقدم على هاتفك ولا تُرفع. لا حاجة إلى حساب. يعرض التطبيق إعلانات عبر Google AdMob، وقد يستخدم معرّفات الجهاز وإعلانات مخصصة إذا سمحت بذلك. في بعض المناطق يمكنك تغيير خيارات الإعلانات عند الطلب. تتولى المشتريات متجر التطبيقات وRevenueCat، ولا نطّلع على بيانات الدفع.',
      'developedBy': 'تطوير RoidNet',
      'customAppPitch': 'اطلب تطبيق جوال مخصصاً لنشاطك',
      'contactWhatsapp': 'واتساب',
      'website': 'الموقع',
      'version': 'الإصدار {v}',
      'disclaimerTitle': 'حول التطبيق وإخلاء المسؤولية',
      'disclaimerBody': 'يحتوي هذا التطبيق على أسئلة تدريبية كتبتها RoidNet ومنسجمة مع دليل اختبار AWS Certified Cloud Practitioner ‏(CLF-C02) العام. وهي ليست أسئلة الاختبار الرسمية، ولا يعرف أحد خارج AWS الأسئلة الفعلية لاختبارك.\n\nتتغير خدمات AWS ودليل الاختبار مع الوقت. راجع دائماً وثائق AWS الرسمية ودليل الاختبار قبل الاعتماد على أي تفاصيل.\n\nيعرض كل سؤال مرجع المجال الذي يقيسه لتتحقق منه بنفسك.\n\nهذا التطبيق مستقل. وهو غير تابع لشركة Amazon Web Services, Inc. ولا ترعاها أو تعتمدها. AWS علامة تجارية لشركة Amazon.com, Inc. أو الشركات التابعة لها.',
      'disclaimerAccept': 'فهمت',
      'ok': 'حسناً',
      'done': 'تم',
      'seeAll': 'عرض الكل',
      'emptyCategoryBody': 'أسئلة هذا القسم قيد الكتابة وستصدر في تحديث.',
      'close': 'إغلاق',
      'back': 'رجوع',
      'continue': 'متابعة',
      'retry': 'إعادة المحاولة',
      'welcomeTitle': 'اجتز اختبار AWS Cloud Practitioner',
      'welcomeSub': 'تدريب يتبع تقدمك، مع شرح لكل إجابة ومصدرها.',
      'welcomeB1': 'أسئلة أصلية متوافقة مع دليل اختبار CLF-C02 العام',
      'welcomeB2': 'اختبارات تجريبية بوقت محدد ودرجة النجاح الحقيقية',
      'welcomeB3': 'اعرف دقتك في التدريب ومواضيعك الضعيفة',
      'settingsLanguage': 'اللغة',
      'langSystem': 'لغة الجهاز',
      'translatedNote': 'التطبيق والشروح مترجمان. تبقى الأسئلة وخيارات الإجابة بالإنجليزية، مثل الاختبار الحقيقي.',
      'dateTitle': 'متى اختبارك؟',
      'dateSub': 'نستخدم ذلك لضبط وتيرة دراستك.',
      'date_soon': 'خلال أسبوعين',
      'date_month': 'خلال شهر',
      'date_later': 'بعد شهر إلى 3 أشهر',
      'date_none': 'لا موعد بعد',
      'goalTitle': 'اختر هدفاً يومياً',
      'goalSub': 'عادة يومية صغيرة أفضل من مذاكرة اللحظة الأخيرة.',
      'goalPlan': '{n} سؤالاً يومياً تغطي كل الأسئلة وعددها {total} في نحو {days} يوماً.',
      'paywallTitle': 'افتح كل شيء لاختبارك',
      'paywallLimitTitle': 'استخدمت اختبار اليوم التجريبي المجاني',
      'paywallResultTitle': 'هل أنت جاهز للاختبار التجريبي التالي؟',
      'paywallSub': 'المجاني يشمل التدريب الأساسي واختباراً تجريبياً واحداً يومياً. وPro يزيل الحدود.',
      'paywallB1': 'اختبارات تجريبية كاملة بلا حد',
      'paywallB2': 'تدريب على نقاط الضعف من أخطائك',
      'paywallB3': 'يدعم التطوير المستمر',
      'paywallB4': 'قراءة صوتية لكل سؤال',
      'plansUnavailable': 'تعذّر تحميل الخطط. تحقق من اتصالك وحاول مرة أخرى.',
      'perWeek': '{price} أسبوعياً',
      'perMonth': '{price} شهرياً',
      'plan_pro_weekly': 'أسبوعي',
      'plan_pro_monthly': 'شهري',
      'plan_pro_yearly': 'سنوي',
      'plan_pro_lifetime': 'مدى الحياة',
      'planLifetimeNote': 'دفعة واحدة، وهو لك للأبد',
      'planRenewsWeekly': 'يتجدد كل أسبوع حتى تلغيه',
      'planRenewsMonthly': 'يتجدد كل شهر حتى تلغيه',
      'planRecommended': 'موصى به',
      'ctaTrial': 'ابدأ التجربة المجانية',
      'ctaContinue': 'متابعة',
      'purchaseFailed': 'لم تكتمل عملية الشراء. لم يُخصم منك شيء.',
      'restorePurchases': 'استعادة المشتريات',
      'restoreOk': 'تمت استعادة المشتريات',
      'restoreNone': 'لا توجد مشتريات لاستعادتها',
      'legalSub': 'تتجدد الاشتراكات الأسبوعية والشهرية والسنوية تلقائياً بالسعر المعروض حتى تلغيها، ويُخصم المبلغ من حسابك في المتجر. وإذا تضمّن تجربة مجانية فسيُخصم المبلغ عند انتهائها ما لم تلغِ قبل ذلك. يعرض المتجر مدة التجربة وتاريخ الخصم قبل أن تؤكد. يمكنك الإدارة أو الإلغاء في أي وقت من إعدادات حسابك في المتجر.',
      'legalOneOff': 'دفعة واحدة تُخصم من حسابك في المتجر. لا تتجدد.',
      'welcomeOffer': 'عرض ترحيبي لمرة واحدة',
      'proUpgrade': 'الترقية إلى Pro',
      'proActive': 'Pro مفعّل',
      'examSuffix': 'اختبار',
      'suffixNew': 'جديدة',
      'suffixMissed': 'خاطئة',
      'cat_concepts': 'مفاهيم السحابة',
      'cat_security': 'الأمان والامتثال',
      'cat_services': 'التقنية والخدمات',
      'cat_billing': 'الفوترة والأسعار والدعم',
      'questionsEnglishNote': 'الأسئلة والشروح بالإنجليزية، كما في الاختبار الحقيقي. أما التطبيق فواجهته بلغتك.',
      'settingsWhatsNew': '''ما الجديد''',
      'whatsNewTitle': '''ما الجديد''',
      'whatsNewBody': '''يوسع هذا الإصدار بنك الأسئلة إلى 1231 سؤال تدريبي أصلي عبر مجالات CLF-C02 الأربعة: مفاهيم السحابة، والأمان والامتثال، والتقنية والخدمات، والفوترة والتسعير.

كل سؤال يحمل شرحه الخاص، ومرجعًا إلى مجال الاختبار أو توثيق AWS الذي يتوافق معه.

جديد: دليل دراسة قصير لكل مجال، تجده في الإعدادات ثم أدلة الدراسة.''',
      'settingsGuides': '''أدلة الدراسة''',
      'guidesTitle': '''أدلة الدراسة''',
      'guidesSub': '''توجيه قصير لكل مجال من مجالات الاختبار قبل بدء التدريب.''',
      'guide_concepts_title': '''مفاهيم السحابة''',
      'guide_concepts_body': '''تغطي مفاهيم السحابة قيمة الحوسبة السحابية: المناطق ومناطق التوفر، والمرونة مقابل قابلية التوسع، ونموذج المسؤولية المشتركة، وركائز Well-Architected، واستراتيجيات الترحيل.

طريقة الدراسة:
هذه الأسئلة مصطلحات بحكم.
تعلم كل تعريف بدقة، ثم تدرب على تمييز أي مفهوم يصفه السيناريو.
'إضافة نسخ تلقائيًا' هي المرونة، و'نسخة أكبر' هي التوسع الرأسي.

انتبه إلى:
حدود المسؤولية المشتركة حسب نوع الخدمة.
الركائز الست لـ Well-Architected.
حروف R الست أو السبع للترحيل.''',
      'guide_security_title': '''الأمان والامتثال''',
      'guide_security_body': '''الأمان هو أكبر مجالات CLF-C02: IAM، والتشفير، وخدمات الكشف (CloudTrail وConfig وGuardDuty)، وضوابط الشبكة، ووثائق الامتثال.

طريقة الدراسة:
تعلم وظيفة كل خدمة أمنية في جملة واحدة، ثم أي سيناريو يستدعيها.
'تسجيل استدعاءات API' هو CloudTrail، و'تقييم الإعدادات مقابل القواعد' هو Config، و'كشف التهديدات' هو GuardDuty.
نظافة حساب root ومبدأ أقل الامتيازات يتكرران باستمرار.

انتبه إلى:
مجموعات الأمان (ذات حالة، على مستوى النسخة) مقابل NACL (بلا حالة، على مستوى الشبكة الفرعية).
من يرقع ماذا في المسؤولية المشتركة.
KMS مقابل CloudHSM.''',
      'guide_services_title': '''التقنية والخدمات''',
      'guide_services_body': '''يقيس هذا المجال قدرتك على مطابقة الحاجة مع خدمة AWS الصحيحة: الحوسبة، والتخزين، وقواعد البيانات، والشبكات، والمراسلة، والتحليلات، والذكاء الاصطناعي.

طريقة الدراسة:
ابنِ بطاقة ذهنية من سطر واحد لكل خدمة.
S3 تخزين كائنات، RDS علائقية مُدارة، DynamoDB بلا SQL مفتاح-قيمة، Lambda حوسبة بالأحداث، SQS طوابير، SNS مواضيع.
أسئلة السيناريو تذكر متطلبات تشير إلى بطاقة واحدة.

انتبه إلى الخلطات الشائعة:
SNS مقابل SQS.
EBS مقابل EFS مقابل S3.
ALB مقابل NLB.
أي الخدمات بلا خوادم.''',
      'guide_billing_title': '''الفوترة والتسعير''',
      'guide_billing_body': '''تغطي الفوترة نماذج التسعير (On-Demand وReserved وSpot وSavings Plans)، وأدوات التكلفة (Cost Explorer وBudgets وCUR)، وخطط الدعم، والفئة المجانية.

طريقة الدراسة:
اربط كل خيار شراء بشكل حمل.
24/7 ثابت يعني Reserved أو Savings Plans.
الدفعات القابلة للمقاطعة تعني Spot.
التجارب غير المتوقعة تعني On-Demand.
تعلم وظيفة كل أداة تكلفة.

انتبه إلى:
ما تجمعه الفوترة الموحدة.
تسعير نقل البيانات (الداخل مجاني والخارج مفوتر).
أي خطة دعم تفتح أي ميزة (TAM = Enterprise).''',
    },
  };
}

extension Tr on BuildContext {
  /// Localised category title, falling back to the manifest title.
  String cat(String id, String fallback) {
    final v = Strings.of(this).t('cat_$id');
    return v == 'cat_$id' ? fallback : v;
  }


  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
