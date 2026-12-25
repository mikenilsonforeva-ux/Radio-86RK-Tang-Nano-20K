# Sipeed Tang Nano 20K — целевая FPGA-плата

## FPGA
По официальной документации Sipeed плата использует Gowin GW2AR-LV18QN88C8/I7.

| Ресурс | Значение |
|---|---:|
| LUT4 | 20,736 |
| Flip-Flops | 15,552 |
| Block SRAM | 828 Kbit |
| Блоки B-SRAM | 46 |
| Внешняя SDR SDRAM | 64 Mbit, 32-bit |
| DSP 18×18 | 48 |
| PLL | 2 |

На плате также указаны 27-МГц кварцевый генератор, генератор тактов MS5351, HDMI, 40-контактный RGB LCD-разъём, microSD, шесть светодиодов, две кнопки, WS2812 RGB LED и аудиоусилитель MAX98357A.

## Официальные источники
- [Sipeed Tang Nano 20K — официальная документация](https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html)
- [Sipeed Tang Nano 20K — официальная схема ревизии 3921 (PDF)](https://dl.sipeed.com/fileList/TANG/Nano_20K/2_Schematic/Tang_Nano_20K_3921_Schematics.pdf)
- [Sipeed Tang Nano 20K — альтернативный файл схемы (PDF)](https://dl.sipeed.com/fileList/TANG/Nano_20K/2_Schematic/Tang_Nano_20K_3850_Schematics.pdf)
- [Gowin IDE installation guide](https://wiki.sipeed.com/hardware/en/tang/Tang-Nano-Doc/install-the-ide.html)

## Constraints — не фиксировать до проверки ревизии
Пины и I/O voltage banks нельзя брать из стороннего pinout без проверки по официальной схеме конкретной ревизии платы. Часть банков FPGA работает с 1.8 V. Все внешние интерфейсы проекта должны соблюдать допустимые напряжения.

Пока не определена ревизия платы пользователя, constraints/ не содержит окончательного CST-файла.

## Тактовая архитектура проекта
- Входной опорный clock будет выбран по фактическому генератору платы и проверен по схеме.
- Внутри FPGA предпочтителен единый системный clock.
- Частоты CPU и видеотаймингов формируются clock-enable импульсами/счётчиками или корректно настроенным PLL, если отдельный домен действительно необходим.
- Не использовать логические делители как произвольные тактовые сети.
