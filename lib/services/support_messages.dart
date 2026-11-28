// MENSAJES PROVISIONALES del MVP para "Apoyo diario".
// Pendiente: que un psicólogo los revise antes de publicar la app.

/// Temas disponibles, en el orden en que se muestran.
const List<String> supportTopics = [
  'Ansiedad',
  'Depresión',
  'Estrés',
  'Autoestima',
  'Duelo',
  'General',
];

const String defaultSupportTopic = 'General';

/// Un mensaje por momento del día: mañana, tarde y noche. No nombran el tema,
/// porque una notificación puede verse con el teléfono bloqueado.
const Map<String, (String, String, String)> supportMessages = {
  'Ansiedad': (
    'Antes de empezar, respira lento tres veces. Un paso a la vez.',
    'Haz una pausa: nombra cinco cosas que ves a tu alrededor.',
    'Suelta los hombros y respira despacio. Por hoy ya hiciste suficiente.',
  ),
  'Depresión': (
    'Empieza con algo pequeño: abrir la ventana o tomar un vaso de agua.',
    '¿A quién podrías escribirle hoy? Un saludo corto también cuenta.',
    'Reconoce una cosa que hiciste hoy, por pequeña que sea.',
  ),
  'Estrés': (
    'Elige una sola prioridad para hoy. Lo demás puede esperar un poco.',
    'Levántate, estira el cuerpo y respira durante un minuto.',
    'Cierra el día: anota lo pendiente y date permiso de descansar.',
  ),
  'Autoestima': (
    'Háblate hoy como le hablarías a alguien que quieres.',
    'Recuerda algo que haces bien y reconócelo.',
    'No necesitas hacerlo todo perfecto para valorar tu esfuerzo.',
  ),
  'Duelo': (
    'No hay una forma correcta de sentirte hoy. Ve a tu ritmo.',
    'Si aparece la tristeza, permítete sentirla sin apurarte.',
    'Cuidarte también es descansar y pedir compañía si la necesitas.',
  ),
  'General': (
    'Buen día. ¿Cómo quieres cuidarte hoy?',
    'Toma un momento para respirar y notar cómo te sientes.',
    'Antes de dormir, piensa en algo bueno que te dejó el día.',
  ),
};
