# Guion para grabar el video del Hito 3 (para leer en voz alta)

Objetivo: **9 a 9:30 minutos** (el límite es 10). Frases cortas para decirlas en voz alta; cámbialas con tus palabras si algo no te sale natural. Las cifras vienen de
[`resumen_para_informe.md`](resumen_para_informe.md): si cambias un dato allá, cámbialo aquí. **La demo se hace desde el panel** (versión del 26-nov-2026).

Marcas: **[PANTALLA]** qué se ve · **[HACER]** qué haces tú · **[DECIR]** texto para leer. Entre `[…]` dentro del texto va lo que tienes que leer de la pantalla en ese momento.

## Antes de grabar

- [ ] Panel encendido sin Docker: `powershell -ExecutionPolicy Bypass -File docs\hito3\abrir-panel.ps1`, abrir `http://localhost:8080` e iniciar sesión.
- [ ] Cierra Teams y las notificaciones. Marca como revisadas las alertas viejas.
- [ ] Cámara (sin minimizar), panel y ventana «modelo en modo sombra» a la vista, con las líneas del modelo completas y legibles.
- [ ] **Lee el guion desde el celular o impreso**: se graba toda la pantalla.
- [ ] Ten abiertos `resumen_para_informe.md` (tabla **7b**), `object-presence-tracker/ml/results/confusion.png` y `umbral.png`.
- [ ] Haz una prueba de la demo antes de la toma definitiva. **Iniciar vigilancia borra las fotos y eventos de la corrida anterior.**
- [ ] Plan B si el panel o la ventana compartida fallan: `grabar-demo.ps1 delante` y `grabar-demo.ps1 retiro` (captura la mitad izquierda de la pantalla). Último recurso: mostrar
      `object-presence-tracker/data/shadow-still-corrida1-reconstruido.log` diciendo que es una corrida anterior.

## Cómo grabar: por clips

`Win`+`Shift`+`R`, pantalla completa y micrófono encendido. Une los clips con Clipchamp (Microsoft Store o web) u otro editor y recorta las esperas, dejando visibles las
líneas del modelo.

| Clip | Qué |
|---|---|
| A | Segmentos 1–3: resumen y gráficas |
| B | Segmentos 4 y 5: demo desde el panel |
| C | Segmentos 6–8: resultados, límites y cierre |

## Guion

### 1. Introducción · 0:00–0:40

**[PANTALLA]** El panel de Safemode o una diapositiva con el título.

**[DECIR]**
«Hola, soy Hever Barrera. Este es el video del Hito 3. Trabajé en Safemode, un sistema que detecta mochilas y maletas dejadas sin vigilancia y avisa cuando alguien se las
lleva. Voy a mostrarles una pieza concreta: cómo decide el sistema si la mochila sigue en su lugar o se la llevaron, cuando la cámara deja de verla. Les cuento el problema,
lo que construí, lo pruebo en vivo y les digo hasta dónde llega.»

### 2. El problema · 0:40–1:50

**[PANTALLA]** `resumen_para_informe.md`, tabla de la sección **7b** (el evento `o8`).

**[DECIR]**
«El detector de objetos, YOLO, a veces deja de ver la mochila. Puede ser que alguien se la llevó, que una persona se paró delante y la tapa, o que el detector falló un
momento. El sistema tiene que decidir entre ‘sigue ahí’ y ‘fue retirada’.

Hasta ahora lo decidía una regla fija. Compara cómo se ve la zona ahora con cómo se veía cuando la mochila estaba quieta. Y tiene una excepción: si una persona tapa casi
toda la zona, no se puede comparar, y la regla da la mochila por retirada, porque quien se lleva algo suele taparlo.

Aquí hay un evento real. La mochila no se movió. Durante tres cuadros una persona la tapa: la parte visible de la zona es cero, no hay nada que medir, y al tercer cuadro la
regla da el retiro. Es una falsa alarma. En mis datos, la regla dio falsa alarma en 10 de los 16 eventos en los que no había que alertar, y en 9 de esos 10 pasó
esto.»

### 3. Qué hice · 1:50–3:10

**[PANTALLA]** `confusion.png`.

**[DECIR]**
«Mi idea fue cambiar esa regla por un modelo pequeño que aprende de datos reales. Primero tuve que construir los datos. Grabé con la cámara de mi laptop, y el sistema anotó,
en cada cuadro en que no veía la mochila, cuatro números de la zona: cuánto cambió, cuánto se alcanza a ver, el cambio con un umbral más suave y la diferencia media de
brillo.

Cada bloque de captura tiene una etiqueta: ‘se la llevan’ o ‘no se mueve’. Así salieron 39 eventos: 23 retiros y 16 en los que la mochila seguía ahí. Ningún dato es
sintético. Probé perceptrón, regresión logística, SVM y una red pequeña, con validación cruzada por sesión, para que nunca haya cuadros de la misma captura en
entrenamiento y en prueba.

Ganó uno de los más simples: un perceptrón pocket, con cuatro pesos y un sesgo. En la consola van a ver que dice ‘regresión logística’: es porque lo exporto a Java en ese
formato, que hace la misma cuenta, una suma ponderada y una sigmoide. Por eso la p que se muestra es una puntuación entre 0 y 1, no una probabilidad calibrada. El modelo no
usa caras ni identidades, solo números de la zona del objeto.»

### 4. Demo 1: tapar la mochila · 3:10–5:20

**[PANTALLA]** Cámara, panel y ventana del modelo.

**[HACER]** **Iniciar vigilancia** (dos clics) y **Compartir ventana de la cámara**. Espera `SHADOW` y `Duracion de captura`. Deja la mochila hasta `marcado EN REPOSO`.
Ponte **delante, más cerca de la cámara que la mochila**, tápala por completo de 3 a 6 s y vete **sin tocarla**. Si quieres repetir, espera otro `EN REPOSO`.

**[DECIR]**
«Ahora lo pruebo en vivo desde la consola de Safemode. Inicio la vigilancia y comparto la ventana de la cámara. El modelo está en modo sombra: las alertas del panel las sigue
decidiendo la regla, y en esta otra ventana se ve qué habría decidido el modelo. Así no cambia ninguna alerta.

Aquí dice SHADOW: el modelo cargó. Dejo la mochila y espero a que quede ‘en reposo’. Ahora me paro delante y la tapo, sin tocarla.

[Solo si sale la línea morada] Miren esta línea. El modelo dice p igual a [lee el valor] y espera; el umbral es 0,526. La regla dice REMOVE: dio la mochila por retirada.
Es la falsa alarma de la que hablaba, y el modelo no cayó.»

### 5. Demo 2: un retiro de verdad · 5:20–6:20

**[HACER]** Espera otro `marcado EN REPOSO`, **levanta la mochila y sal de cuadro con ella**. Espera 10 s y pulsa **Detener vigilancia**.

**[DECIR]**
«Ahora al revés: me llevo la mochila. [Solo si sale la línea roja] El modelo dice RETIRADO a los [lee k] cuadros, con p de [lee el valor], y la regla dice [lee lo que diga].
Dejar de caer en la falsa alarma no le costó retiros: en la validación detectó los 23.»

> Si no sale ninguna línea `[MODELO]`, probablemente el retiro se decidió por desplazamiento (YOLO siguió viendo la mochila mientras se movía) y el modelo no participa.
> Repite sacándola de la vista más rápido, tapándola con el cuerpo al levantarla.

### 6. Resultados · 6:20–7:30

**[PANTALLA]** `confusion.png` y la tabla de «7c. Resultados».

**[DECIR]**
«Los resultados, con validación cruzada. La regla detecta los 23 retiros y da falso retiro en 10 de 16. El modelo detecta los 23 y se equivoca en 1 de 16. Además, la mediana
baja de tres cuadros a dos. Cada decisión tarda 0,22 milisegundos en el percentil 95; la meta era menos de cinco.

El código tiene 278 pruebas de Java y 37 de Python, y todas pasan. Java da la misma puntuación que Python en 200 casos. Y si el modelo falta o está dañado, el sistema no se
cae: avisa y sigue con la regla de siempre.»

*(Opcional, sáltalo si vas justo de tiempo.)*
«También probé señales extra y no mejoraron. Una, cuántos cuadros lleva sin verse el objeto, era un atajo: en mis capturas las mochilas que no se mueven reaparecen rápido, y
el modelo habría aprendido el guion de mis capturas en vez de mirar la zona. La descarté.»

### 7. Dónde falla y límites · 7:30–8:40

**[PANTALLA]** Tabla de `o8` (cuadro 4) y luego `umbral.png`.

**[DECIR]**
«Ahora, lo que no hay que exagerar. En la validación, el único error del modelo es este evento. En el cuadro 4 la persona ya se fue, la zona se ve y cambió 0,44, aunque la
mochila seguía ahí. El modelo lo toma como retiro.

Mientras la zona está tapada, el modelo no distingue entre ‘la mochila sigue ahí’ y ‘se la llevan detrás de alguien’: espera en los dos casos. No tengo ejemplos de retiros
tapados desde el principio.

Además, el umbral está cerca del borde: si lo subo a 0,6, el modelo deja de detectar 7 retiros de 23. Con solo 16 eventos sin retiro, el intervalo de los falsos retiros llega
al 28 por ciento. La cifra es algo optimista, porque elegí la mejor de 14 combinaciones sobre los mismos datos. Y todo es de una cámara, un lugar y una sola persona
capturando. Por eso no lo dejo decidir: recomiendo operarlo en modo sombra.»

### 8. Conclusiones y cierre · 8:40–9:20

**[PANTALLA]** El panel o una diapositiva final.

**[DECIR]**
«Tres conclusiones. Primera: la regla falla sobre todo cuando alguien tapa la mochila. Segunda: un modelo de cuatro señales la mejora, de 10 de 16 falsos retiros a 1 de 16,
sin perder retiros en la validación. Tercera: es prometedor pero no concluyente; falta probarlo en otra escena y con retiros tapados.

Como trabajo futuro, que el operador marque desde el panel si una alerta fue robo o falsa alarma, para seguir entrenando con datos reales. Gracias.»

## Cifras para decir

| Dato | Valor | Dónde sale |
|---|---|---|
| Eventos | 39 (23 retiros, 16 `still`), 5 sesiones, un lugar | resumen, «Los datos» |
| Regla | 23 de 23 retiros; falsos retiros **10 de 16**, 9 de ellos con la zona tapada | resumen, 7b y 7c |
| Modelo | 23 de 23 retiros; falsos retiros **1 de 16** (intervalo hasta 28 %) | resumen, 7c |
| Rapidez de decisión | 2 cuadros (mediana) contra 3 de la regla | resumen, 7c |
| Velocidad | 0,22 ms por decisión, p95 (meta < 5 ms) | resumen, «Qué se construyó» |
| Pruebas | 278 de Java y 37 de Python (corridas el 26-nov) | resumen, «Qué se construyó» |
| Umbral | 0,526; con 0,6 el recall baja a 16 de 23 | resumen, «Lo que NO prueban» |
| Evento `o8` | cuadro 4: `x1` = 0,44, `p` = 0,829 | resumen, 7b |

## Si algo falla mientras grabas

| Problema | Qué hacer |
|---|---|
| Sale `AVISO modelo de retiro` en vez de `SHADOW` | El modelo no cargó y el tracker sigue con la regla. Cierra el panel y vuelve a abrirlo con `abrir-panel.ps1` (compila antes de arrancar) |
| No sale `Duracion de captura` | Mira `object-presence-tracker/data/tracker.log` |
| Nunca sale `marcado EN REPOSO` | Comprueba que la ventana de la cámara esté compartida y sin minimizar; acomoda la mochila |
| Nunca sale `regla: REMOVE` al tapar | Párate más cerca de la cámara que la mochila y quédate 3–6 s |
| La línea sale con otro resultado | No leas la frase preparada: di lo que se ve |
| Al tapar tu mochila no sale alerta en el panel | Puede pasar: la regla la toma como retirada por el dueño. Muestra la línea del modelo |
| Te pasas de 10 minutos | Quita el párrafo opcional del segmento 6 y recorta esperas; no recortes la demo ni los límites |

## Antes de entregar

- [ ] Dura **10:00 o menos**, con la voz clara y las líneas del modelo legibles.
- [ ] Muestra el modelo **funcionando en vivo** (o, si no hubo remedio, una grabación anterior dicha como tal).
- [ ] Los números dichos coinciden con la tabla de arriba.
- [ ] No se ve ninguna clave en pantalla (no abras el `.env`).
- [ ] Las personas que salen en cámara saben que están en el video.
