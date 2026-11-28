# CalmSpace · Guía de diseño (medidas en px)
Fondo #F7F9FD.

## Tipografía
Títulos y cifras (desde 16): Plus Jakarta Sans, pesos 600 y 700; desde 20, interletrado -1,5%.
Texto, filas, botones y etiquetas: Inter, pesos 400, 500, 600 y 700.
Los archivos (licencia OFL) van en `assets/google_fonts/`; usar otro peso exige añadir su archivo.
Escala de la app: 11, 12, 13, 14, 15, 16, 17, 19, 22, 24, 28, 32. Las vistas de acceso conservan las medidas de Figma.
En código: `calmHeadingFont`, `calmBodyFont`, `CalmType`, `patientTitle(size, weight)`. El peso se pasa a la función; con `copyWith(fontWeight:)` sale una negrita falsa.

## Colores
Primario #1F5FE0; degradado vertical #2F6FEF→#1F5FE0 (presionado #2A63DB→#1A4FC0).
Texto #0B1F3A; secundario #5B6B82; tenue #647289; icono inactivo #7C8AA0 (solo iconos).
Error escrito #B9472E; texto suave sobre azul #D9E6FF. Texto normal con contraste mínimo 4.5:1.
Tinte #E8F0FF; relleno #F4F7FC; relleno 2 #F1F4FA; borde #E3E9F3.
Aqua #35C2C1; éxito texto #14806A; coral #E0604E.
Héroe (diagonal): #0B2A5B, #1F5FE0 (55%), #5B8DEF. Tarjeta destacada (`calmCardGradient`): #2766E0→#123F9B. Línea de progreso: #35C2C1→#1F5FE0.

## Sombras (color, y, blur sigma)
Tarjeta: #1E468C 8%, 8, 11. Botón: #1F5FE0 28%, 5, 5. Suave: #1E468C 10%, 4, 6.
Selección ánimo: #35C2C1 38%, 8, 7.

## Tarjetas
Blanca, radio 24, borde 1, sombra tarjeta, padding 32 (listas 24).
Título 19/600, apoyo 14/400. Dato grande 28/700.
Icono en recuadro tinte 48-56, radio 14-16. Lista: icono 40 (radio 12), texto 15/600, divisor 1.
Profesional: avatar 64 con punto aqua, nombre 17/600, especialidad 13, estrellas #F5B82E, botón tinte alto 40.
Progreso semanal: anillo radio 52, grosor 12, fondo tinte, "3/7" 20/700.

## Botones (alto 56, radio 28, texto 17/600)
Primario: degradado + sombra; deshabilitado #C9D6EE.
Secundario: tinte, texto primario; presionado #D5E3FB; deshabilitado #F1F4FA/#A9B6CC.
Fantasma: solo texto. Coral (solo destructivo): #E0604E; presionado #C9513D; deshabilitado #F5D2CB.
Cristal (sobre héroe): blanco 18%, borde blanco 35% 1.5. Circular: 56.

## Campos (alto 56, radio 16, texto 15)
Normal: relleno + borde. Foco: blanco, borde primario 2 + sombra botón. Lleno: relleno sin borde.
Error: borde coral 1.5 y mensaje 12 coral. Éxito: borde aqua 1.5, check blanco en círculo aqua 22.
Multilínea alto 120, contador 12. Buscador: blanco, radio 28, sombra suave.
Interruptor 64x36. Casilla 24, radio 7. Día: círculo 44. Segmentado alto 44.
Chip horario 120x44; deshabilitado #EDF1F8/#B9C4D6.
Fortaleza: 4 barras 40x8: #3A67E0, #2F7DF0, #2BB8E0, vacía #E6EAF2.

## Chips (texto 14/600, píldora)
Filtro alto 40: normal relleno 2 + borde; seleccionado degradado, texto blanco.
Estado alto 36 (fondo/texto): Agendada #E8F0FF/#1F5FE0; Confirmada #DDF0F0/#2E9A9B;
Pendiente #F8E6D2/#C98443; Rechazado #F6DDD6/#B85C4A; Activo #E0F5F3/#1B8F8E.
Rol alto 44, tinte, con icono. Insignia numérica 24, primario.

## Estado de ánimo (nunca emojis; SVG en assets/images/animo/)
Fondo/trazo: muy_mal #F6DDD6/#B85C4A; mal #F8E6D2/#C98443; regular #ECE9F6/#7B72B8;
bien #DDF0F0/#2E9A9B; excelente #DCE8FF/#1F5FE0.
Ficha 64x92, radio 20, carita 36, texto 11/600. Seleccionada: borde aqua 2, sombra, check 22 arriba a la derecha.

## Navegación
Cabecera inicio: fecha 11/600 tenue, saludo 28/700, apoyo 14.
Cabecera interna: atrás en círculo tinte 40, título 17/600, "Paso x de 2" 13.
Barra: 390x84, blanca, radio 32, sombra; activa con píldora tinte 64x36 tras el icono; icono 24, texto 11 (600 activo, 500 inactivo).
Paciente: Inicio, Buscar, Agenda, Mensajes, Perfil. Psicólogo: Inicio, Horarios, Citas, Mensajes, Perfil.
Admin: Panel, Usuarios, Psicólogos, Perfil.
Hoja inferior: radio 32, asa 40x5; "Cerrar sesión" en coral.

## Mensajería
Burbuja radio 20, texto 16: recibida blanca; enviada degradado, texto blanco. Hora 12.
Entrada: alto 56, radio 28, botón enviar 44. Fila conversación: alto 80, radio 20, avatar 56.

## Avatares
Tamaños 28, 40, 56, 88, 96. Sin foto: silueta #B9C3D3 sobre #E6EBF3 con aro blanco 3, o iniciales (#E8F0FF/#1F5FE0, #DDF5F4/#1B8F8E).

## Acceso
Cabecera héroe con esferas y ola blancas translúcidas. Tarjeta de rol radio 28; seleccionada borde primario 2 y check.

## Componentes en código
Escalas en `lib/theme/calm_theme.dart`: `CalmColors`, `CalmSpace` (4, 8, 14, 17, 20, 28, 40),
`CalmType` (display 28/700, título 19/600, encabezado 16/600, fila 15/600, texto 14, nota 12), `CalmRadius`, `CalmShadows`.
Piezas en `lib/widgets/calm_ui.dart`: `CalmHeader`, `CalmBackButton`, `CalmSearchField`, `CalmStateCard`
(vacío y error), `CalmPill`, `CalmHero`, `CalmLoading` y `CalmSkeletonList`.
Movimiento en `lib/theme/calm_motion.dart`; diálogos en `calm_dialog.dart`; avisos en `calm_toast.dart`.
El héroe con el logo de fondo es el elemento distintivo: solo en cabeceras importantes.
