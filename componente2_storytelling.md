# PEC 3 · Componente 2 — Visualización tipo storytelling

Visualización: `viz/index.html` (HTML + D3.js v7, datos agregados en `viz/data.js`, generados con `viz/prepare_data.R`).

## 2.1 Selección del insight y Big Idea

**¿Qué he descubierto?** La tasa de cancelación crece con la antelación de la reserva: pasa del 10 % (menos de una semana) al 67 % (9–12 meses). Además, las reservas con al menos una petición especial se cancelan la mitad, sea cual sea la antelación.

**¿Qué lo sustenta?**
- La tasa por tramos de antelación, en ambos hoteles (notebook, sección 7.1).
- El mismo patrón en el subconjunto sin depósito y de clientes internacionales, que excluye grupos y reservas Non Refund.
- La matriz antelación × peticiones especiales: con 3–6 meses, 58 % sin peticiones frente a 27 % con una.

**¿Por qué es relevante?** Más de 1 de cada 3 reservas se cancela: 44.009 reservas, unas 154.000 noches y alrededor de 16,7 M€ en tarifas reservadas. La antelación y las peticiones se conocen *en el momento de reservar*, así que permiten actuar (depósitos, recordatorios, sobreventa).

**¿A quién?** A la dirección y al equipo de revenue management de un hotel. Conocen el negocio pero no son analistas de datos.

**¿Por qué este y no otro?**
- Es el hallazgo más robusto: se mantiene en ambos hoteles y en segmentos distintos.
- Es accionable.
- El otro gran candidato, «los residentes en Portugal cancelan más», no resistió el contraste. Al ajustar por depósito, segmento, hotel y antelación, el odds ratio no baja (4,5 → 5,4). Además, los internacionales por agencia offline cancelan un 1,5 %, una cifra poco creíble. Apunta a un sesgo de registro del país, no a un comportamiento.

### Big Idea

**Formulación inicial:**
> «Cuanto antes se reserva, más se cancela: el hotel puede anticipar el riesgo de una reserva por su antelación».

**Formulación final:**
> «Más de 1 de cada 3 reservas no llega, y su riesgo se puede leer el día que entra: una reserva hecha con meses de antelación y sin ninguna petición especial se cancela más de la mitad de las veces; con una sola petición, una de cada cuatro».

**Por qué cambió:** al contrastar el patrón en el segmento sin grupos, la antelación por sí sola resultó más débil de lo esperado. El salto ocurre en el primer mes (6 % → 22 %) y luego se estabiliza en torno al 27 %. La subida extrema a largo plazo la explican los bloques de grupo y las reservas Non Refund. Hacía falta una segunda señal, las peticiones especiales, para que la historia fuera honesta y útil.

## 2.2 Objetivo, público y storyboard

**Objetivo de comunicación:** que el lector entienda que el riesgo de cancelación no es una tasa media fija, sino que depende del perfil de la reserva. También, que dos datos disponibles al reservar bastan para distinguir reservas seguras de reservas de riesgo.

**Público:** dirección y revenue management hotelero. Les interesan la ocupación y los ingresos. No dominan la estadística, así que usamos tasas en porcentaje, frases como «1 de cada X», sin modelos en pantalla y con definiciones en lenguaje llano.

| # | Sección | Pregunta que responde | Gráfico | Texto clave | Interacción |
|---|---|---|---|---|---|
| 0 | Portada | ¿Por qué debería importarme? | Cifra grande (37 %) + 4 indicadores | «Una reserva no es un huésped» | — |
| 1 | Contexto | ¿Cuánto cancela cada hotel? | Barras horizontales City vs Resort | 42 % vs 28 %. ¿Es el hotel o el tipo de reserva? | Tooltip; el filtro atenúa el hotel no seleccionado |
| 2 | Hallazgo (scrollytelling, 4 pasos) | ¿Influye la antelación? ¿Es real? | Línea de la tasa por tramo de antelación; en el paso 3 se añade el segmento sin grupos; en el paso 4, la banda de meseta | 1 de cada 10 → 2 de cada 3; el salto está en el primer mes | El scroll revela capas; tooltip con n por tramo |
| 3 | Señales | ¿Qué reduce el riesgo? | Pequeños múltiplos de barras: peticiones, repetidor, cancelaciones previas, con línea de media | «Quien pide algo, viene». Se descartan las variables con fuga de información | Filtro de hotel + tooltip |
| 4 | Mapa del riesgo | ¿Cómo se combinan las dos señales? | Mapa de calor antelación × peticiones (3 × 8) | 58 % frente a 27 % con 3–6 meses | Filtro de hotel; tooltip; celdas con n < 100 atenuadas |
| 5 | Historia descartada | ¿Y lo de Portugal? | Gráfico de pesas (dumbbell) Portugal vs internacional por canal | Por qué no se sostiene (sesgo de registro) | Tooltip |
| 6 | Conclusión | ¿Qué hago con esto? | 3 tarjetas de acción + limitaciones | El riesgo se lee el día que entra la reserva | — |

La lógica narrativa es contexto (0–1), hallazgo (2), validación y matiz (2, pasos 3–4), mecanismo complementario (3–4), contraste con la hipótesis descartada (5) y conclusión accionable (6).

## 2.3 Herramienta

Elegí **HTML + D3.js**, sin framework. Las alternativas eran Flourish e Infogram. Motivos:
- El scrollytelling necesita *añadir capas a un mismo gráfico* (segmento limpio, banda de meseta) a medida que se lee. Flourish Story lo resuelve con diapositivas, no con capas sincronizadas con el texto.
- Hay un filtro global de hotel que afecta a varias secciones a la vez.
- El fichero es estático y se publica gratis en GitHub Pages, sin registro para quien lo ve.
- Los datos se agregan en R (`prepare_data.R`) con la misma limpieza que el notebook, lo que garantiza la trazabilidad entre el análisis y la visualización. La página solo carga unos 13 KB de agregados, no el CSV.

## 2.4 Decisiones de diseño

**Gráficos**
- La tasa por antelación es una línea porque los tramos están ordenados y lo que interesa es la forma: el salto inicial y la meseta.
- Para dos señales cruzadas, un mapa de calor con el valor escrito en cada celda.
- Para comparar dos grupos en varios canales, un gráfico de pesas: la longitud de la barra gris *es* la brecha.
- Sin gráficos circulares y sin doble eje.

**Lenguaje visual: brutalismo limpio / estilo suizo**
- Retícula visible: reglas negras de 3 px que separan secciones, esquinas rectas, blanco y negro puros como base.
- Números de sección gigantes (01–06): aquí sí son una secuencia narrativa, la historia se lee en orden.
- La decoración se reduce a la estructura: no hay sombras, degradados ni tarjetas.

**Portada:** el elemento memorable es un *rack* de habitaciones, el cuadro de ocupación de un hotel. 100 habitaciones (10 plantas × 10) de las que 37 se quedan vacías. Es un gráfico de unidades que *es* el titular y usa el lenguaje visual del propio sector.

**Color**
- Azul cobalto (azulejo, Lisboa) y ocre (fachadas, Algarve) como identidad de cada hotel. Están validados para daltonismo: ΔE > 26 en modo claro y oscuro, y contraste ≥ 3:1.
- La cancelación se codifica como *ausencia* (habitación vacía), no con rojo.
- El mapa de calor usa una sola gama de azules de 5 pasos.
- La historia descartada va en tinta neutra.
- Modo oscuro propio, con colores recalibrados para el fondo negro.

**Tipografía:** Helvetica Neue / Helvetica (Inter Tight como alternativa web en Windows, que no incluye Helvetica). Titulares en peso 800 con interletrado negativo, en tamaño cartel. Los titulares son afirmaciones, no etiquetas («Quien pide algo, viene»). Las cifras de los ejes usan números tabulares.

**Motion design** (con un fin en cada caso; se desactiva con `prefers-reduced-motion`)
- Portada: el titular sube línea a línea, las cifras cuentan hasta su valor y las 37 habitaciones se vacían una a una. Esta animación *es* el dato.
- Cinta (ticker) con las cifras clave, entre la portada y la historia.
- Al entrar en cada sección, la regla se dibuja de izquierda a derecha y el titular se descubre con una cortinilla.
- Gráficos:
  - Las barras crecen desde la base.
  - La línea de antelación se dibuja al hacer scroll.
  - Las casillas del mapa de calor aparecen en diagonal y el recuadro ocre se traza alrededor del par 58 % → 27 %.
  - Los puntos del gráfico de pesas se separan desde el centro: la animación *muestra* la brecha.
- Barra de progreso de lectura bajo la cabecera.

**Interactividad**
- El scroll guía la lectura.
- Un único selector de hotel arriba que reconstruye, animados, todos los gráficos.
- Tooltips con el número de reservas, también accesibles con el teclado.
- «Ver los datos» bajo cada gráfico, por accesibilidad. El tooltip nunca es la única vía para leer un valor.
**Honestidad:**
- El tramo «>1 año» del segmento limpio se anota como no interpretable.
- Las celdas con menos de 100 reservas se atenúan.
- Los ingresos perdidos se presentan como una estimación bruta.
- Hay un apartado de limitaciones.

## Revisión y validación

- Todas las cifras del texto se han recalculado en `data.js` (ambos hoteles): 9,7 % / 67,4 % / 5,7 % / 21,8 % / 58,0 % / 26,6 % / 48,3 % / 22,2 % / 92,4 %.
- La limpieza es idéntica a la de la sección 3 del notebook: N = 117.395.
- Verificado en Antonio et al. (2019), Data in Brief 22, p. 44: «It is also common for hotels not to know the correct nationality of the customer until the moment of check-in». Respalda el descarte de la historia de Portugal; la cita aparece en la visualización.
