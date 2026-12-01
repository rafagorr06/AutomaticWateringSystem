# ============================================================
# Riego automatico - ESP32-C3 Super Mini (RISC-V)
# Aqui esta la logica: bucle, lectura del suelo, decision, LED.
# Las funciones en C (soporte.c) configuran, leen el ADC e imprimen.
#
# Estados: 1 = REGANDO, 2 = ALERTA, 3 = REPOSO
# ============================================================

    .equ GPIO_BASE,      0x60004000
    .equ GPIO_OUT_W1TS,  0x08          # poner pin en 1
    .equ GPIO_OUT_W1TC,  0x0C          # poner pin en 0
    .equ GPIO_IN,        0x3C          # nivel de todos los pines

    .section .text
    .align 2
    .globl app_main
    .type  app_main, @function
app_main:
    call iniciar                # C: configura IO3, IO8 y el ADC
    call informar_inicio        # C: imprime el estado de partida
    li   s2, 0                  # s2 = estado previo (0 = ninguno)

bucle:
    # ---- leer suelo: bit 3 del registro GPIO_IN (1 = seco) ----
    li   t0, GPIO_BASE
    lw   t1, GPIO_IN(t0)
    srli s0, t1, 3
    andi s0, s0, 1              # s0 = seco

    # ---- leer agua (C) y decidir ----
    call leer_agua              # a0 = 1 si hay agua
    mv   a1, a0                 # a1 = hay agua
    mv   a0, s0                 # a0 = seco
    call decidir                # a0 = estado
    mv   s3, a0                 # s3 = estado actual

    # ---- LED integrado: encendido (nivel bajo) solo si esta regando ----
    li   t0, GPIO_BASE
    li   t1, 0x100              # bit 8 = IO8
    li   t2, 1
    bne  s3, t2, led_apagado
    sw   t1, GPIO_OUT_W1TC(t0)
    j    led_fin
led_apagado:
    sw   t1, GPIO_OUT_W1TS(t0)
led_fin:

    # ---- informar solo si el estado cambio ----
    beq  s3, s2, esperar
    mv   s2, s3
    mv   a0, s3
    call informar_estado        # C: imprime el mensaje

esperar:
    li   a0, 100                # 100 ticks = 1 segundo
    call vTaskDelay
    j    bucle

# ------------------------------------------------------------
# decidir: a0 = seco, a1 = hay agua  ->  a0 = estado
# ------------------------------------------------------------
decidir:
    beqz a0, d_reposo           # suelo humedo -> reposo
    beqz a1, d_alerta           # seco y sin agua -> alerta
    li   a0, 1                  # seco y con agua -> regando
    ret
d_alerta:
    li   a0, 2
    ret
d_reposo:
    li   a0, 3
    ret