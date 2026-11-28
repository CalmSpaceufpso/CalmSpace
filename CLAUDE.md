# CalmSpace

App Flutter + Firebase. Responder breve y en español.

## Rediseño de autenticación (rama `rediseno-figma`)

Figma: https://www.figma.com/design/f14YbmTowkgiylvqsedMzJ/CALMSPACE

### Orden de pantallas

| # | Pantalla | Nodo | Estado |
|---|---|---|---|
| 1 | Bienvenida | `6:2210` | Aprobada |
| 2 | CrearCuenta (paciente) | `6:2346` | Aprobada |
| 3 | Intereses | `6:2457` | Aprobada |
| 4 | RegistroProfesional | pedir enlace | Siguiente |
| 5 | PerfilProfesional | pedir enlace | Pendiente |
| 6 | RecuperarContrasena | pedir enlace | Pendiente |

### Forma de trabajo

- Una pantalla a la vez; esperar la aprobación antes de pasar a la siguiente.
- Pedir a Figma solo la pantalla en curso, para ahorrar llamadas.
- Commit solo cuando el usuario apruebe. No hacer push ni abrir PR si no lo pide.
- No incluir en commits los archivos generados de `linux/`, `macos/` y
  `windows/` (solo cambian finales de línea).
- Validar con `flutter analyze` (referencia: 0 errores, 167 avisos). No escribir
  pruebas nuevas ni usar emulador; el usuario revisa lo visual. Correr pruebas
  existentes solo si se toca lógica.
- No inventar lógica: preguntar. Si un campo actual no aparece en Figma (como
  teléfono), o uno de Figma no existe en el código, preguntar antes de quitarlo
  o crearlo.
- Se puede cambiar la navegación y la lógica descrita abajo; lo demás de
  Firebase no se toca.

### Archivos que la app usa (editar solo estos)

- `lib/main.dart`
- `lib/screens/auth/welcome_screen.dart`
- `lib/screens/auth/login_screen.dart`
- `lib/screens/auth/create_account_screen.dart` (registro de paciente, paso 1)
- `lib/screens/auth/interests_screen.dart` (registro de paciente, paso 2)
- `lib/screens/auth/widgets/auth_widgets.dart` (fondo y hoja, cabecera con
  progreso, botón principal y check; reutilizarlos en el registro)
- `lib/screens/auth/legal_screen.dart`
- `lib/screens/register_screen.dart` (solo psicólogo, hasta su rediseño)
- `lib/screens/home_screen.dart`

No editar los duplicados sin uso: `lib/screens/login/`,
`lib/screens/register/`, `lib/screens/home/`,
`lib/screens/auth/register_screen.dart` (solo reexporta),
`lib/screens/auth/pending_approval_screen.dart` y
`lib/screens/pending_approval_screen.dart` (`main.dart` usa `_PendingScreen`).

## Decisiones

- Sin sesión y al cerrar sesión se muestra Bienvenida. "Crear una cuenta" en el
  login lleva a Bienvenida.
- El rol se elige en Bienvenida y se envía al registro; no hay selector de rol.
- En ambos roles la cuenta se crea al terminar el paso 2.
- Intereses se puede omitir. "Comenzar" crea la cuenta y guarda en el usuario la
  lista `interests` (nombres en español, en el orden del diseño); "Omitir por
  ahora" la guarda vacía. Los marcados se conservan al volver al paso 1.
- Si la cuenta se crea pero falla el guardado de datos, el reintento no crea otra
  cuenta y no se permite volver.
- La contraseña no se guarda en el dispositivo ni en Firestore.
- Google: se deja como está ("Próximamente") en el registro de psicólogo;
  CrearCuenta (paciente) no lo muestra.
- CrearCuenta: confirmar contraseña; correo con formato `nombre@dominio.com`;
  check (círculo azul de 22 px) en correo válido y contraseñas coincidentes.
- Barra de seguridad informativa, no bloquea (mínimo 6): un tramo por 8+
  caracteres, mayúsculas y minúsculas, número y símbolo. Textos: Muy débil,
  Débil, Segura, Muy segura.
- Si al crear la cuenta se rechaza el correo (repetido o inválido) o la
  contraseña, se vuelve al paso 1 con los datos puestos y el error.
- Términos y Privacidad: crear pantallas con texto provisional, marcado como
  pendiente.
- Los psicólogos nuevos quedan en `pendiente`. Se aprueban manualmente en
  Firebase cambiando el estado a `activo` (no `aprobado`).
- Bienvenida usa los iconos originales de Figma (no Flaticon) y el logo
  `assets/images/logo_calmspace.svg` (nodo `30:2`), en blanco y volteado en
  vertical como en Figma.
- No cambiar todavía el icono del lanzador.

## Diseño

Para cambios visuales, sigue DESIGN.md (`assets/images/DESIGN.md`). Colores,
sombras y radios están en `lib/theme/calm_theme.dart`.

## Iconos

- Usar los iconos propios de `assets/images/icons/` (24 x 24, `#1F5FE0`) con el
  widget `CalmIcon` (`lib/widgets/calm_icon.dart`): activo `#1F5FE0`, inactivo
  `#7C8AA0`; los `_duotono` no se tiñen.
- No usar iconos de Flutter si hay equivalente claro. Si falta uno, avisar. Al
  añadir un duotono, agregarlo a `CalmIcon.duotoneIcons`.

## Pendientes

- **Al hacer el registro del psicólogo**, corregir:
  1. Editar perfil nunca debe cambiar el `status` (hoy
     `edit_profile_screen.dart` guarda `activo` por el valor por defecto de
     `UserProfile`).
  2. Un psicólogo recién registrado no debe ver el inicio antes de "Cuenta en
     revisión" (`main.dart` puede consultar el usuario antes de que se guarde).
- **Reglas de Firestore:** no publicarlas todavía; revisarlas junto con el botón
  de datos de prueba del catálogo (`SeedData.injectDummyPsychologists`). Las
  reglas no están en el repositorio.
- **Login:** por ahora sin cambios visuales.

## Notas

- El registro todavía guarda `status: 'activo'` también para psicólogos.
- Intereses dice "Puedes cambiar esto cuando quieras", pero todavía no hay
  pantalla para cambiarlos.
- El logo anterior sigue en el login y el registro de psicólogo
  (`i.postimg.cc`). El icono del lanzador de Android es el de Flutter.
- `assets/images/welcome/icono_hojas.svg` ya no se usa.
- `test/screens/register_screen_test.dart` prueba el registro duplicado, no el
  que usa la app.
- El aviso `unhandled element <filter/>` viene de `tarjeta.svg`; la sombra se
  replica en Flutter.
