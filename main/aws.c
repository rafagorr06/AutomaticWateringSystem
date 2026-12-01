// Parte en C del proyecto: configuracion, ADC y mensajes.
// La logica (bucle, decision, LED) esta en main.S.

#include <stdio.h>
#include "driver/gpio.h"
#include "esp_adc/adc_oneshot.h"

#define PIN_SUELO   3                   // YL-38: DO = 1 -> seco
#define PIN_LED     8                   // LED azul integrado (nivel bajo = encendido)
#define CANAL_AGUA  ADC_CHANNEL_4       // water sensor en IO4
#define UMBRAL      800                 // lectura ADC (0..4095): mayor = hay agua

static adc_oneshot_unit_handle_t adc;

// Configura IO3 como entrada, IO8 como salida y el ADC de IO4.
void iniciar(void)
{
    gpio_config_t entrada = { .pin_bit_mask = 1ULL << PIN_SUELO,
                              .mode = GPIO_MODE_INPUT };
    gpio_config(&entrada);

    gpio_config_t salida = { .pin_bit_mask = 1ULL << PIN_LED,
                             .mode = GPIO_MODE_OUTPUT };
    gpio_config(&salida);
    gpio_set_level(PIN_LED, 1);         // LED apagado

    adc_oneshot_unit_init_cfg_t unidad = { .unit_id = ADC_UNIT_1 };
    adc_oneshot_new_unit(&unidad, &adc);

    adc_oneshot_chan_cfg_t canal = { .atten = ADC_ATTEN_DB_12,
                                     .bitwidth = ADC_BITWIDTH_DEFAULT };
    adc_oneshot_config_channel(adc, CANAL_AGUA, &canal);
}

// Devuelve 1 si hay agua en el deposito, 0 si no.
int leer_agua(void)
{
    int valor = 0;
    adc_oneshot_read(adc, CANAL_AGUA, &valor);
    return valor > UMBRAL;
}

// Mensaje de arranque con el estado de partida.
void informar_inicio(void)
{
    printf("INICIO: suelo=%s, agua=%s\n",
           gpio_get_level(PIN_SUELO) ? "seco" : "humedo",
           leer_agua() ? "con agua" : "sin agua");
}

// Mensaje de cada cambio de estado: 1 = regando, 2 = alerta, 3 = reposo.
void informar_estado(int estado)
{
    if (estado == 1)
        printf("Riego en curso\n");
    else if (estado == 2)
        printf("ALERTA: se requiere riego pero no hay agua disponible\n");
    else
        printf("Humedad adecuada, en reposo\n");
}