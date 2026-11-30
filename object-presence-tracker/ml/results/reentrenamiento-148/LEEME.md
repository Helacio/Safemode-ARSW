# Modelo reentrenado con 148 eventos

Modelo de verificación de retiro entrenado con los **148 eventos válidos** del dataset (escenas A, B y V):
**46 `removed` + 102 `still`**.

- **Algoritmo:** SVM lineal de 5 parámetros, exportado como `logistic`.
- **Señales:** `x1_changed`, `x2_visible`, `x3_changed_soft`, `x4_mean_abs_diff`.
- **Etiquetado de frames:** `visible` (en retiros no entrena con frames de zona tapada).
- **Umbral:** `0.5939`.
- **Validación:** cruzada agrupada por sesión, 5 pliegues, 19 sesiones.

## Resultados (validación cruzada)

| | Modelo | Regla actual |
|---|---:|---:|
| Recall | 46/46 (IC95 0,92–1,00) | 46/46 |
| Falsos retiros | **4/102 = 3,9 %** (IC95 1,5–9,7 %) | 68/102 = 66,7 % |
| Precisión | 0,92 | — |
| F1 | **0,958** | 0,575 |
| AUC (evento) | **0,989** | — |
| Latencia mediana | 2 frames | 3 frames |

> El recall 46/46 está garantizado por cómo se elige el umbral (se conservan los 46 retiros).
> La métrica que importa para comparar es la tasa de falsos retiros.

## Cómo probarlo en sombra (sin recompilar)

Desde la raíz del repo:

```powershell
$env:SAFEMODE_REMOVAL_MODEL      = "shadow"
$env:SAFEMODE_REMOVAL_MODEL_FILE = "object-presence-tracker/ml/results/reentrenamiento-148/model.json"

mvn -pl object-presence-tracker exec:java "-Dexec.mainClass=com.safemode.presence.ObjectPresenceTrackerTest" "-Dexec.args=120"
```

El modelo se calcula y se muestra por consola/visor, pero **decide la regla**. No cambia ninguna alerta.

## Importante

- Este modelo **no reemplaza** al oficial. El oficial sigue en
  `object-presence-tracker/src/main/resources/removal-model/model.json` (pocket, umbral 0,5258).
- **No hay prueba en escena nueva:** la escena reservada `C` tiene 0 eventos. La validación es
  cruzada y agrupada por sesión; sirve como estimación, no como prueba final.
- Faltan tipos de `still`: `still_luz` (1), `still_pasa` (0) y `still_objeto_delante` (0).
- El `model.json` fue validado y coincide con el modelo entrenado (diferencia 0,0).
