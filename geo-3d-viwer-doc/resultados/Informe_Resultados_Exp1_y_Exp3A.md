# 📊 Informe de Resultados Experimentales (Experimentos 1 y 3A)

Resultados cuantitativos reales obtenidos directamente sobre los datos satelitales de **Huaraz, Áncash, Perú** (`B04.tif`, `B08.tif`, `DEM.tif`) y el ejecutable nativo `GeoProcessingModule` (C++17 / OpenCV).

---

## Experimento 1: Precisión Numérica y Fidelidad de Datos (C++ ↔ Godot)

### 1.1. Comparación de Cuantización Topográfica: DEM 8 bits vs. DEM 16 bits

| Escenario Topográfico | Desnivel Total | Formato | Paso Vertical (m/nivel) | MAE (m) | RMSE (m) | Error Máximo (m) | PSNR (dB) | Factor de Mejora (MAE) |
|---|---|---|---|---|---|---|---|---|
| **Huaraz Real (DEM.tif)** | 535.63 m (`3034.4`–`3570.0` m) | 8-bit (`CV_8UC1`) | `2.1005 m` | `0.5242 m` | `0.6061 m` | `1.0502 m` | `58.93 dB` | Línea base |
| **Huaraz Real (DEM.tif)** | 535.63 m (`3034.4`–`3570.0` m) | **16-bit (`CV_16UC1`)** | **`0.00817 m`** | **`0.00207 m`** | **`0.00238 m`** | **`0.00413 m`** | **`107.03 dB`** | **`253.8× menos error`** |
| **Cordillera Sintética** | 2992.56 m (`7.4`–`3000.0` m) | 8-bit (`CV_8UC1`) | `11.7355 m` | `2.9366 m` | `3.3890 m` | `5.8676 m` | `58.92 dB` | Línea base |
| **Cordillera Sintética** | 2992.56 m (`7.4`–`3000.0` m) | **16-bit (`CV_16UC1`)** | **`0.04566 m`** | **`0.01145 m`** | **`0.01321 m`** | **`0.02298 m`** | **`107.10 dB`** | **`256.6× menos error`** |

![Comparación DEM 8-bit vs 16-bit](./exp1_dem_8bit_vs_16bit.png)

### 1.2. Fidelidad Radiométrica del NDVI (C++ `float32` vs. Reconstrucción en Godot)

- **Rango real en Huaraz:** `-0.714` a `+0.867` (Media: `0.237`, Desv. Est.: `0.139`).
- **Error Medio Absoluto (MAE) C++ ↔ Godot:** **`0.00191`** unidades de NDVI.
- **RMSE:** **`0.00225`** | **Error Máximo:** **`0.00392`** | **PSNR:** **`58.97 dB`**.
- **Concordancia de Clasificación Ecológica (4 biomas):** **`97.08%`**.

| Categoría Ecológica (NDVI) | Píxeles (281×168) | Porcentaje del Área (%) |
|---|---|---|
| Cuerpo de Agua / Sombra (< 0.0) | 1,119 | **2.37%** |
| Suelo Expuesto / Roca (0.0 a 0.2) | 19,875 | **42.10%** |
| Vegetación Escasa / Pastizal (0.2 a 0.5) | 23,918 | **50.67%** |
| Vegetación Densa / Bosque (>= 0.5) | 2,296 | **4.86%** |

![Distribución NDVI en Huaraz](./exp1_ndvi_distribucion_huaraz.png)

---

## Experimento 3A: Escalabilidad y Eficiencia del Backend (C++17 / OpenCV vs. Python)

Promedio de **5 corridas consecutivas** (+ 1 corrida de calentamiento) midiendo el pipeline completo de extremo a extremo (lectura de `B04.tif`, `B08.tif`, `DEM.tif` → cálculo NDVI + cuantización DEM 16-bit → escritura de PNGs):

| Resolución | Megapíxeles | C++17 / OpenCV (ms) | Python NumPy+PIL (ms) | Aceleración (*Speedup*) | Rendimiento C++ (MP/s) | Memoria C++ (MB RSS) | Memoria Python (MB RSS) |
|---|---|---|---|---|---|---|---|
| **281x168 (Real)** | 0.05 MP | **53.71 ± 1.32** | 179.66 ± 8.85 | **3.35×** | 0.88 MP/s | **52.9 MB** | 36.2 MB |
| **512x512** | 0.26 MP | **66.90 ± 2.09** | 264.05 ± 6.81 | **3.95×** | 3.92 MP/s | **55.5 MB** | 42.6 MB |
| **1024x1024** | 1.05 MP | **119.78 ± 1.49** | 499.28 ± 22.55 | **4.17×** | 8.75 MP/s | **75.0 MB** | 64.9 MB |
| **2048x2048** | 4.19 MP | **322.18 ± 8.26** | 1161.69 ± 7.80 | **3.61×** | 13.02 MP/s | **153.1 MB** | 155.0 MB |
| **4096x4096** | 16.78 MP | **1176.05 ± 18.50** | 3384.61 ± 12.55 | **2.88×** | 14.27 MP/s | **465.1 MB** | 499.0 MB |

![Escalabilidad C++17 vs Python](./exp3a_escalabilidad_cpp_vs_python.png)
