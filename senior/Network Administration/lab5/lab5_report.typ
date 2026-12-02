#set document(title: "Лабораторная работа № 5", author: "Молчанов Фёдор Денисович")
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
#set heading(numbering: "1.1.")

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
  #text(weight: "bold")[По лабораторной работе № 5]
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
#set page(footer: context { align(center)[#counter(page).display("1")] })
#counter(page).update(1)
#outline(title: [Оглавление], depth: 3, indent: 1.35em)
#pagebreak()
= Цель работы

Изучить принципы построения беспроводной локальной сети WLAN с контроллером доступа AC и управляемыми точками доступа Fit AP. Освоить настройку VLAN, DHCP, аутентификацию точек доступа, создание профилей безопасности, SSID и VAP, а также способы проверки подключения беспроводных станций.

= Топология и планирование сети

В основу работы положен раздел 6 «Создание WLAN» руководства Huawei HCIA-Datacom. Контроллер AC подключается вне пути прохождения пользовательского трафика (out-of-path). Для управления AP используется VLAN 100, для обслуживания беспроводных клиентов — VLAN 101. Трафик STA передаётся непосредственно через сеть коммутаторов, без туннелирования пользовательских данных через AC.

#figure(
  image("lab5_topology.svg", width: 100%),
  caption: [Реализованная топология WLAN. У STA указаны последние октеты фактически выданных адресов сети 192.168.101.0/24.],
)

#figure(
  table(columns: (1fr, 1fr, 1fr, 1fr), inset: 5pt,
    table.header([*Устройство*], [*Порт*], [*Устройство*], [*Порт*]),
    [S1], [GE0/0/10], [AC1], [GE0/0/1],
    [S1], [GE0/0/13], [S3], [GE0/0/1],
    [S1], [GE0/0/14], [S4], [GE0/0/1],
    [S3], [GE0/0/4], [AP1], [GE0/0/1],
    [S4], [GE0/0/4], [AP2], [GE0/0/1],
  ), caption: [Соединения устройств],
)

В качестве S1, S3 и S4 предусмотрены коммутаторы S5700, вместо S2 — AC6005. Порт контроллера GE0/0/1 выбран вместо GE0/0/10 исходной схемы для совместимости с AC6005. Использованы две точки доступа AP6050DN, подключённые через GE0/0/1. Замена S2 контроллером AC допускается разделом 6.1.3 методических указаний. Станции подключаются по радиоканалу.

#figure(table(columns: (1.1fr, 1.5fr), inset: 5pt,
  table.header([*Параметр*], [*Значение*]),
  [Управляющая VLAN], [100],
  [Сервисная VLAN], [101],
  [AC1: Vlanif100], [`192.168.100.254/24`],
  [S1: Vlanif101], [`192.168.101.254/24`],
  [S1: LoopBack0], [`10.0.1.1/32`],
  [DHCP для AP], [`192.168.100.1–192.168.100.253`],
  [DHCP для STA], [`192.168.101.1–192.168.101.253`],
  [Группа AP], [`ap-group1`],
  [Регулирующий домен], [default, CN (по заданию)],
  [SSID / VAP / Security], [`HCIA-WLAN`],
  [Защита], [WPA/WPA2-PSK, AES],
  [Ключ], [`HCIA-Datacom`],
  [Режим передачи], [direct-forward],
), caption: [План адресации и параметры WLAN])

= Настройка устройств

== Настройка коммутатора S1

На S1 создаются VLAN 100 и 101. Три магистральных порта пропускают обе VLAN. Интерфейс Vlanif101 выполняет функции шлюза для станций, DHCP-пул sta обеспечивает автоматическую выдачу адресов. LoopBack0 используется как цель проверки IP-связности.

```
system-view
sysname S1
vlan batch 100 101
dhcp enable
ip pool sta
network 192.168.101.0 mask 24
gateway-list 192.168.101.254
quit
interface Vlanif101
ip address 192.168.101.254 24
dhcp select global
quit
interface LoopBack0
ip address 10.0.1.1 32
quit
interface GigabitEthernet0/0/10
port link-type trunk
port trunk allow-pass vlan 100 101
quit
interface GigabitEthernet0/0/13
port link-type trunk
port trunk allow-pass vlan 100 101
quit
interface GigabitEthernet0/0/14
port link-type trunk
port trunk allow-pass vlan 100 101
quit
return
```

== Настройка коммутаторов S3 и S4

На каждом коммутаторе порт GE0/0/1 подключается к S1, а GE0/0/4 — к точке доступа. PVID 100 на порту AP относит нетегированный управляющий трафик к VLAN 100. Тегированный трафик клиентов передаётся в VLAN 101. PoE на физических устройствах должен быть доступен и включён, для виртуальных AP отдельная настройка не требуется.

*S3:*

```
system-view
sysname S3
vlan batch 100 101
interface GigabitEthernet0/0/1
port link-type trunk
port trunk allow-pass vlan 100 101
quit
interface GigabitEthernet0/0/4
port link-type trunk
port trunk pvid vlan 100
port trunk allow-pass vlan 100 101
quit
return
```

*S4:*

```
system-view
sysname S4
vlan batch 100 101
interface GigabitEthernet0/0/1
port link-type trunk
port trunk allow-pass vlan 100 101
quit
interface GigabitEthernet0/0/4
port link-type trunk
port trunk pvid vlan 100
port trunk allow-pass vlan 100 101
quit
return
```

== Настройка контроллера AC1

На контроллере создаётся DHCP-пул ap для управляющей сети. Адрес сети пула — 192.168.100.0/24, адрес шлюза — 192.168.100.254. Интерфейс Vlanif100 задаётся источником CAPWAP. Используется аутентификация AP по MAC-адресу. Профиль безопасности определяет WPA/WPA2-PSK и AES, профиль SSID задаёт имя сети. VAP связывает оба профиля с сервисной VLAN 101 и режимом прямой передачи. Группа ap-group1 применяется ко всем радиомодулям точек доступа.

```
system-view
sysname AC1
vlan batch 100 101
dhcp enable
ip pool ap
network 192.168.100.0 mask 24
gateway-list 192.168.100.254
quit
interface Vlanif100
ip address 192.168.100.254 24
dhcp select global
quit
interface GigabitEthernet0/0/1
port link-type trunk
port trunk allow-pass vlan 100 101
quit
capwap source interface Vlanif100
wlan
ap auth-mode mac-auth
regulatory-domain-profile name default
country-code cn
quit
security-profile name HCIA-WLAN
security wpa-wpa2 psk pass-phrase HCIA-Datacom aes
quit
ssid-profile name HCIA-WLAN
ssid HCIA-WLAN
quit
vap-profile name HCIA-WLAN
forward-mode direct-forward
service-vlan vlan-id 101
security-profile HCIA-WLAN
ssid-profile HCIA-WLAN
quit
ap-group name ap-group1
vap-profile HCIA-WLAN wlan 1 radio all
quit
return
```

== Регистрация AP1 и AP2

После загрузки Fit AP получают IP-адреса по DHCP и обращаются к AC. Для определения MAC-адресов используется команда `display ap unauthorized record`. При необходимости соответствие MAC и точки доступа определяется по таблицам MAC-адресов S3 и S4 (`display mac-address dynamic vlan 100`) или последовательным запуском AP.

По записям AC1 и таблицам MAC-адресов на портах GE0/0/4 коммутаторов S3 и S4 определены фактические MAC-адреса AP1 и AP2. При запросе подтверждения изменения группы вводится `y`.

```
system-view
wlan
ap-id 0 ap-mac 00e0-fc2f-1f00
ap-name ap1
ap-group ap-group1
quit
ap-id 1 ap-mac 00e0-fc87-2ce0
ap-name ap2
ap-group ap-group1
quit
return
```

Точки доступа работают в режиме Fit; конфигурация WLAN загружается с AC через CAPWAP. Ручная настройка SSID на AP не требуется. Для сохранения конфигурации на S1, S3, S4 и AC1 используется команда `save` в пользовательском режиме.

== Подключение беспроводных станций

На станциях выбирается SSID HCIA-WLAN, режим WPA/WPA2-PSK с AES и ключ HCIA-Datacom. Адресация настраивается автоматически по DHCP. К сети подключены все шесть станций, по три на каждую AP.

= Проверка работоспособности

Приведены результаты диагностики реализованной сети в eNSP. В длинных таблицах устранены переносы строк терминала; несущественные служебные строки опущены.

== Проверка управляющей сети и регистрации AP

До регистрации команда `display ip interface brief` показала состояние up/up интерфейса Vlanif100 с адресом 192.168.100.254/24. В DHCP-пуле ap заняты 2 из 253 адресов, свободен 251, конфликтов нет. Контроллер обнаружил обе AP:

```
<AC1>display ap unauthorized record
Unauthorized AP record:
Total number: 2
--------------------------------------------------------------------------------
AP type: AP6050DN
AP SN: 210235448310C6381A4B
AP MAC address: 00e0-fc2f-1f00
AP IP address: 192.168.100.63
Record time: 2026-11-27 05:54:07
--------------------------------------------------------------------------------
AP type: AP6050DN
AP SN: 210235448310F849CF6B
AP MAC address: 00e0-fc87-2ce0
AP IP address: 192.168.100.134
Record time: 2026-11-27 05:53:58
```

На S3 MAC 00e0-fc2f-1f00 изучен на GE0/0/4, на S4 на GE0/0/4 изучен MAC 00e0-fc87-2ce0. Тем самым установлено соответствие AP1 и AP2. После регистрации и завершения инициализации обе точки доступа перешли в состояние nor:

```
<AC1>display ap all
Info: This operation may take a few seconds. Please wait for a moment.done.
Total AP information:
nor  : normal          [2]
ID  MAC            Name Group     IP              Type      State STA Uptime
0   00e0-fc2f-1f00 ap1  ap-group1 192.168.100.63  AP6050DN  nor   3   5M:41S
1   00e0-fc87-2ce0 ap2  ap-group1 192.168.100.134 AP6050DN  nor   3   6M:43S
Total: 2
```

== Проверка беспроводной сети

```
<AC1>display vap all
WID : WLAN ID
AP ID AP name RfID WID BSSID          Status Auth type    STA SSID
0     ap1     0    1   00E0-FC2F-1F00 ON     WPA/WPA2-PSK 0   HCIA-WLAN
0     ap1     1    1   00E0-FC2F-1F10 ON     WPA/WPA2-PSK 3   HCIA-WLAN
1     ap2     0    1   00E0-FC87-2CE0 ON     WPA/WPA2-PSK 0   HCIA-WLAN
1     ap2     1    1   00E0-FC87-2CF0 ON     WPA/WPA2-PSK 3   HCIA-WLAN
Total: 4
```

Все четыре VAP находятся в состоянии ON. На каждом радиомодуле 1 зарегистрировано по три клиента; радиомодули 0 активны, но не обслуживают клиентов.

```
<AC1>display station all
STA MAC        AP ID Ap name Rf/WLAN Band Type Rx/Tx RSSI VLAN IP address
5489-9822-4007 1     ap2     1/1     5G   11a  0/0   -    101  192.168.101.250
5489-9855-5903 0     ap1     1/1     5G   11a  0/0   -    101  192.168.101.253
5489-9861-2afb 0     ap1     1/1     5G   11a  0/0   -    101  192.168.101.251
5489-98cf-7b0f 1     ap2     1/1     5G   11a  0/0   -    101  192.168.101.248
5489-98dd-38e6 1     ap2     1/1     5G   11a  0/0   -    101  192.168.101.249
5489-98df-66e7 0     ap1     1/1     5G   11a  0/0   -    101  192.168.101.252
Total: 6 2.4G: 0 5G: 6
```

Все шесть строк относятся к SSID HCIA-WLAN, VLAN 101 и диапазону 5 ГГц. Адреса распределены от 192.168.101.248 до 192.168.101.253. Имена отдельных STA не сопоставлялись с их MAC-адресами, поэтому на рисунке клиенты идентифицированы по последнему октету IP.

```
<S1>display ip pool name sta
  Pool-name      : sta
  Pool-No        : 0
  Lease          : 1 Days 0 Hours 0 Minutes
  Position       : Local           Status           : Unlocked
  Gateway-0      : 192.168.101.254
  Mask           : 255.255.255.0
         Start           End     Total Used Idle(Expired) Conflict Disable
   192.168.101.1 192.168.101.254   253   6    247(0)        0        0
```

DHCP-пул sta содержит шесть занятых адресов, 247 свободных; конфликтов нет. Шлюз — 192.168.101.254, маска — 255.255.255.0.

== Проверка IP-связности

На STA1 выполнена проверка доступности шлюза S1:

```
STA>ping 192.168.101.254
Ping 192.168.101.254: 32 data bytes, Press Ctrl_C to break
From 192.168.101.254: bytes=32 seq=1 ttl=255 time=157 ms
From 192.168.101.254: bytes=32 seq=2 ttl=255 time=140 ms
From 192.168.101.254: bytes=32 seq=3 ttl=255 time=125 ms
--- 192.168.101.254 ping statistics ---
  3 packet(s) transmitted
  3 packet(s) received
  0.00% packet loss
  round-trip min/avg/max = 125/140/157 ms
```

На STA6 выполнена проверка доступности LoopBack0 на S1:

```
STA>ping 10.0.1.1
Ping 10.0.1.1: 32 data bytes, Press Ctrl_C to break
From 10.0.1.1: bytes=32 seq=1 ttl=255 time=172 ms
From 10.0.1.1: bytes=32 seq=2 ttl=255 time=157 ms
From 10.0.1.1: bytes=32 seq=3 ttl=255 time=141 ms
--- 10.0.1.1 ping statistics ---
  3 packet(s) transmitted
  3 packet(s) received
  0.00% packet loss
  round-trip min/avg/max = 141/156/172 ms
```

#figure(table(columns: (1.5fr, 1fr, 1fr), inset: 5pt,
  table.header([*Показатель*], [*STA1 → шлюз*], [*STA6 → LoopBack0*]),
  [Отправлено / получено], [3 / 3], [3 / 3],
  [Потери], [0 %], [0 %],
  [Min / Avg / Max, мс], [125 / 140 / 157], [141 / 156 / 172],
), caption: [Результаты ICMP-проверок])

Обе серии ICMP-запросов завершились без потерь. Доступность LoopBack0 подтверждает выполнение требования раздела 6.3 методических указаний.

= Ответы на контрольные вопросы

== Влияние запрета VLAN 101 на порту контроллера

В режиме direct-forward запрет VLAN 101 на порту AC, соединённом с S1, не препятствует доступу STA к S1: пользовательский трафик следует по пути STA — AP — S3/S4 — S1. Контроллер передаёт управляющие сообщения через VLAN 100. При этом VLAN 101 должна сохраняться на всех звеньях непосредственного пути пользовательских данных.

При переходе на tunnel-forward пользовательские кадры передаются в CAPWAP-туннеле от AP до AC. Контроллер снимает инкапсуляцию и передаёт трафик в сервисную VLAN 101. В рассматриваемой топологии запрет VLAN 101 на соединении AC — S1 препятствует передаче клиентского трафика к DHCP-серверу и шлюзу S1, если нет альтернативного пути.

== Назначение разных VLAN для клиентов AP1 и AP2

На AC необходимо создать второй профиль VAP, указать в нём другую сервисную VLAN (например, 102), создать вторую группу AP и привязать к ней этот VAP. AP2 переводится во вторую группу, а AP1 остаётся в ap-group1. Профили безопасности и SSID могут быть общими. Для полноценной связи VLAN 102 также создаётся на коммутаторах по соответствующему пути; на S1 настраиваются Vlanif102 и отдельный DHCP-пул, например 192.168.102.0/24. Эти изменения являются отдельным вариантом конфигурации и не входят в основную топологию.

= Вывод

В eNSP реализована беспроводная локальная сеть WLAN с централизованным управлением двумя Fit AP, MAC-аутентификацией точек доступа и защитой WPA/WPA2-PSK с AES. Управляющий и пользовательский трафик разделены посредством VLAN 100 и 101, адреса выдаются отдельными DHCP-пулами на AC1 и S1. Обе AP находятся в состоянии normal, все четыре VAP активны, шесть беспроводных станций подключены и получили IP-адреса. Проверки доступности шлюза и интерфейса LoopBack0 завершились без потерь ICMP-пакетов. Цель лабораторной работы достигнута.

= Источник

Huawei. Руководство по выполнению лабораторных работ для подготовки к сертификации HCIA-Datacom. Раздел 6 «Создание WLAN», с. 112–124 (файл `lab5_task.pdf`).
