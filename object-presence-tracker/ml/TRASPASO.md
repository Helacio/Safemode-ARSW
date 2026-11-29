# Cómo continuar el entrenamiento

Guía para seguir entrenando el modelo «¿sigue ahí o fue retirado?» desde otro computador. El detalle del modelo está en
[`README.md`](README.md) y la captura de datos en [`GUIA_CAPTURA.md`](GUIA_CAPTURA.md). Los comandos son de PowerShell, desde la raíz del
repo, en la rama `heverpersistencia`.

## 1. Qué viene en el repo y qué no

| Cosa | Dónde | ¿En git? |
|---|---|---|
| Dataset: `samples.csv`, `events.csv`, `discarded.csv` | `object-presence-tracker/data/removal-dataset/` | Sí |
| Código de entrenamiento y sus pruebas | `object-presence-tracker/ml/` | Sí |
| Modelo actual, métricas y figuras | `ml/results/` y `src/main/resources/removal-model/model.json` | Sí |
| Recortes del dataset (`crops/`, 190 fotos) | se entregan por privado | **No**: algunos muestran partes de una persona y el repo es público |
| `yolov8m.onnx` y `yolov8m-pose.onnx` | se generan (sección 3) | No: pesan más de 100 MB |

**Para entrenar no hacen falta las fotos**: el modelo solo usa los números de los CSV. Los recortes sirven para revisar errores a ojo. Si te
pasan el `.zip` privado, descomprímelo en la raíz del repo: los recortes quedan en `object-presence-tracker/data/removal-dataset/crops/` y
los registros de las corridas en vivo en `object-presence-tracker/data/` (git ignora ambos; no uses `git add -f` ni los reenvíes).

## 2. Reentrenar (solo necesita Python)

```powershell
python -m venv $env:TEMP\removal-env      # ruta corta: con una ruta larga pip falla en Windows
$py = "$env:TEMP\removal-env\Scripts\python.exe"
& $py -m pip install -r object-presence-tracker/ml/requirements.txt

& $py object-presence-tracker/ml/load_dataset.py
# Primera vez: entrena en una carpeta aparte, para no pisar ml/results
& $py object-presence-tracker/ml/train_removal.py --reserved V --recall-target 0.98 --out $env:TEMP\prueba-entrenamiento
```

Con los datos tal como están (28-nov-2026) debe salir: 41 eventos válidos (escena `A`: 23 `removed` y 16 `still`; escena `V`: 1 y 1), 23 de 23
retiros, 1 de 16 falsos retiros y un `model.json` con umbral 0,5258, con los mismos pesos que el del repo. Quita `--out` cuando quieras
reemplazar los resultados oficiales, y después:

```powershell
& $py object-presence-tracker/ml/export_model.py export
mvn -pl object-presence-tracker -am test      # comprueba que Java calcula lo mismo que Python
```

## 3. Capturar más datos (necesita cámara, JDK 17 o superior y Maven)

Los datos actuales se capturaron con **`yolov8m`**. Sin ese archivo el tracker usa `yolov8s` (el del repo) y el detector se comporta distinto,
así que conviene no mezclar. Para generar los dos modelos:

```powershell
python -m venv $env:TEMP\yolo-env
$yolo = "$env:TEMP\yolo-env\Scripts"
& $yolo\python.exe -m pip install torch torchvision --index-url https://download.pytorch.org/whl/cpu
& $yolo\python.exe -m pip install ultralytics onnx onnxslim onnxruntime
New-Item -ItemType Directory -Force object-presence-tracker\data\models | Out-Null
Push-Location object-presence-tracker\data\models
& $yolo\yolo.exe export model=yolov8m.pt format=onnx imgsz=640
& $yolo\yolo.exe export model=yolov8m-pose.pt format=onnx imgsz=640
Pop-Location
```

Luego sigue [`GUIA_CAPTURA.md`](GUIA_CAPTURA.md) (cambia la ruta `C:\Users\Home\...` por la de tu repo). Tres cosas más:

- Lo que captures **se agrega a los mismos CSV** y git los mostrará modificados: súbelos con un commit. Que capture una sola persona a la vez,
  o avísense antes, para no tener conflictos en los CSV.
- Antes de capturar en tu casa (otro lugar y otra luz), decidan para qué es. **`C` = prueba final** (recomendado: todavía no existe una prueba
  en una escena nueva) o **`B` = entrenamiento**.
- Si es `C`: no mires sus señales ni reentrenes antes de probarla. Corre **una sola vez**
  `train_removal.py --final --reserved C`, que usa el `model.json` actual sin reentrenar.

**`--reserved` aparta una sola escena.** Mientras solo existan `A` y `V`, usa `--reserved V`. Cuando exista `C`, usa `--reserved C`; en ese
caso los 2 eventos de `V` (mismo lugar que `A`) entran al entrenamiento y `V` ya no puede contarse como prueba. No cambies
`--recall-target 0.98`: se fijó antes de ver cualquier escena de prueba.

## 4. Qué falta

- Más eventos `still` que no sean de una persona delante: `still_detector`, `still_pasa`, `still_luz` y `still_mano_brazo`.
- Retiros con la zona tapada 3 frames o más desde el principio: hoy no hay ninguno.
- La prueba en una escena que el modelo nunca vio (`C`).
- Modo recomendado mientras tanto: `shadow`. Las limitaciones completas están en
  [`docs/hito3/resumen_para_informe.md`](../../docs/hito3/resumen_para_informe.md).

## 5. Antes de citar las cifras: qué tan firmes son (medido el 28-nov-2026)

**Qué se ve en los recortes de la sesión `A-removed-tapado-02`.** En los eventos `o4` a `o9`, los frames 2 y 3 no muestran la cama vacía: hay
un objeto delante de la cámara (una caja impresa con un código QR y un carro; en `o9`, algo que parece plástico). El último recorte sí
muestra la cama sin la mochila. En `o1` los dos recortes guardados salen casi en blanco: con las fotos no se puede confirmar qué pasó. En esos
frames los CSV marcan la zona como visible y cambiada, porque solo se descuenta lo que tapa una persona.

**Comparación** sobre copias de los CSV (el dataset original no se modificó). Falsos retiros sobre los mismos 16 eventos `still`, validación
cruzada, 30 semillas con el mismo modelo y las mismas 4 señales (la fila «solo sin `o1`» se agregó después de ver la tercera):

| Datos | *pocket* (el elegido) | Regresión logística |
|---|---|---|
| Todos | 1 en 23 semillas, 3 en 5, 4 en 2 | 4 |
| Sin `o4`–`o9` | 1 en 28, 4 en 2 | 4 |
| Sin `o1` ni `o4`–`o9` | 4 en 13, 5 en 13, 6 en 4 | 4 |
| Solo sin `o1` | 4 en 28, 5 en 2 | no se midió |

La regla actual da 10 de 16. En las tres primeras filas, los dos modelos detectaron con todas las semillas los 16 retiros que esas tres
variantes comparten.

- **`o4`–`o9` no explican el resultado.** Sin ellos, con la semilla oficial, queda el mismo único falso retiro (`A-still-persona-01` `o8`) y la
  misma latencia mediana (2 frames). El umbral sube de 0,5258 a 0,6158, pero quitar 6 retiros al azar también lo deja así de alto o más en 58
  de 200 intentos. El modelo entrenado sin ellos los detecta a los seis, también en su último frame, con la cama vacía (p entre 0,67 y 0,95).
- **El objeto delante sigue siendo un punto débil, pero no por esos datos.** El modelo que nunca los vio les da en el frame 2 una p de 0,94 a
  0,999, más alta que la del modelo actual (0,79 a 0,96). Las 4 señales miden cuánto cambió la zona, no qué hay en ella. Es de esperar una
  falsa alarma si algo que no es una persona tapa una mochila que sigue ahí, aunque ese caso no se ha capturado y no está probado. Conviene
  capturarlo como `still` (por ejemplo, escenario `still_objeto_delante`); quizá haga falta además otra señal.
- **El «1 de 16» depende de `o1`.** Al quitar solo ese evento, el *pocket* pasa a 4 de 16 en 28 de 30 semillas (5 en las otras 2). Quitando los
  23 retiros de uno en uno, es el único que sube la mediana a 4 o más (con 16 de ellos se queda en 1 y con los otros 6, entre 1,5 y 2,5). La
  regresión logística, que no depende de la semilla, da 4 de 16 en las tres variantes en que se midió.

**Qué se puede afirmar:** en estas pruebas el modelo tuvo menos falsos retiros que la regla en todas las variantes (como mucho 6 contra 10).
**Qué no:** que «1 de 16» sea una cifra firme. Si se cita, hay que decir que sin un evento que no se puede verificar sube a 4 de 16. Sigue
siendo validación cruzada en una sola escena, con el umbral elegido sobre esos mismos datos. El dataset y el modelo del repo no se cambiaron;
si se quita o no algún evento está por decidir.
