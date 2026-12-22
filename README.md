# Geo 3D Processing & Visualization Suite

Suite de procesamiento geoespacial y visualización tridimensional en tiempo real compuesta por dos módulos acoplados: un motor de procesamiento de rásteres satelitales en **C++17 / OpenCV** (`geo-3d-viewer-c`) y un cliente interactivo de renderizado y telemetría 3D en **Godot Engine 4** (`geo-3d-viewer`).

---

## 🏗️ Arquitectura General y Flujo de Datos

El proyecto implementa un pipeline desacoplado de dos etapas (Backend de Procesamiento $\rightarrow$ Frontend de Renderizado 3D) conectado mediante texturas ráster de alta precisión:

```mermaid
flowchart LR
    subgraph Input["1. Datos Satelitales (GeoTIFF)"]
        B04["B04.tif (Banda Roja)"]
        B08["B08.tif (Banda NIR)"]
        DEM["DEM.tif (Elevación)"]
    end

    subgraph CPP["2. Backend C++ (geo-3d-viewer-c)"]
        NDVI_CALC["Cálculo y Normalización NDVI\n[-1.0, 1.0] -> 8-bit [0, 255]"]
        DEM_CALC["Cuantización DEM\n32-bit Float -> 16-bit [0, 65535]"]
        SYNTH["Generador Sintético\n(Fallback Gaussiano / Ruido)"]
    end

    subgraph Assets["3. Texturas Puente (PNG)"]
        NDVI_PNG["ndvi_data.png (CV_8UC1)"]
        HM_PNG["heightmap_16bit.png (CV_16UC1)"]
    end

    subgraph Godot["4. Frontend 3D (geo-3d-viewer)"]
        SHADER["Shader Espacial GPU\n(Vertex Displacement + PBR + Colormap)"]
        RAY["Inspector Raycasting 3D\n(Raymarching 3D + Elevación + NDVI + HUD)"]
        CAM["Cámara Orbital Esférica"]
    end

    B04 & B08 --> NDVI_CALC
    DEM --> DEM_CALC
    SYNTH -.->|Si faltan TIFFs| NDVI_CALC & DEM_CALC
    NDVI_CALC --> NDVI_PNG
    DEM_CALC --> HM_PNG
    NDVI_PNG & HM_PNG --> SHADER
    NDVI_PNG & HM_PNG --> RAY
```

### ¿Cómo se comunican ambas aplicaciones?

1. **Codificación en C++ (`geo-3d-viewer-c`)**:
   - **Elevación (DEM)**: Lee `DEM.tif` sin pérdida (`cv::IMREAD_UNCHANGED`), detecta el rango mínimo y máximo de altitud y lo normaliza al espectro completo de 16 bits sin signo (`[0, 65535]`) en `heightmap_16bit.png`, evitando el efecto de escalonamiento (*banding*) en pendientes suaves.
   - **Vegetación (NDVI)**: Calcula el Índice de Vegetación de Diferencia Normalizada a partir de las bandas Roja (`B04.tif`) e Infrarrojo Cercano (`B08.tif`):
     $$\text{NDVI} = \frac{\text{NIR} - \text{RED}}{\text{NIR} + \text{RED} + 10^{-6}}$$
     Posteriormente aplica la transformación lineal $\text{Pixel}_{8\text{bit}} = (\text{NDVI} + 1.0) \times 127.5$ para empaquetar el rango $[-1.0, 1.0]$ en `ndvi_data.png` (`[0, 255]`).

2. **Decodificación y Renderizado en Godot (`geo-3d-viewer`)**:
   - **GPU (`main_3d.gdshader`)**: Desplaza los vértices verticalmente según `heightmap_16bit.png`, reconstruye las normales analíticamente por diferencias centrales (conmutable en vivo), aplica la rampa espectral sobre `ndvi_data.png` y ajusta la rugosidad superficial PBR (`0.80` seco / `0.28` húmedo).
   - **CPU / Inspección 3D (`TerrainInspector.gd`)**: Al hacer clic izquierdo sobre el terreno, resuelve la intersección exacta contra el relieve desplazado mediante **Raymarching (128 pasos) + búsqueda binaria (10 iteraciones) + interpolación bilineal** sobre `heightmap_16bit.png` (eliminando el error de paralaje oblicuo del colisionador plano `Y = 0`), lee ambas texturas sin compresión VRAM desde disco, interpola la altitud real (`3,034.40–3,570.04 m s. n. m.`) e invierte la transformación lineal para recuperar el NDVI original:
     $$\text{NDVI}_{\text{real}} = (\text{Pixel}_R \times 2.0) - 1.0$$

---

## 📂 Estructura del Repositorio

```text
.
├── README.md                        # Documentación general de la suite
├── geo-3d-viewer-c/                 # [Backend] Procesador geoespacial en C++17 y OpenCV
│   ├── CMakeLists.txt               # Configuración de compilación (libgeo_core + ejecutable)
│   ├── include/geo/                 # Cabeceras: types.hpp, dem.hpp, ndvi.hpp, synthetic.hpp
│   ├── src/                         # Implementación: main.cpp, dem.cpp, ndvi.cpp, synthetic.cpp
│   └── data/
│       ├── input/                   # Rásteres satelitales de entrada (B04.tif, B08.tif, DEM.tif)
│       └── output/                  # Texturas generadas (heightmap_16bit.png, ndvi_data.png)
└── geo-3d-viewer/                   # [Frontend] Visualizador interactivo 3D en Godot 4.6
    ├── project.godot                # Configuración del proyecto (GL Compatibility, Jolt Physics)
    ├── main_3d.scn                  # Escena 3D principal (Malla, Colisionador, Iluminación y UI)
    ├── main_3d.gdshader             # Shader de desplazamiento de terreno y colormap NDVI
    ├── TerrainInspector.gd          # Raycasting 3D, muestreo UV y clasificación de biomas
    ├── camera_3d.gd                 # Controlador de cámara orbital en coordenadas esféricas
    ├── heightmap_16bit.png          # Textura DEM de 16 bits importada desde el módulo C++
    └── ndvi_data.png                # Textura NDVI de 8 bits importada desde el módulo C++
└── geo-3d-viwer-doc/                # [Documentación y Resultados Experimentales]
    ├── Informe_Final_GeoComputacion_3D.docx       # Informe final académico (APA 7, 8 figuras)
    ├── Presentacion_Final_GeoComputacion_3D.pptx  # Presentación final de defensa (15 slides)
    └── resultados/                  # CSVs, JSONs, capturas reales y gráficas (300 DPI)
```

---

## ⚙️ Requisitos del Sistema

### Módulo C++ (`geo-3d-viewer-c`)
- **Compilador C++17**: GCC $\ge$ 9 o Clang $\ge$ 10
- **CMake**: $\ge$ 3.16
- **OpenCV**: 4.x (`core`, `imgproc`, `imgcodecs`)

```bash
# Instalación de dependencias en Ubuntu / Debian
sudo apt update && sudo apt install -y build-essential cmake libopencv-dev
```

### Visualizador 3D (`geo-3d-viewer`)
- **Godot Engine**: 4.x (configurado para Godot 4.6 con motor de física **Jolt Physics** y renderizador **GL Compatibility**).

---

## 🚀 Guía de Uso Completo (End-to-End)

### Paso 1: Compilar y ejecutar el procesador en C++

```bash
cd geo-3d-viewer-c

# Configurar y compilar en modo Release
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j$(nproc)

# Ejecutar el procesamiento (usa data/input/ y escribe en data/output/)
./build/bin/GeoProcessingModule
```

> **Nota sobre datos de entrada:** Si no existen los archivos `B04.tif`, `B08.tif` o `DEM.tif` en `data/input/`, el programa genera automáticamente un modelo de elevación gaussiano y bandas multiespectrales sintéticas para que puedas probar el flujo completo sin datos externos. También puedes exportar directamente hacia la carpeta de Godot usando `-o`:
> ```bash
> ./build/bin/GeoProcessingModule -i data/input -o ../geo-3d-viewer
> ```

### Paso 2: Actualizar las texturas en el proyecto Godot (si no usaste `-o ../geo-3d-viewer`)

```bash
cp data/output/heightmap_16bit.png ../geo-3d-viewer/
cp data/output/ndvi_data.png ../geo-3d-viewer/
```

### Paso 3: Ejecutar el visualizador 3D en Godot

1. Abre **Godot Engine 4**.
2. Importa el archivo `geo-3d-viewer/project.godot` o ejecútalo desde la terminal:
   ```bash
   godot --path ./geo-3d-viewer
   ```
3. Presiona **F5** para iniciar la escena principal (`main_3d.scn`).

---

## 🎮 Controles e Interpretación en el Visor 3D

### Controles de Cámara, Inspección y Pruebas Experimentales

| Entrada | Acción | Descripción |
|---|---|---|
| `Clic Derecho + Arrastrar` | Orbitar cámara | Rota la cámara alrededor del centro del terreno (ángulos azimutal y polar, acotado `-85°` a `-5°`). |
| `Rueda del Ratón (Scroll)` | Zoom In / Out | Acerca o aleja la cámara en el rango de `10` a `250` unidades. |
| `Clic Izquierdo` | Inspeccionar punto | Ejecuta Raycasting 3D y actualiza en el HUD las coordenadas UV, la altitud real (`m s. n. m.`), el NDVI, el bioma y la latencia (`ms`). |
| `Tecla 1` | Cielo Despejado | Luz solar direccional intensa (`1.60`), cielo azul claro, sin niebla ni lluvia y terreno seco (`ROUGHNESS = 0.80`). |
| `Tecla 2` | Cielo Nublado / Lluvioso | Luz difusa (`0.35`), cielo tormentoso, niebla exponencial, suelo húmedo (`ROUGHNESS = 0.28`) y `1,800` partículas de lluvia (`CPUParticles3D`). |
| `Tecla 3` | Alternar Normales PBR | Activa o desactiva en vivo la reconstrucción de normales por diferencias finitas (`ON`) frente a normal plana `(0, 1, 0)` (`OFF`). |
| `Tecla 4` | Densidad de Malla | Cicla las subdivisiones del `PlaneMesh`: `64×64` (`8,450` tris), `128×128` (`33,282` tris), `256×256` (`132,098` tris) y `512×512` (`526,338` tris). |
| `Tecla 5` | Modo de Raycasting | Alterna entre **3D Exacto** (Raymarching + búsqueda binaria + bilineal sobre el relieve) y **Plano `Y = 0`** (colisionador base). |
| `Tecla B` | Benchmark Automático (3 s) | Registra FPS promedio, `1% Low` FPS, Frame Time (`ms`), RAM estática (`MB`) y latencia de Raycast en `geo-3d-viwer-doc/resultados/exp2_godot_benchmark.csv`. |

### Clasificación Biogeográfica del Inspector (`TerrainInspector.gd`)

Al inspeccionar cualquier punto del terreno, el HUD reporta las coordenadas UV, la elevación real en metros sobre el nivel del mar (y escala 3D) y el índice NDVI clasificado en cuatro umbrales:

| Rango NDVI Reconstruido | Clasificación en HUD | Representación en Shader |
|---|---|---|
| `< 0.0` | Cuerpo de Agua / Sombra | Azul profundo a tonos rojizos |
| `0.0` a `0.2` | Suelo Expuesto / Roca | Rojizo / Terracota |
| `0.2` a `0.5` | Vegetación Escasa / Pastizal | Transición a Amarillo |
| `>= 0.5` | Vegetación Densa / Bosque | Verde intenso |

---

## 📊 Resumen de Resultados Experimentales (Caso Real: Huaraz, Perú)

Evaluación realizada sobre la microcuenca andina de **Huaraz, Áncash** (`Lat. -9.546° S, Lon. -77.549° O`, desnivel `3,034.40–3,570.04 m s. n. m.`):

- **Exp. 1A (DEM 8-bit vs. 16-bit):** La cuantización a 16 bits (`CV_16UC1`) redujo el MAE vertical en **`253.8×`** en Huaraz (`0.00207 m` vs. `0.5242 m`, PSNR `107.03 dB` vs. `58.93 dB`) y en **`256.6×`** en relieve andino de `3,000 m`.
- **Exp. 1B (Fidelidad Radiométrica NDVI):** Reconstrucción C++ $\leftrightarrow$ Godot con `MAE = 0.00191`, error máximo `0.00392` y **`97.08%`** de concordancia ecológica (`50.67%` pastizal, `42.10%` suelo/roca, `4.86%` bosque, `2.37%` agua/sombra).
- **Exp. 2A (Rendimiento GPU y Clima en Godot 4.6):** **`60.00 FPS`** sostenidos (`1% Low = 60.00 FPS`, `16.67 ms/frame`) al escalar `62.3×` la malla (de `8,450` a `526,338` triángulos) y bajo clima lluvioso con `1,800` partículas y niebla exponencial (`~87.2 MB` RAM, latencia Raycast `0.048 ms`).
- **Exp. 2B (Validación del Raycasting — `2,000` rayos):** En el ángulo por defecto (`-35°`), el colisionador plano `Y = 0` produce `41.25 m` de error medio de altura por paralaje oblicuo (`140.51 m` a `-15°`); la intersección 3D exacta sobre el relieve reduce el error a **`0.0015 m` (`1.5 mm`, mejora de `27,500×`)** y lleva el error inducido en NDVI de `0.107` a `0.00001`.
- **Exp. 3A (Escalabilidad C++17 / OpenCV vs. Python NumPy+PIL):** El backend nativo fue **`2.88×` a `4.17×` más rápido** desde `281×168` (`53.7 ms`) hasta `4096×4096` (`16.78 MP` en `1.18 s` vs. `3.38 s`), con menor consumo de memoria RAM en alta resolución (`465.1 MB` vs. `499.0 MB`).

---

## 📚 Documentación Específica por Módulo

Para detalles internos de implementación, banderas CLI o fragmentos de shaders, consulta los README individuales de cada subproyecto:
- [Documentación del Backend C++ (`geo-3d-viewer-c/README.md`)](./geo-3d-viewer-c/README.md)
- [Documentación del Visualizador Godot (`geo-3d-viewer/README.md`)](./geo-3d-viewer/README.md)

