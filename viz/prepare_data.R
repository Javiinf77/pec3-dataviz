# Genera data.js (agregados) para la visualización a partir de hotel_bookings.csv
# Misma limpieza que la sección 3 del notebook. Ejecutar desde la carpeta pec3/viz.
library(tidyverse)
library(jsonlite)

x <- read.csv("../hotel_bookings.csv")
x$children[is.na(x$children)] <- 0
x <- x %>% filter(adults < 5, children < 5, babies < 5, adr > 0, adr < 1000,
                  stays_in_week_nights + stays_in_weekend_nights > 0,
                  adults + children + babies > 0)
x$noches <- x$stays_in_week_nights + x$stays_in_weekend_nights
x$hotel <- ifelse(x$hotel == "City Hotel", "City", "Resort")
x$local <- ifelse(x$country == "PRT", "Portugal", "Internacional")

bins <- c(-1, 7, 30, 60, 90, 180, 270, 365, Inf)
labs <- c("0-7 d", "8-30 d", "1-2 m", "2-3 m", "3-6 m", "6-9 m", "9-12 m", ">1 año")
x$lt <- cut(x$lead_time, bins, labels = labs)

tasa <- function(d, ...) d %>% group_by(...) %>%
  summarise(n = n(), canc = sum(is_canceled), rate = mean(is_canceled), .groups = "drop")
ambos <- function(d, f) bind_rows(f(d), f(mutate(d, hotel = "Ambos")))

limpio <- x %>% filter(deposit_type == "No Deposit", local == "Internacional")

out <- list(
  total = x %>% summarise(n = n(), canc = sum(is_canceled), rate = mean(is_canceled),
                          noches_perdidas = sum(noches * is_canceled),
                          ingresos_perdidos = sum(adr * noches * is_canceled),
                          desde = min(arrival_date_year), hasta = max(arrival_date_year)),
  hotel = tasa(x, hotel),
  lead = bind_rows(
    ambos(x, function(d) tasa(d, hotel, lt)) %>% mutate(filtro = "todas"),
    ambos(limpio, function(d) tasa(d, hotel, lt)) %>% mutate(filtro = "limpio")),
  senales = bind_rows(
    ambos(x, function(d) tasa(d %>% mutate(v = as.character(pmin(total_of_special_requests, 3))), hotel, v)) %>%
      mutate(var = "Peticiones especiales", v = ifelse(v == "3", "3+", v)),
    ambos(x, function(d) tasa(d %>% mutate(v = ifelse(is_repeated_guest == 1, "Repetidor", "Nuevo")), hotel, v)) %>%
      mutate(var = "Cliente"),
    ambos(x, function(d) tasa(d %>% mutate(v = ifelse(previous_cancellations > 0, "Sí", "No")), hotel, v)) %>%
      mutate(var = "Canceló antes")),
  portugal = bind_rows(
    tasa(x %>% filter(!is.na(local)), local) %>% mutate(seg = "Total"),
    tasa(x %>% filter(market_segment %in% c("Online TA", "Offline TA/TO", "Groups", "Direct", "Corporate")),
         local, seg = market_segment)),
  matriz = ambos(x, function(d) tasa(d %>% mutate(pe = ifelse(total_of_special_requests >= 2, "2+",
                                                    as.character(total_of_special_requests))), hotel, lt, pe))
)

writeLines(paste0("const DATA = ", toJSON(out, dataframe = "rows", digits = 4, auto_unbox = TRUE), ";"),
           "data.js")
