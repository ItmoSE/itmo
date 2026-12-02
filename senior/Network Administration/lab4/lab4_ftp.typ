#set document(title: "Лабораторная работа № 4", author: "Молчанов Фёдор Денисович")
#set page(
  paper: "a4",
  margin: (x: 20mm, y: 18mm),
  footer: align(center)[г. Санкт-Петербург 2026],
)
#set text(size: 10pt, lang: "ru")
#set par(justify: true, leading: 0.7em)
#show link: set text(fill: rgb("1565c0"))
#show link: underline

#let terminal(body) = block(
  width: 100%,
  fill: rgb("e1e5ea"),
  stroke: (left: 2pt + rgb("66788a")),
  inset: (x: 9pt, y: 7pt),
  radius: 3pt,
  breakable: true,
)[#body]
#show raw.where(block: true): it => terminal(it)
#show raw.where(block: true): set text(size: 8pt)
#show raw.where(block: true): set par(justify: false)
#show figure.where(kind: table): set text(size: 8pt)
#show table: set par(justify: false)

#let illustration(path, caption) = figure(
  image(path, width: 100%),
  caption: caption,
)

// Титульный лист.
#v(1.6cm)
#align(center)[
  Федеральное государственное автономное образовательное
  #linebreak()
  учреждение высшего образования
  #linebreak()
  «Национальный исследовательский университет ИТМО»
]

#v(3.7cm)
#align(center)[
  #text(weight: "bold")[Отчёт]
  #linebreak()
  #text(weight: "bold")[По лабораторной работе № 4]
  #linebreak()
  по дисциплине Администрирование систем и сетей
  #linebreak()
  #text(weight: "bold")[Вариант: -]
]

#v(6.9cm)
#align(right)[
  Работу выполнил:
  #linebreak()
  Молчанов Фёдор Денисович P3413
  #linebreak()
  #linebreak()
  Работу принял:
  #linebreak()
  Максимов А.Н.
]

#v(2cm)
#pagebreak()
#set page(
  footer: context {
    align(center)[#counter(page).display("1")]
  },
)
#counter(page).update(1)

#outline(title: [Оглавление], depth: 3, indent: 1.35em)
#pagebreak()

#set heading(numbering: "1.1.")

= Цель работы

Настроить FTP-клиент и FTP-сервер на маршрутизаторах Huawei в eNSP, установить FTP-соединение и выполнить операции загрузки, удаления и выгрузки конфигурационных файлов. Задание соответствует лабораторной работе 5.1 «Настройка FTP» руководства HCIA-Datacom.

= Топология сети

Стенд состоит из двух маршрутизаторов Huawei AR2220 в среде eNSP. R1 выполняет функции FTP-клиента, R2 — FTP-сервера. Устройства соединяются напрямую медным Ethernet-кабелем через интерфейсы GigabitEthernet0/0/0. В отличие от схемы в методических указаниях, в которой указан GE0/0/3, выбран штатный интерфейс GE0/0/0; IP-адреса и роли устройств сохранены.

#figure(
  kind: image,
  grid(
    columns: (1fr, 1.5fr, 1fr),
    align: center + horizon,
    gutter: 3pt,
    block(width: 100%, stroke: rgb("66788a"), fill: rgb("e1e5ea"), radius: 4pt, inset: 9pt)[
      *R1* \
      AR2220 \
      FTP-клиент \
      #text(size: 9pt)[10.0.12.1/24]
    ],
    stack(dir: ttb, spacing: 4pt,
      text(size: 8pt)[GE0/0/0 — GE0/0/0],
      line(length: 100%, stroke: 1.2pt + rgb("66788a")),
      text(size: 8pt)[10.0.12.0/24],
    ),
    block(width: 100%, stroke: rgb("66788a"), fill: rgb("e1e5ea"), radius: 4pt, inset: 9pt)[
      *R2* \
      AR2220 \
      FTP-сервер \
      #text(size: 9pt)[10.0.12.2/24]
    ],
  ),
  caption: [Топология сети для настройки FTP],
)

#figure(
  table(
    columns: (auto, 1fr, auto, auto),
    inset: 6pt,
    align: left + horizon,
    table.header([*Устройство*], [*Интерфейс*], [*IP-адрес*], [*Маска*]),
    [R1], [GigabitEthernet0/0/0], [10.0.12.1], [255.255.255.0],
    [R2], [GigabitEthernet0/0/0], [10.0.12.2], [255.255.255.0],
  ),
  caption: [Адресация интерфейсов],
)

Оба адреса принадлежат одной подсети, поэтому статические маршруты и шлюз по умолчанию не требуются. FTP использует управляющее соединение TCP на порту 21 и отдельное соединение для передачи данных.

#pagebreak()

= Ход работы

== Настройка устройств

На R1 настроен IP-адрес, на R2 дополнительно включён FTP-сервер и создан локальный пользователь `ftp-client` с уровнем привилегий 15 и каталогом `flash:/`. Используется VRP V200R003C00.

Конфигурация R1 (фрагмент фактического вывода):

```text
<R1>display current-configuration
[V200R003C00]
#
 sysname R1
#
interface GigabitEthernet0/0/0
 ip address 10.0.12.1 255.255.255.0
#
return
```

Конфигурация R2 (фрагмент фактического вывода):

```text
<R2>display current-configuration
[V200R003C00]
#
 sysname R2
 ftp server enable
#
aaa
 local-user ftp-client password cipher [скрыто]
 local-user ftp-client privilege level 15
 local-user ftp-client ftp-directory flash:/
 local-user ftp-client service-type ftp
#
interface GigabitEthernet0/0/0
 ip address 10.0.12.2 255.255.255.0
#
return
```

Показаны только параметры, относящиеся к заданию. Значение зашифрованного пароля скрыто. На R2 использована команда `local-user ftp-client password cipher`.

== Подготовка файлов

На R1 выполнено сохранение рабочей конфигурации и создание файла `test1.cfg`.

```text
<R1>save
  Are you sure to continue? (y/n)[n]:y
  Configuration file had been saved successfully
<R1>save test1.cfg
 Are you sure to save the configuration to test1.cfg? (y/n)[n]:y
  Configuration file had been saved successfully
```

На R2 подготовлен файл `test2.cfg`, наличие которого подтверждается исходным листингом удалённого каталога FTP (см. следующий этап). Оба файла используются как учебные копии конфигураций.

#pagebreak()

== Проверка IP-связности

Фактический вывод `display ip interface brief` (строки используемых интерфейсов):

```text
<R1>display ip interface brief
Interface                    IP Address/Mask      Physical   Protocol
GigabitEthernet0/0/0          10.0.12.1/24         up         up

<R2>display ip interface brief
Interface                    IP Address/Mask      Physical   Protocol
GigabitEthernet0/0/0          10.0.12.2/24         up         up
```

Оба интерфейса находятся в состоянии `up/up`. Проверка ICMP в обоих направлениях:

```text
<R1>ping 10.0.12.2
  PING 10.0.12.2: 56  data bytes, press CTRL_C to break
    Reply from 10.0.12.2: bytes=56 Sequence=1 ttl=255 time=210 ms
    Reply from 10.0.12.2: bytes=56 Sequence=2 ttl=255 time=30 ms
    Reply from 10.0.12.2: bytes=56 Sequence=3 ttl=255 time=20 ms
    Reply from 10.0.12.2: bytes=56 Sequence=4 ttl=255 time=30 ms
    Reply from 10.0.12.2: bytes=56 Sequence=5 ttl=255 time=10 ms

  --- 10.0.12.2 ping statistics ---
    5 packet(s) transmitted
    5 packet(s) received
    0.00% packet loss
    round-trip min/avg/max = 10/60/210 ms
```

```text
<R2>ping 10.0.12.1
  PING 10.0.12.1: 56  data bytes, press CTRL_C to break
    Reply from 10.0.12.1: bytes=56 Sequence=1 ttl=255 time=40 ms
    Reply from 10.0.12.1: bytes=56 Sequence=2 ttl=255 time=30 ms
    Reply from 10.0.12.1: bytes=56 Sequence=3 ttl=255 time=20 ms
    Reply from 10.0.12.1: bytes=56 Sequence=4 ttl=255 time=30 ms
    Reply from 10.0.12.1: bytes=56 Sequence=5 ttl=255 time=10 ms

  --- 10.0.12.1 ping statistics ---
    5 packet(s) transmitted
    5 packet(s) received
    0.00% packet loss
    round-trip min/avg/max = 10/26/40 ms
```

Потери пакетов в обоих направлениях отсутствуют. IP-связность подтверждена.

#pagebreak()

== Установление FTP-соединения

С R1 выполнено подключение к R2. При первой попытке не было введено имя пользователя (код 530). Повторная авторизация успешна. Далее выбран режим ASCII и просмотрен удалённый каталог. Ниже приведены существенные строки фактического вывода.

```text
<R1>ftp 10.0.12.2
Trying 10.0.12.2 ...

Press CTRL+K to abort
Connected to 10.0.12.2.
220 FTP service ready.
User(10.0.12.2:(none)):ftp-client
331 Password required for ftp-client.
Enter password:
230 User logged in.

[R1-ftp]ascii
200 Type set to A.

[R1-ftp]dir
200 Port command okay.
150 Opening ASCII mode data connection for *.
-rwxrwxrwx   1 noone    nogroup      1069 Nov 27 00:06 test2.cfg
226 Transfer complete.
FTP: 533 byte(s) received in 0.060 second(s) 8.88Kbyte(s)/sec.
```

== Операции с файлами

Выполнена загрузка `test2.cfg` с R2 на R1. Затем файл удалён на R2 и на сервер передан `test1.cfg`. Первое подтверждение удаления было введено вне диалога; повторная команда выполнена успешно.

```text
[R1-ftp]get test2.cfg
200 Port command okay.
150 Opening ASCII mode data connection for test2.cfg.
226 Transfer complete.
FTP: 1069 byte(s) received in 0.300 second(s) 3.56Kbyte(s)/sec.

[R1-ftp]delete test2.cfg
Warning: The contents of file test2.cfg cannot be recycled.
Continue? (y/n)[n]:y
250 DELE command successful.

[R1-ftp]put test1.cfg
200 Port command okay.
150 Opening ASCII mode data connection for test1.cfg.

 100%
226 Transfer complete.
FTP: 846 byte(s) sent in 0.260 second(s) 3.25Kbyte(s)/sec.

[R1-ftp]bye
221 Server closing.
```

Код 226 подтверждает успешную передачу, 250 — удаление файла, 221 — завершение сеанса.

#pagebreak()

= Проверка результата

После завершения FTP-сеанса выполнена команда `dir` на обоих маршрутизаторах. Приведены строки с учебными файлами из фактических каталогов.

```text
<R1>dir
Directory of flash:/

  Idx  Attr     Size(Byte)  Date        Time(LMT)  FileName
    5  -rw-          1,069  Nov 27 2026 00:07:38   test2.cfg
    6  -rw-            846  Nov 27 2026 00:06:07   test1.cfg

1,090,732 KB total (784,448 KB free)
```

```text
<R2>dir
Directory of flash:/

  Idx  Attr     Size(Byte)  Date        Time(LMT)  FileName
    5  -rw-            846  Nov 27 2026 00:08:34   test1.cfg

1,090,732 KB total (784,452 KB free)
```

#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    inset: 6pt,
    align: left + horizon,
    table.header([*Файл*], [*R1 (клиент)*], [*R2 (сервер)*]),
    [`test1.cfg`], [846 байт], [846 байт],
    [`test2.cfg`], [1069 байт], [Отсутствует],
  ),
  caption: [Итоговое состояние файловых систем],
)

Распределение файлов соответствует заданию: на R1 сохранены оба файла, на R2 присутствует только `test1.cfg` из двух учебных файлов. Размеры файлов совпадают с результатами передачи.

= Ответ на контрольный вопрос

*В активном или пассивном режиме работает FTP по умолчанию?*

В использованной версии VRP FTP-клиент по умолчанию работает в активном режиме (PORT). Это подтверждается ответом `200 Port command okay.` в фактическом выводе. Клиент подключается к TCP-порту 21 сервера и сообщает адрес и порт для передачи данных; сервер инициирует соединение данных (традиционно с TCP-порта 20). В пассивном режиме соединение данных инициирует клиент.

= Вывод

В eNSP настроены FTP-клиент R1 и FTP-сервер R2. Проверена двусторонняя IP-связность без потерь пакетов, успешно выполнены авторизация, загрузка, удаление и выгрузка файлов. Итоговое состояние каталогов соответствует требованиям лабораторной работы 5.1.

= Источник

Руководство по выполнению лабораторных работ для подготовки к сертификации HCIA-Datacom. Huawei. Раздел 5.1 «Настройка FTP», с. 100–105 (файл `Lab4 task.pdf`).
