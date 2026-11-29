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

## 5. Revisar antes de reentrenar: sesión `A-removed-tapado-02`

Al mirar los recortes (28-nov-2026), en los eventos `o4` a `o9` los frames 2 y 3 no muestran la cama vacía: algo plano e impreso (se ven un
código QR y el dibujo de un carro) está pegado a la cámara tapando la zona. El último recorte de esos eventos sí muestra la cama sin la
mochila. En `o1` los dos recortes guardados salen casi en blanco, así que con las fotos no se puede confirmar qué pasó.

En esos frames los CSV dicen que la zona está **visible y muy cambiada** (en el frame 2, `x2_visible` = 1,0 y `x1_changed` entre 0,49 y 0,99;
`covered_frames` solo cuenta personas). La etiqueta del evento es `removed`, así que el modelo puede estar aprendiendo «cambio enorme =
retiro» a partir de un objeto que tapa la cámara, y en un caso así daría una falsa alarma. No se ha medido cuánto influye. Una forma de
medirlo: copiar los CSV a otra carpeta, quitar allí esos eventos de `events.csv` y `samples.csv`, entrenar con `--data` y `--out` apuntando a
carpetas aparte y comparar. No edites el dataset original.
