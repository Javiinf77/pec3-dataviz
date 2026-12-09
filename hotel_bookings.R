# ==============================================================================
# TITLE: Visual analytics of hotel bookings data
# AUTHOR: Julià Minguillón
# DATE: September 2026
# ==============================================================================

# NOTE: this tutorial uses R + RStudio + some R packages to show the potential
# of using data visualization for inspecting and analyzing a data set. 
# We strongly recommend you to explore the following links to install software:
# 1) RStudio: https://posit.co/downloads/
# 2) ggplot2: https://ggplot2.tidyverse.org/
# 3) extensions: https://exts.ggplot2.tidyverse.org/gallery/

# ------------------------------------------------------------------------------
# 1. LOAD PACKAGES
# ------------------------------------------------------------------------------

library("ggplot2")
library("ggstatsplot")
library("marimekko")
library("fitdistrplus")
library("MASS")
library("survival")
library("tidyverse")
library("lubridate")
library("countrycode")

# ------------------------------------------------------------------------------
# 2. DATA LOADING AND DIMENSIONS (N x M)
# ------------------------------------------------------------------------------

# We read the dataset in CSV format, with 119,390 rows and 32 columns:
x <- read.csv("hotel_bookings.csv", stringsAsFactors = TRUE)
dim(x)

# ------------------------------------------------------------------------------
# 3. DATA CLEANSING & NUMERICAL VARIABLES
# ------------------------------------------------------------------------------

# First, we'll inspect the data using the summary() function included in R:
summary(x)

# Some unexpected (outliers?) values for several variables can be observed.
# For instance:
# 1) A maximum of 55 in 'adults'
# 2) A maximum of 10 in 'children' (including also missing values)
# 3) A maximum of 10 in 'babies'
# 4) Negative values in the average daily rate ('adr') or very high

# Let's visualize the histogram of the variable 'adults' using ggplot2:
g=ggplot(data = x, aes(x = adults)) +
  geom_histogram(binwidth = 1, colour = "black", fill = "lightgray") +
  theme_light() +
  labs(title = "Distribution of Adults per Booking", x = "Number of Adults", y = "Count")
print(g)

# To analyze extreme values, we can map sorted observations to an index sequence:
g=ggplot(data = data.frame(index = 1:nrow(x), adults = sort(x$adults)), aes(x = index, y = adults)) +
  geom_point(alpha = 0.5, color = "darkblue") +
  theme_light() +
  labs(title = "Sorted Values of Adults", x = "Sorted Index", y = "Number of Adults")
print(g)

# Since this is an integer variable, we can use table() to see precise values:
table(x$adults, useNA="always")

# Remove all rows with reservations for 5 or more adults:
x <- x[x$adults < 5, ]

# Repeat this process with variables 'children' and 'babies' (Threshold < 5)
table(x$children, useNA = "always")
table(x$babies, useNA = "always")

# Replace NAs in children early so filtering doesn't drop them inadvertently
x[is.na(x$children),'children'] <- 0

# Filter out values 5 or greater
x <- x[x$children < 5 & x$babies < 5, ]

# Plot sorted values for 'adr' (average daily rate) using ggplot2:
g=ggplot(data = data.frame(index = 1:nrow(x), adr = sort(x$adr)), aes(x = index, y = adr)) +
  geom_point(alpha = 0.3, color = "darkred") +
  theme_light() +
  labs(title = "Sorted Average Daily Rate (ADR)", x = "Sorted Index", y = "ADR")
print(g)

# Eliminate extreme outliers and unexplained negative values and free stays (0):
x <- x[x$adr > 0 & x$adr < 1000, ]

# Improve the ADR histogram graph (Adequate titles, axis, etc.)
g=ggplot(data = x, aes(x = adr)) + 
  geom_histogram(bins = 60, colour = "white", fill = "steelblue") +
  theme_minimal() +
  labs(
    title = "Distribution of Average Daily Rate (ADR)",
    subtitle = "Cleaned dataset excluding outliers above $1,000",
    x = "Average Daily Rate (Euro)",
    y = "Number of Bookings"
  ) +
  scale_x_continuous(labels = scales::dollar_format(prefix = "€"))
print(g)

# Apply standard operational filters to clean remaining operational noise,
# we remove reservations with no people or for zero days:
x <- x[(x$stays_in_week_nights + x$stays_in_weekend_nights) > 0 & 
       (x$adults + x$children + x$babies) > 0, ]

# Estimate the distribution parameters visually, which are the nearest
# candidates?:
descdist(x$adr, boot = 1000)

fit_weibull <- fitdist(x$adr, "weibull")
fit_gamma <- fitdist(x$adr, "gamma")
fit_lognormal <- fitdist(x$adr, "lnorm")

denscomp(list(fit_weibull, fit_gamma, fit_lognormal), main = "Histogram and Theoretical Densities", plotstyle = "ggplot", breaks=100)

cdfcomp(list(fit_weibull, fit_gamma, fit_lognormal), main = "Histogram and Theoretical Densities", plotstyle = "ggplot", breaks=100)

# which distribution fits better?
gofstat(list(fit_weibull, fit_gamma, fit_lognormal), 
         fitnames = c("Weibull", "Gamma", "Lognormal"))
         
# ------------------------------------------------------------------------------
# 4. CATEGORICAL VARIABLES
# ------------------------------------------------------------------------------

# Compare cost distribution between City Hotels and Resorts:
g=ggplot(data = x, aes(x = adr, fill = hotel)) + 
  geom_histogram(bins = 50, colour = "black", alpha = 0.7, position = "identity") +
  theme_light() +
  labs(title = "ADR Distribution by Hotel Type", x = "ADR", y = "Count")
print(g)

# Using a violin plot to see density detail alongside boxplot quartiles:
g=ggplot(data = x, aes(x = hotel, y = adr, fill = hotel)) + 
  geom_violin(alpha = 0.5) + 
  geom_boxplot(width = .1, outliers = FALSE) +
  coord_flip() + 
  theme_light() +
  labs(title = "ADR Density Comparison", x = "Hotel Type", y = "ADR")
print(g)

# Automated comparative statistical analysis with ggstatsplot, are 
# there differences in price depending on hotel type?
# Ask an AI how to interpret the results, is there a significant 
# difference between hotel types? 
g=ggbetweenstats(data = x, x = hotel, y = adr, type="nonparametric")
print(g)

# Focus on high-volume tourist origins (countries with at least 1000 bookings)
# NOTE: xx is used as a subset of x, but this naming convention is not
# recommended
# NOTE: some countries are not recognized

x$country=as.character(x$country)

sapply(names(table(x$country)),function(x) { 
  countrycode(x, origin="iso3c", destination="country.name.en")})

x[x$country=="CN",'country']="CHN"
x[x$country=="TMP",'country']="TLS"
x[x$country=="NULL",'country']=NA 

x$country=as.character(droplevels(as.factor(x$country)))

xx <- x %>% group_by(country) %>% mutate(pais = n()) %>% filter(pais >= 1000)
xx$country <- factor(xx$country)

g=ggplot(data = xx, aes(x = reorder(country, -pais))) + 
  geom_bar(stat = "count", aes(fill = hotel)) +
  theme_light() + 
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1)) +
  labs(title = "Top Origin Countries (>100 bookings)", x = "Country", y = "Count")
print(g)

# Are there differences in cancellation rates between residents 
# of Portugal (PRT) and the rest? some NAs arise!
x <- x %>% mutate(is_local = 
                  ifelse(country == "PRT", "Portugal Resident", "International"))

g=ggplot(data = x, aes(x = is_local, fill = as.factor(is_canceled))) +
  geom_bar(position = "fill") +
  theme_light() +
  labs(title = "Cancellation Proportions: Local vs International", x = "Guest Origin", y = "Proportion", fill = "Canceled (1=Yes)") +
  scale_y_continuous(labels = scales::percent)
print(g)

# Check relationship between cancellation and hotel types using a marimekko chart:
x$is_canceled <- as.factor(x$is_canceled)

g=ggplot(data = x) + 
  geom_marimekko(aes(fill = hotel),
                 formula = ~ hotel | is_canceled) +
  theme_marimekko() +
  labs(title = "Marimekko Plot: Cancellation by Hotel Type")
print(g)

# Which other type of graph could be used to represent this data?
# A 100% stacked bar chart alternative for clear percentage view
g=ggplot(data = x, aes(x = hotel, fill = is_canceled)) +
  geom_bar(position = "fill") +
  theme_minimal() +
  labs(title = "Proportional Cancellation Rate by Hotel Type", x = "Hotel Type", y = "Percentage", fill = "Canceled") +
  scale_y_continuous(labels = scales::percent)
print(g)

# Visualizing cancellation trends by high-volume country (>1000 bookings):
g=ggplot(data = xx) + 
  geom_marimekko(aes(fill = is_canceled),
                 formula = ~ country | is_canceled) +
  theme_marimekko() +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1)) +
  labs(title = "Marimekko: Cancellation by Country")
print(g)

# Improve the previous graph to make it more understandable
country_rates <- xx %>% 
  group_by(country) %>% 
  summarise(cancel_rate = mean(is_canceled == 1), count = n()) %>%
  arrange(-cancel_rate)

xx$country <- factor(xx$country, levels = country_rates$country)

g=ggplot(data = xx) + 
  geom_marimekko(aes(fill = is_canceled),
                 formula = ~ country | is_canceled) +
  geom_marimekko_label(aes(label = paste0(round(after_stat(.proportion) * 100, 1), "%"))) +
  theme_marimekko() +
  theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1)) +
  labs(title = "Sorted Marimekko: Countries Ordered by Cancellation Rate", 
       x = "Country Origin", fill = "Canceled Status")
print(g)

# ------------------------------------------------------------------------------
# 5. TIME-SERIES TRENDS
# ------------------------------------------------------------------------------
# Convert date components into a single timeline using lubridate:
x$dia <- as_date(paste0(x$arrival_date_year, '-', x$arrival_date_month, '-', x$arrival_date_day_of_month))

g=ggplot(data = x, aes(x = dia, color = as.factor(arrival_date_year))) + 
  geom_freqpoly(binwidth = 1) + 
  scale_color_manual(values = c("2015" = "tomato", "2016" = "mediumseagreen", "2017" = "royalblue")) + 
  theme_light() + 
  labs(title = "Daily Booking Arrivals Over Time", x = "Arrival Date", y = "Daily Total", color = "Year")
print(g)

# Improve and split the above graph by hotel type or country of origin:
g=ggplot(data = x, aes(x = dia, color = hotel)) + 
  geom_freqpoly(binwidth = 7) + # Grouped by week for smoother trends
  facet_wrap(~hotel, ncol = 1, scales = "free_y") +
  theme_minimal() + 
  labs(title = "Weekly Arrival Trends Split by Hotel Type", x = "Arrival Date", y = "Weekly Volume") +
  theme(legend.position = "none")
print(g)

# Locating peak volume dates:
max(table(x$dia))
which.max(table(x$dia))
sort(table(x$dia), decreasing = T)[1:10]

# ------------------------------------------------------------------------------
# 6. FEATURE ENGINEERING: RULE-BASED CLASSIFICATION
# ------------------------------------------------------------------------------

# NOTE: stays_in_week_nights and stays_in_weekend_nights are not reliable
x$durada <- x$stays_in_week_nights + x$stays_in_weekend_nights
x$durada_OK=ifelse(x$durada<8,x$durada,"8+")

# 1=Monday, 2=Tuesday, ..., 7=Sunday
x$wdia=wday(x$dia, week_start=1, label=T)

# Relationship between length of stay, type of hotel and day of the week 
g=ggplot(x, aes(x=wdia))+
  geom_histogram(stat="count", alpha=0.8, aes(color=hotel))+facet_grid(hotel ~ durada_OK)
print(g)

g=ggplot(x, aes(x=durada_OK))+
  geom_histogram(stat="count", alpha=0.8, aes(color=hotel))+facet_grid(hotel ~ wdia)
print(g)

# type of stay
x$tipo <- "unknown"
x$tipo[wday(x$dia, week_start=7) %in% c(1,2,3,4,5) & 
       wday(x$dia, week_start=7)-1+x$durada <= 5] <- "work"
x$tipo[wday(x$dia, week_start=7) %in% c(5,6,7) & 
       wday(x$dia, week_start=7)-1+x$durada-4 <= 4] <- "weekend"
x$tipo[wday(x$dia, week_start=7) %in% c(1,7) &
       x$durada==7] <- "1 week package"
x$tipo[x$durada > 7] <- "vacation"

table(x$tipo)

# other possible variations:
#
# traveling with or without kids / time of year
# country of origin, EU vs World

# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# 7. EXPLORACIÓN PROPIA: PREGUNTAS, HALLAZGOS E INSIGHTS
# ------------------------------------------------------------------------------

# 7.0 Preguntas iniciales (formuladas ANTES de la exploración y de usar IA)
# P1: ¿Influye la antelación con la que se reserva en la probabilidad de cancelar?
#     Hipótesis: sí; cuanto más tiempo pasa entre reserva y llegada, más
#     ocasiones hay de cambiar de planes, así que la cancelación debería crecer.
#     Resultado (7.1): CONFIRMADA y robusta en ambos hoteles y por segmentos.
# P2: ¿Cancelan más los huéspedes internacionales que los residentes en Portugal?
#     Hipótesis: los internacionales cancelarían más (viaje largo, vuelos,
#     más incertidumbre).
#     Resultado (7.2): CONTRADICHA en apariencia (PRT 58% vs 24%), pero la
#     diferencia parece un sesgo de registro del país, no un comportamiento.
# P3: ¿Cancela más el hotel de ciudad (Lisboa) o el resort (Algarve)?
#     Hipótesis: el resort, por ser ocio y más sensible a imprevistos/clima.
#     Resultado (sec. 4): CONTRADICHA: City 42% vs Resort 28%; la brecha se
#     explica en parte por el mix de segmentos (más grupos/TA y Non Refund en City).
# Preguntas nuevas surgidas en la exploración:
# P4: ¿Por qué las reservas 'Non Refund' se cancelan un 99%? (7.2)
# P5: ¿Qué señales del cliente anticipan que sí vendrá? (7.3)

# is_canceled se convirtió en factor en la sección 4; recuperamos 0/1:
x$cancel <- as.numeric(as.character(x$is_canceled))
x$noches <- x$stays_in_week_nights + x$stays_in_weekend_nights
x$antelacion <- cut(x$lead_time, c(-1, 7, 30, 90, 180, 365, Inf),
                    labels = c("0-7 d", "8-30 d", "1-3 m", "3-6 m", "6-12 m", ">1 año"))

tasa <- function(d, ...) d %>% group_by(...) %>%
  summarise(n = n(), tasa = mean(cancel), .groups = "drop")

# Tasa global de referencia
mean(x$cancel)

# ---- 7.1 Antelación de la reserva y cancelación ------------------------------
# ¿Las reservas hechas con mucha antelación se cancelan más?
t_lt <- tasa(x, hotel, antelacion)
t_lt

g=ggplot(t_lt, aes(x = antelacion, y = tasa, colour = hotel, group = hotel)) +
  geom_line(linewidth = 1) + geom_point(aes(size = n)) +
  geom_hline(yintercept = mean(x$cancel), linetype = "dashed", colour = "grey50") +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
  theme_minimal() +
  labs(title = "La tasa de cancelación crece con la antelación de la reserva",
       subtitle = "Línea discontinua = tasa global. Tamaño del punto = nº de reservas",
       x = "Antelación (lead_time)", y = "Reservas canceladas", colour = "Hotel", size = "Reservas")
print(g)

# Contraste: ¿se mantiene en un segmento "limpio" (sin depósito, internacionales)?
t_lt_limpio <- tasa(x %>% filter(deposit_type == "No Deposit", is_local == "International"),
                    hotel, antelacion)
t_lt_limpio

g=ggplot(t_lt_limpio, aes(x = antelacion, y = tasa, colour = hotel, group = hotel)) +
  geom_line(linewidth = 1) + geom_point(aes(size = n)) +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
  theme_minimal() +
  labs(title = "Mismo patrón en reservas sin depósito de clientes internacionales",
       subtitle = "El grupo '>1 año' es pequeño y se comporta distinto",
       x = "Antelación", y = "Reservas canceladas", colour = "Hotel", size = "Reservas")
print(g)

# Distribución de lead_time en canceladas vs no canceladas
g=ggplot(x, aes(x = lead_time, fill = is_canceled)) +
  geom_density(alpha = 0.5) +
  theme_minimal() +
  labs(title = "Las reservas canceladas se hicieron con más antelación",
       x = "Antelación (días)", y = "Densidad", fill = "Cancelada")
print(g)

# ---- 7.2 ¿Los residentes en Portugal cancelan más? ---------------------------
# Observación de la sección 4: PRT ~58% vs internacional ~24%.
# ¿Se mantiene la diferencia dentro de cada tipo de depósito y segmento?
t_dep <- tasa(x %>% filter(!is.na(is_local)), is_local, deposit_type)
t_dep

# Las reservas 'Non Refund' se cancelan casi siempre (paradoja) y son casi todas PRT
tasa(x, deposit_type)
prop.table(table(x$is_local[x$deposit_type == "Non Refund"]))
table(x$market_segment[x$deposit_type == "Non Refund"])
tapply(x$lead_time, x$deposit_type, median)

t_seg <- tasa(x %>% filter(!is.na(is_local), market_segment %in%
                c("Online TA", "Offline TA/TO", "Groups", "Direct", "Corporate")),
              is_local, market_segment)
t_seg

g=ggplot(t_seg, aes(x = reorder(market_segment, -tasa), y = tasa, fill = is_local)) +
  geom_col(position = "dodge") +
  geom_text(aes(label = scales::percent(tasa, accuracy = 1)),
            position = position_dodge(width = 0.9), vjust = -0.3, size = 3) +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
  theme_minimal() +
  labs(title = "La brecha Portugal vs internacional aparece en todos los segmentos",
       subtitle = "Internacionales en Offline TA/TO o Grupos: <10% de cancelación (¿plausible?)",
       x = "Segmento de mercado", y = "Reservas canceladas", fill = "Origen")
print(g)

# Regresión logística: ¿desaparece el efecto PRT al controlar otras variables?
xm <- x %>% filter(!is.na(is_local), market_segment != "Undefined")
m0 <- glm(cancel ~ is_local, data = xm, family = binomial)
m1 <- glm(cancel ~ is_local + log1p(lead_time) + hotel + deposit_type + market_segment,
          data = xm, family = binomial)
exp(coef(m0))["is_localPortugal Resident"]  # OR bruto
exp(coef(m1))["is_localPortugal Resident"]  # OR ajustado
# El OR no baja (sube de ~4.5 a ~5.4): la diferencia NO se explica por depósito,
# segmento, hotel ni antelación. Hipótesis alternativa: el país podría registrarse
# o corregirse en el check-in, de modo que muchas reservas canceladas quedan con
# el valor por defecto 'PRT' (sesgo de registro, no de comportamiento).
# Confirmado en el artículo original (Antonio et al., 2019, Data in Brief 22, p. 44):
# "It is also common for hotels not to know the correct nationality of the
# customer until the moment of check-in".

# ---- 7.3 Señales de compromiso del cliente -----------------------------------
tasa(x, total_of_special_requests)
tasa(x, is_repeated_guest)
tasa(x, previous_cancellations > 0)

g=ggplot(tasa(x, pmin(total_of_special_requests, 3)),
         aes(x = factor(`pmin(total_of_special_requests, 3)`), y = tasa)) +
  geom_col(fill = "steelblue") +
  scale_x_discrete(labels = c("0", "1", "2", "3+")) +
  scale_y_continuous(labels = scales::percent) +
  theme_minimal() +
  labs(title = "Quien hace peticiones especiales cancela la mitad",
       x = "Peticiones especiales", y = "Reservas canceladas")
print(g)

# Cuidado con la fuga de información (data leakage): variables que solo se
# conocen al llegar al hotel. Ninguna reserva con parking se cancela y los
# cambios de habitación casi nunca se dan en canceladas:
table(x$required_car_parking_spaces > 0, x$reservation_status)
tasa(x, as.character(reserved_room_type) != as.character(assigned_room_type))

# ---- 7.4 Estacionalidad del precio (ADR) -------------------------------------
x$mes <- factor(x$arrival_date_month, levels = month.name)
t_adr <- x %>% filter(cancel == 0) %>% group_by(hotel, mes) %>%
  summarise(adr = median(adr), n = n(), .groups = "drop")
t_adr

g=ggplot(t_adr, aes(x = mes, y = adr, colour = hotel, group = hotel)) +
  geom_line(linewidth = 1) + geom_point() +
  scale_y_continuous(labels = scales::dollar_format(prefix = "€")) +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
  labs(title = "El precio del Resort se multiplica por ~4 en agosto; el City es estable",
       subtitle = "Mediana del ADR de reservas no canceladas",
       x = "Mes de llegada", y = "ADR mediano", colour = "Hotel")
print(g)

# ---- 7.5 Tabla de hallazgos --------------------------------------------------
# | Posible insight | Evidencia | Limitaciones / interpretaciones alternativas | Decisión y justificación |
# |---|---|---|---|
# | 1. Cuanto más antelación, más cancelación: de ~10% (<1 semana) a ~56% (6-12 meses); en el City Hotel supera el 60% a partir de 6 meses | Gráficos 7.1 (tasa por tramo y hotel, densidades). Se mantiene en ambos hoteles y en el subconjunto sin depósito + internacional (City 7% -> 35%; Resort 3% -> 20%) | Confusión con segmento: grupos y Non Refund reservan antes (mediana ~213 d vs ~90 d). Tramo '>1 año' pequeño y con comportamiento anómalo. Correlación, no causalidad (más tiempo = más oportunidades de cambiar de planes) | Candidato principal: robusto en varios segmentos, fácil de entender y accionable (políticas de depósito u overbooking según antelación) |
# | 2. Los residentes en Portugal cancelan más del doble (58% vs 24%) | Barras 100% (sec. 4), tasa por depósito y segmento (7.2), OR ajustado ~5.4 | Muy probable sesgo de registro: internacionales en Offline TA/TO cancelan 1.5% y con >1 año de antelación 0.6%, valores poco creíbles. El 97% de las Non Refund (99% canceladas) son PRT. No permite afirmar que los portugueses 'se comporten' distinto | Descartado como historia principal: no se puede sostener con estos datos. Se usa como ejemplo de hallazgo revisado |
# | 3. Las señales de compromiso reducen la cancelación: peticiones especiales (48% -> 22%), cliente repetidor (38% -> 16%); cancelaciones previas la disparan (92%) | Tablas y gráfico 7.3 | Parking y cambio de habitación son fuga de información (se registran al llegar). Peticiones especiales pueden añadirse cerca de la llegada | Complemento de la historia 1 (perfil de reserva de riesgo), no historia propia |
# | 4. (opcional) Estacionalidad: ADR del Resort x4 en agosto, City estable | Gráfico 7.4 | Solo 2 hoteles y 3 años parciales; ADR incluye tipo de habitación | Contexto, no insight central |

# FINAL NOTE: Students should explore adding demographic or economic data
# to complete their own stories. Reference primary workflow design papers 
# can be found here:
# https://ieeexplore.ieee.org/stamp/stamp.jsp?arnumber=10891192