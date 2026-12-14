# paula-fitness

App QML para [Runik](https://github.com/nextsigner/runik) hecha para **Paula** (judo paralímpico), pensada para usarse **sin mirar**, con o sin TalkBack. Basada en [movete](https://github.com/nextsigner/movete), sin las actividades del hogar.

## Cómo se usa (accesibilidad)
Usa el **modo exploración** de [hegel](https://github.com/nextsigner/hegel) (`Exploracion.qml` + `Sombra.qml`), siempre activo:
- **Pasar un dedo**: dice qué hay debajo ("Botón, Entrenar hoy. Te toca: …").
- **Doble toque**: activa. Sin TalkBack, la app lo detecta sola y deja hasta 1,2 s entre los dos toques (botón **Doble toque: normal / lento / muy lento** en Ayuda: 0,8 / 1,2 / 1,8 s).
- Las voces dicen solo el nombre del botón y qué hace (sin "Botón, …").
- **Siempre vertical**: con el teléfono apaisado la app se gira sola para verse igual que parado.
- **Abajo a la derecha, siempre "Atrás"** (vuelve a la pantalla anterior); en el inicio se llama **"Salir"** y cierra Runik. Abajo a la izquierda, la acción principal de la pantalla (Terminar y guardar, Guardar, Resumen de la semana).
- **Listas**: deslizar con **dos dedos** arriba/abajo para ir de un elemento a otro.
- Con TalkBack: Runik con `accesibilidad.exploracionPropia` le pasa el dedo a la app; si no, quedan las sombras.
- Pantallas de pocos botones, grandes, en columna, texto blanco en negrita sobre negro.
- Casilla **"Voz que explica los botones"** (en Ayuda) para pasar a voz resumida.

## Pantallas
- **Inicio**: Entrenar hoy (elige sola la rutina A, B o C que toca en el mes del plan), Elegir otra rutina, Registrar actividad, Mi registro, Ayuda y ajustes.
- **Clase**: la profesora dicta todo por TTS (igual que movete): "Preparada, lista, ¡ya!", explicación de cada ejercicio, conteo, lados derecho/izquierdo, descansos con cuenta regresiva y porcentaje. Botones: Empezar/Pausa/Seguir (el más grande, arriba), Ejercicio anterior/siguiente, Repetir explicación, Velocidad (lenta/normal/rápida), Terminar y guardar, Salir (el avance queda guardado).
- **Registrar actividad** (solo físicas): judo entrenamiento (min), judo competencia (combates), caminata, trote, bicicleta fija, natación, estiramientos, **peso** (kg) y **cintura** (cm). Botones Menos/Más, día hoy/ayer/anteayer, Guardar.
- **Mi registro**: actividades por día (doble toque para borrar con confirmación), día anterior/siguiente y **resumen de la semana** (rutinas, minutos de judo, días activos, evolución de peso y cintura).

## Datos
- Base: `paula-fitness.sqlite` en `unik.getPath(3)`, tabla `registros (id, fecha 'd/m/aaaa', json)`.
- Settings: categorías `paula_fitness` (inicio del plan, última rutina, voz detallada) y `paula_fitness_clase` (avance y velocidad).

## Formato de rutina (`rutinas/Paula_<n>.json`)
Como en movete, más: `mes`, `tipo` (A, B, C o M), y por ejercicio `lados` (true o `["texto 1","texto 2"]`: cada serie se hace de los dos lados), `descanso` (propio del ejercicio) y `prep` (segundos para acomodarse después de la explicación).

## Plan de 3 meses
Paula: 41 años, 1,50 m, 60 kg. Objetivos: menos grasa abdominal, postura, glúteos, tono, aire, resistencia y fuerza, prevención de lesiones, articulaciones (hombros, rodillas, tobillos) y cuello.
Por semana: A, B y C una vez cada una (días distintos, idealmente sin judo o con horas de diferencia) y la de movilidad antes de cada judo. Mes 1 base y técnica, mes 2 fuerza con peso, mes 3 potencia para competencia.
Material: colchoneta, silla firme contra la pared, pared, banda elástica mediana, 2 botellas de 1,5 l o pesas de 2–4 kg, toalla; en el mes 3, sillón o borde de cama.

### `Paula_0.json` · Movilidad y prevención antes del judo
Unos 15 minutos para preparar tobillos, rodillas, caderas, hombros y cuello antes de cada entrenamiento de judo. Descanso entre series: 10 s.

- marcha en el lugar (1×90 s)
- círculos de tobillo (1×10 por lado)
- círculos de cadera (1×10)
- círculos de hombros (1×15)
- movilidad suave de cuello (1×8)
- mentón hacia atrás (1×8)
- puente de glúteos (1×12)
- la almeja (1×12 por lado)
- elevación de talones (1×15)
- equilibrio en un pie (1×20 s por lado)

### `Paula_1.json` · Mes 1, rutina A: piernas, glúteos y abdomen
Semanas 1 a 4. Base y técnica. Descanso entre series: 40 s.

- marcha en el lugar (1×120 s)
- círculos de tobillo (1×10 por lado)
- sentadilla a la silla (3×12)
- puente de glúteos (3×15)
- patada de glúteo en cuatro apoyos (2×12 por lado)
- la almeja (2×15 por lado)
- elevación de talones (3×15)
- plancha con rodillas apoyadas (3×20 s)
- el bicho muerto (2×10)
- respiración para volver a la calma (1×60 s)

### `Paula_2.json` · Mes 1, rutina B: hombros, espalda, postura y cuello
Semanas 1 a 4. Base y técnica. Descanso entre series: 40 s.

- círculos de hombros (1×20)
- mentón hacia atrás (2×10)
- isometría de cuello adelante y atrás (2×10 s por lado)
- isometría de cuello a los costados (2×10 s por lado)
- ángeles en la pared (2×10)
- remo con banda (3×12)
- rotación de hombro con banda (2×12 por lado)
- flexiones contra la pared (3×10)
- el perro de caza (2×8 por lado)
- brazos en Y boca abajo (2×10)
- estiramiento de pecho en la pared (1×30 s por lado)

### `Paula_3.json` · Mes 1, rutina C: aire, resistencia, tobillos y equilibrio
Semanas 1 a 4. Base y técnica. Descanso entre series: 30 s.

- marcha en el lugar (1×120 s)
- rodillas arriba (5×30 s)
- entradas de judo en sombra (4×30 s)
- desplazamiento lateral (4×30 s)
- sentadilla a la silla (3×15)
- golpes al aire (4×30 s)
- equilibrio en un pie (2×30 s por lado)
- respiración para volver a la calma (1×60 s)

### `Paula_4.json` · Mes 2, rutina A: piernas y glúteos con peso
Semanas 5 a 8. Fuerza con peso. Descanso entre series: 40 s.

- marcha en el lugar (1×120 s)
- círculos de cadera (1×10)
- sentadilla con peso (4×12)
- peso muerto rumano (3×12)
- puente de glúteos con pausa (3×12)
- zancada hacia atrás con apoyo (3×10 por lado)
- la almeja con banda (2×15 por lado)
- elevación de talones a un pie (2×12 por lado)
- plancha (3×30 s)
- el bicho muerto (3×12)
- respiración para volver a la calma (1×60 s)

### `Paula_5.json` · Mes 2, rutina B: tren superior, postura y cuello fuerte
Semanas 5 a 8. Fuerza con peso. Descanso entre series: 40 s.

- círculos de hombros (1×20)
- mentón atrás acostada (2×10)
- isometría de cuello adelante y atrás (3×15 s por lado)
- isometría de cuello a los costados (3×15 s por lado)
- nuca fuerte boca abajo (2×10)
- remo inclinada con peso (3×12)
- press de hombros sentada (3×10)
- rotación de hombro con banda (3×12 por lado)
- flexiones con las manos en la silla (3×10)
- superman (2×10)
- plancha lateral con rodillas (2×20 s por lado)
- estiramiento de pecho en la pared (1×30 s por lado)

### `Paula_6.json` · Mes 2, rutina C: resistencia tipo combate
Semanas 5 a 8. Trabajo de 40 segundos y descanso corto, como los cambios de ritmo de un combate. Descanso entre series: 20 s.

- marcha en el lugar (1×120 s)
- rodillas arriba (6×40 s)
- entradas de judo en sombra (5×40 s)
- sentadillas rápidas a la silla (4×30 s)
- golpes al aire (4×40 s)
- desplazamiento lateral (4×40 s)
- escalador con las manos en la silla (4×30 s)
- equilibrio en un pie (2×40 s por lado)
- respiración para volver a la calma (1×90 s)

### `Paula_7.json` · Mes 3, rutina A: potencia de piernas y glúteos
Semanas 9 a 12. Potencia para la competencia. Descanso entre series: 40 s.

- marcha en el lugar (1×120 s)
- círculos de cadera (1×10)
- sentadilla profunda con peso (4×10)
- sentadilla búlgara (3×8 por lado)
- puente con la espalda en el sillón (3×12)
- puente a una pierna (3×10 por lado)
- peso muerto a una pierna con apoyo (2×8 por lado)
- elevación de talones a un pie (2×15 por lado)
- plancha (3×45 s)
- press antirotación con banda (3×10 por lado)
- respiración para volver a la calma (1×60 s)

### `Paula_8.json` · Mes 3, rutina B: hombros blindados, cuello y postura de competencia
Semanas 9 a 12. Potencia para la competencia. Descanso entre series: 40 s.

- círculos de hombros (1×20)
- mentón atrás acostada (3×12)
- isometría de cuello adelante y atrás (3×20 s por lado)
- isometría de cuello a los costados (3×20 s por lado)
- cuello en cuatro apoyos (2×10)
- remo a un brazo con apoyo en la silla (3×10 por lado)
- press de hombros sentada (3×12)
- separar la banda (3×15)
- rotación de hombro con banda (2×15 por lado)
- flexiones en el piso (3×10)
- plancha lateral (2×25 s por lado)
- superman (2×12)
- estiramiento de pecho en la pared (1×30 s por lado)

### `Paula_9.json` · Mes 3, rutina C: rondas de competencia
Semanas 9 a 12. Trabajo de 45 segundos con 15 de descanso: el ritmo de un combate exigente. Descanso entre series: 15 s.

- marcha en el lugar (1×120 s)
- rodillas arriba (6×45 s)
- entradas de judo en sombra (6×45 s)
- sentadillas rápidas a la silla (4×40 s)
- escalador con las manos en la silla (4×40 s)
- golpes al aire (4×45 s)
- desplazamiento lateral (4×45 s)
- equilibrio con rodilla arriba (2×45 s por lado)
- respiración para volver a la calma (1×90 s)

> Es un plan general de entrenamiento: conviene que lo revisen su entrenador de judo y su médico, y que la parte de alimentación la acompañe una nutricionista.
