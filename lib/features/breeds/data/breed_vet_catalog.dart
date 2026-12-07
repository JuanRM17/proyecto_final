import '../models/breed.dart';

/// Información veterinaria que se muestra en la ficha de una raza.
class VetInfo {
  const VetInfo({
    required this.description,
    required this.care,
    required this.diseases,
    this.isGeneric = false,
  });

  final String description;
  final List<String> care;
  final List<String> diseases;

  /// true cuando no hay datos específicos de la raza y se muestran
  /// recomendaciones generales para bovinos.
  final bool isGeneric;
}

/// Combina los datos de Firebase con el catálogo local: lo que venga de
/// Firebase tiene prioridad, campo por campo.
VetInfo resolveVetInfo(Breed breed) {
  final local = _lookup(breed.name) ?? _lookup(breed.id);
  final fallback = local ?? _generic;

  final hasRemote = breed.vetDescription.isNotEmpty ||
      breed.care.isNotEmpty ||
      breed.diseases.isNotEmpty;

  return VetInfo(
    description: breed.vetDescription.isNotEmpty
        ? breed.vetDescription
        : fallback.description,
    care: breed.care.isNotEmpty ? breed.care : fallback.care,
    diseases: breed.diseases.isNotEmpty ? breed.diseases : fallback.diseases,
    isGeneric: local == null && !hasRemote,
  );
}

VetInfo? _lookup(String raw) {
  final name = _normalize(raw);
  if (name.isEmpty) return null;
  for (final entry in _catalog) {
    if (entry.aliases.any(name.contains)) return entry.info;
  }
  return null;
}

String _normalize(String s) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  final lower = s.toLowerCase();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf.toString().replaceAll(RegExp(r'[_\-]+'), ' ');
}

class _Entry {
  const _Entry(this.aliases, this.info);
  final List<String> aliases;
  final VetInfo info;
}

// El orden importa: las razas compuestas van antes que sus razas base
// (por ejemplo, "brangus" contiene "angus").
const _catalog = <_Entry>[
  _Entry(['brangus'], VetInfo(
    description:
        'Raza compuesta (aprox. 5/8 Angus × 3/8 Brahman). Une la calidad de '
        'canal del Angus con la rusticidad del cebú: buena tolerancia al calor '
        'y a los parásitos externos, y partos generalmente sin complicaciones.',
    care: [
      'Vacunación contra clostridiosis y enfermedades reproductivas (IBR, DVB, leptospirosis).',
      'Control de garrapatas y moscas según la carga del potrero.',
      'Desparasitación interna guiada por análisis coproparasitoscópico.',
      'Suplementación mineral, sobre todo fósforo y microminerales en pastoreo.',
      'Sombra y agua limpia disponibles todo el día.',
    ],
    diseases: [
      'Anaplasmosis y babesiosis (transmitidas por garrapatas).',
      'Parasitosis gastrointestinales.',
      'Queratoconjuntivitis infecciosa (ojo rosado).',
      'Clostridiosis (pierna negra, edema maligno).',
    ],
  )),
  _Entry(['beefmaster'], VetInfo(
    description:
        'Raza compuesta de Brahman, Hereford y Shorthorn, seleccionada por '
        'fertilidad, habilidad materna y adaptación a climas cálidos y secos.',
    care: [
      'Calendario de vacunación clostridial y reproductiva.',
      'Programa de control de garrapatas y mosca del cuerno.',
      'Revisión de condición corporal antes del empadre.',
      'Suplementación mineral y proteica en época seca.',
    ],
    diseases: [
      'Anaplasmosis y babesiosis.',
      'Queratoconjuntivitis infecciosa (en animales de cara clara).',
      'Parasitosis gastrointestinales.',
      'Deficiencias minerales (fósforo, cobre, selenio).',
    ],
  )),
  _Entry(['santa gertrudis'], VetInfo(
    description:
        'Raza compuesta Shorthorn × Brahman desarrollada para el trópico. '
        'Pelaje rojo y piel pigmentada que la protegen del sol; buena '
        'ganancia de peso en pastoreo.',
    care: [
      'Vacunación clostridial y contra enfermedades reproductivas.',
      'Control estratégico de garrapatas.',
      'Recorte y revisión de pezuñas en animales de engorda.',
      'Suplementación mineral en pastoreo.',
    ],
    diseases: [
      'Anaplasmosis y babesiosis.',
      'Parasitosis internas.',
      'Prolapso de prepucio en toros.',
      'Clostridiosis.',
    ],
  )),
  _Entry(['holstein', 'frisona', 'friesian'], VetInfo(
    description:
        'Raza lechera de muy alta producción. Su elevada demanda metabólica la '
        'hace sensible a desbalances nutricionales en el periparto y al estrés '
        'por calor; requiere manejo intensivo de ordeño, nutrición y confort.',
    care: [
      'Ración balanceada con énfasis en la transición (3 semanas antes y después del parto).',
      'Rutina de ordeño higiénica: presellado, secado y sellado de pezones.',
      'Sombra, ventilación o aspersores para evitar el estrés calórico.',
      'Recorte funcional de pezuñas 2 veces al año.',
      'Monitoreo de celos y revisiones reproductivas periódicas.',
      'Vacunación contra IBR, DVB, leptospirosis y clostridiosis.',
    ],
    diseases: [
      'Mastitis clínica y subclínica.',
      'Hipocalcemia (fiebre de leche) y cetosis.',
      'Desplazamiento de abomaso.',
      'Laminitis y otras cojeras.',
      'Retención de placenta y metritis.',
      'BLAD (deficiencia de adhesión leucocitaria, de origen genético).',
    ],
  )),
  _Entry(['jersey'], VetInfo(
    description:
        'Raza lechera de talla pequeña y leche con alto contenido de grasa y '
        'proteína. Eficiente y de partos fáciles, pero con alta predisposición '
        'a trastornos del calcio alrededor del parto.',
    care: [
      'Dieta aniónica o control de calcio en el preparto.',
      'Rutina de ordeño higiénica y monitoreo de células somáticas.',
      'Sombra y agua fresca: tolera el calor mejor que la Holstein, pero lo resiente.',
      'Vigilancia de condición corporal para evitar vacas gordas al parto.',
      'Vacunación reproductiva y clostridial.',
    ],
    diseases: [
      'Hipocalcemia (fiebre de leche), con incidencia mayor que en otras razas.',
      'Mastitis.',
      'Cetosis.',
      'Retención de placenta.',
    ],
  )),
  _Entry(['pardo suizo', 'brown swiss', 'suizo'], VetInfo(
    description:
        'Raza de doble propósito (leche y carne), robusta y longeva, con buena '
        'adaptación a climas cálidos y a sistemas de pastoreo.',
    care: [
      'Higiene en el ordeño y sellado de pezones.',
      'Recorte de pezuñas periódico.',
      'Suplementación mineral y energética en lactancia.',
      'Uso de sementales libres de defectos genéticos conocidos.',
      'Vacunación reproductiva y clostridial.',
    ],
    diseases: [
      'Mastitis.',
      'Cojeras y laminitis.',
      'Atrofia muscular espinal (SMA, genética).',
      'Mielopatía degenerativa progresiva o "weaver" (genética).',
    ],
  )),
  _Entry(['gyr', 'gir'], VetInfo(
    description:
        'Cebú lechero de origen indio, muy rústico y resistente al calor y a '
        'las garrapatas. Base de cruzas como el Girolando para el trópico.',
    care: [
      'Estimulación con el becerro al ordeño (bajada de leche dependiente de la cría).',
      'Higiene de ordeño y sellado de pezones.',
      'Control de garrapatas aunque su resistencia sea alta.',
      'Suplementación mineral en pastoreo.',
    ],
    diseases: [
      'Mastitis.',
      'Anaplasmosis y babesiosis (menor susceptibilidad que razas europeas).',
      'Parasitosis gastrointestinales.',
      'Deficiencias minerales.',
    ],
  )),
  _Entry(['brahman'], VetInfo(
    description:
        'Cebú de carne con gran tolerancia al calor, a la humedad y a los '
        'insectos gracias a su piel suelta y pigmentada y a sus glándulas '
        'sudoríparas. Temperamento sensible; requiere manejo tranquilo.',
    care: [
      'Manejo calmado en corrales para reducir el estrés y las lesiones.',
      'Vacunación clostridial y contra enfermedades reproductivas.',
      'Desparasitación estratégica según la época de lluvias.',
      'Suplementación mineral, en especial fósforo.',
      'Protección contra el frío y los cambios bruscos de temperatura.',
    ],
    diseases: [
      'Anaplasmosis y babesiosis (más resistente, pero no inmune).',
      'Parasitosis gastrointestinales.',
      'Deficiencias minerales en pastoreo.',
      'Problemas respiratorios en climas fríos.',
    ],
  )),
  _Entry(['nelore', 'nellore'], VetInfo(
    description:
        'Cebú blanco de carne, muy difundido en Sudamérica. Rústico, de buena '
        'habilidad materna y alta resistencia a ectoparásitos.',
    care: [
      'Vacunación clostridial, contra rabia paralítica en zonas endémicas y reproductiva.',
      'Suplementación mineral con fósforo.',
      'Desparasitación estratégica.',
      'Manejo tranquilo por su temperamento reactivo.',
    ],
    diseases: [
      'Rabia paralítica bovina (transmitida por murciélago hematófago).',
      'Parasitosis gastrointestinales.',
      'Deficiencias minerales.',
      'Clostridiosis.',
    ],
  )),
  _Entry(['guzerat', 'indobrasil', 'indo brasil'], VetInfo(
    description:
        'Cebú de doble propósito, de gran tamaño y rusticidad, adaptado a '
        'zonas tropicales y secas.',
    care: [
      'Vacunación clostridial y reproductiva.',
      'Control de garrapatas y desparasitación estratégica.',
      'Suplementación mineral y de proteína en época seca.',
      'Revisión del prepucio en toros.',
    ],
    diseases: [
      'Anaplasmosis y babesiosis.',
      'Parasitosis internas.',
      'Prolapso de prepucio en toros.',
      'Deficiencias minerales.',
    ],
  )),
  _Entry(['angus', 'aberdeen'], VetInfo(
    description:
        'Raza de carne británica, sin cuernos, precoz y con excelente '
        'marmoleo. Buena facilidad de parto y habilidad materna; menos '
        'adaptada al calor extremo que las razas cebuinas.',
    care: [
      'Sombra y agua abundante en climas cálidos.',
      'Vacunación clostridial y contra enfermedades respiratorias en becerros.',
      'Transición gradual a dietas de engorda para evitar acidosis.',
      'Selección de sementales libres de defectos genéticos (AM, NH).',
      'Desparasitación y control de moscas.',
    ],
    diseases: [
      'Complejo respiratorio bovino (neumonía) en becerros.',
      'Acidosis ruminal y timpanismo en engorda.',
      'Estrés calórico.',
      'Artrogriposis múltiple y hidrocefalia neuropática (genéticas).',
      'Hipertensión pulmonar en zonas de altura.',
    ],
  )),
  _Entry(['hereford'], VetInfo(
    description:
        'Raza de carne británica de cara blanca, dócil y eficiente en pastoreo. '
        'La falta de pigmento alrededor de los ojos la predispone a problemas '
        'oculares y a lesiones por sol.',
    care: [
      'Sombra y protección solar; preferir animales con pigmento periocular.',
      'Revisión frecuente de ojos y control de moscas.',
      'Vacunación clostridial y reproductiva.',
      'Suplementación mineral en pastoreo.',
    ],
    diseases: [
      'Queratoconjuntivitis infecciosa (ojo rosado).',
      'Carcinoma ocular de células escamosas ("cáncer de ojo").',
      'Fotosensibilización y quemaduras en ubre.',
      'Timpanismo en praderas con leguminosas.',
    ],
  )),
  _Entry(['charolais', 'charoles'], VetInfo(
    description:
        'Raza de carne francesa, de gran tamaño y crecimiento muscular rápido. '
        'Sus becerros pesados elevan el riesgo de partos difíciles en vaquillas.',
    care: [
      'Supervisión de partos, sobre todo en vaquillas de primer parto.',
      'Uso de toros de bajo peso al nacer para vaquillas.',
      'Transición gradual a dietas altas en grano.',
      'Recorte de pezuñas en animales pesados.',
      'Vacunación clostridial y respiratoria.',
    ],
    diseases: [
      'Distocia (parto difícil).',
      'Acidosis ruminal en engorda.',
      'Cojeras por el peso corporal.',
      'Neumonía en becerros.',
    ],
  )),
  _Entry(['simmental', 'simental', 'fleckvieh'], VetInfo(
    description:
        'Raza suiza de doble propósito, de rápido crecimiento y buena '
        'producción de leche para la cría.',
    care: [
      'Vigilancia de partos en vaquillas.',
      'Recorte de pezuñas periódico.',
      'Vacunación clostridial y reproductiva.',
      'Selección de sementales libres de defectos genéticos.',
    ],
    diseases: [
      'Distocia.',
      'Cojeras y problemas de pezuña.',
      'Mastitis en vacas de alta producción.',
      'Hemimelia tibial y otros defectos genéticos.',
      'Ojo rosado en animales de cara blanca.',
    ],
  )),
  _Entry(['limousin', 'limusin'], VetInfo(
    description:
        'Raza de carne francesa de gran rendimiento en canal y bajo contenido '
        'de grasa. Puede tener temperamento nervioso.',
    care: [
      'Manejo tranquilo y corrales seguros.',
      'Supervisión de partos en vaquillas.',
      'Vacunación clostridial y respiratoria.',
      'Transición gradual de dietas en engorda.',
    ],
    diseases: [
      'Distocia moderada.',
      'Acidosis ruminal.',
      'Lesiones por manejo debidas al temperamento.',
      'Neumonía en becerros.',
    ],
  )),
  _Entry(['shorthorn', 'durham'], VetInfo(
    description:
        'Raza británica de doble propósito, dócil y de buena habilidad '
        'materna, base de muchas razas compuestas.',
    care: [
      'Vacunación clostridial y reproductiva.',
      'Higiene de ordeño en líneas lecheras.',
      'Selección de sementales libres de defectos genéticos (TH, PHA).',
      'Sombra en climas cálidos.',
    ],
    diseases: [
      'Mastitis en líneas lecheras.',
      'Hemimelia tibial (TH, genética).',
      'Hipoplasia pulmonar con anasarca (PHA, genética).',
      'Estrés calórico.',
    ],
  )),
];

const _generic = VetInfo(
  isGeneric: true,
  description:
      'Recomendaciones generales para ganado bovino. Ajústalas con tu médico '
      'veterinario según la región, el sistema de producción y la edad de '
      'los animales.',
  care: [
    'Vacunación contra clostridiosis y enfermedades reproductivas (IBR, DVB, leptospirosis).',
    'Desparasitación interna y externa estratégica.',
    'Agua limpia, sombra y suplementación mineral permanente.',
    'Revisión de pezuñas, ojos y condición corporal.',
    'Pruebas periódicas de tuberculosis y brucelosis.',
  ],
  diseases: [
    'Clostridiosis (pierna negra, edema maligno).',
    'Brucelosis y tuberculosis bovina.',
    'IBR y diarrea viral bovina (DVB).',
    'Anaplasmosis y babesiosis.',
    'Parasitosis gastrointestinales.',
  ],
);
