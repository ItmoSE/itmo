#set document(title: "Лабораторная работа № 3", author: "Молчанов Фёдор Денисович")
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
#show raw.where(block: true): set text(size: 7.5pt)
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
  #text(weight: "bold")[По лабораторной работе № 3]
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
#set heading(numbering: "1.")

= Цель работы

Изучить настройку локального механизма AAA (Authentication, Authorization, Accounting) на оборудовании Huawei, создание схем аутентификации и авторизации, привязку схем к домену, создание локального пользователя и организацию удалённого доступа к маршрутизатору по протоколу Telnet.

Задание соответствует лабораторной работе 4.2 «Настройка локального механизма AAA» руководства HCIA-Datacom (с. 87–91).

= Топология сети

В качестве клиента используется маршрутизатор R1, а в качестве сервера Telnet и локального AAA — R2. Устройства соединены напрямую через интерфейсы GigabitEthernet0/0/0 и находятся в одной IP-подсети. В используемой модели маршрутизатора выбран порт GE0/0/0 вместо GE0/0/3, указанного в методическом пособии. IP-адреса и логика соединения сохранены.

#figure(
  image("topology.svg", width: 100%),
  caption: [Топология лабораторного стенда (по рис. 4-2 методического пособия)],
)

#figure(
  table(
    columns: (auto, 1fr, 1fr, auto),
    inset: 6pt,
    align: left + horizon,
    table.header([*Устройство*], [*Интерфейс*], [*IPv4-адрес*], [*Маска*]),
    [R1], [GE0/0/0], [10.0.12.1], [255.255.255.0],
    [R2], [GE0/0/0], [10.0.12.2], [255.255.255.0],
  ),
  caption: [Адресация интерфейсов],
)

= Ход работы

== Настройка маршрутизатора R1

Маршрутизатору R1 назначается имя и IP-адрес физического интерфейса. Дополнительные маршруты не требуются, так как оба устройства принадлежат одной непосредственно подключённой сети.

```text
system-view
sysname R1
interface GigabitEthernet0/0/0
ip address 10.0.12.1 24
undo shutdown
quit
return
```

#pagebreak()
== Настройка маршрутизатора R2

На R2 назначается IP-адрес, создаются схемы локальной аутентификации и авторизации `datacom`, затем обе схемы привязываются к одноимённому домену. Создаётся локальный пользователь `hcia@datacom` с паролем `HCIA-Datacom`, типом доступа Telnet и уровнем полномочий 3.

Для удалённого доступа включается сервер Telnet и на виртуальных терминальных линиях VTY 0–4 устанавливается режим аутентификации AAA. Команда `protocol inbound telnet` явно разрешает входящий Telnet на данных линиях.

```text
system-view
sysname R2
interface GigabitEthernet0/0/0
ip address 10.0.12.2 24
undo shutdown
quit
aaa
authentication-scheme datacom
authentication-mode local
quit
authorization-scheme datacom
authorization-mode local
quit
domain datacom
authentication-scheme datacom
authorization-scheme datacom
quit
local-user hcia@datacom password cipher HCIA-Datacom
local-user hcia@datacom service-type telnet
local-user hcia@datacom privilege level 3
quit
telnet server enable
user-interface vty 0 4
authentication-mode aaa
protocol inbound telnet
quit
return
```

При входе с именем `hcia@datacom` устройство определяет домен по части имени после символа `@` и применяет назначенные этому домену схемы. Аутентификация выполняется по локальной базе пользователей, а авторизация определяет разрешённые действия. В данной работе отдельный учёт сеансов AAA не настраивается.

Для сохранения конфигурации используется команда `save` в пользовательском режиме.

#pagebreak()
= Проверка работоспособности

Диагностика выполняется после завершения настройки обоих маршрутизаторов.

== Проверка состояния интерфейсов

Команда `display ip interface brief` на R1 и R2 позволяет проверить назначенные IP-адреса и состояние интерфейсов GE0/0/0.

*Маршрутизатор R1.*

```text
<R1>display ip interface brief
*down: administratively down
^down: standby
(l): loopback
(s): spoofing
The number of interface that is UP in Physical is 2
The number of interface that is DOWN in Physical is 2
The number of interface that is UP in Protocol is 2
The number of interface that is DOWN in Protocol is 2

Interface                         IP Address/Mask      Physical   Protocol
GigabitEthernet0/0/0              10.0.12.1/24         up         up
GigabitEthernet0/0/1              unassigned           down       down
GigabitEthernet0/0/2              unassigned           down       down
NULL0                             unassigned           up         up(s)
```

*Маршрутизатор R2.*

```text
<R2>display ip interface brief
*down: administratively down
^down: standby
(l): loopback
(s): spoofing
The number of interface that is UP in Physical is 2
The number of interface that is DOWN in Physical is 2
The number of interface that is UP in Protocol is 2
The number of interface that is DOWN in Protocol is 2

Interface                         IP Address/Mask      Physical   Protocol
GigabitEthernet0/0/0              10.0.12.2/24         up         up
GigabitEthernet0/0/1              unassigned           down       down
GigabitEthernet0/0/2              unassigned           down       down
NULL0                             unassigned           up         up(s)
```

На обоих маршрутизаторах интерфейс GE0/0/0 имеет заданный IPv4-адрес и находится в состоянии `up/up`. Неиспользуемые физические интерфейсы находятся в состоянии `down/down`.

#pagebreak()
== Проверка IP-связности

На R1 команда `ping 10.0.12.2` используется для проверки доступности маршрутизатора R2 по протоколу ICMP.

```text
<R1>ping 10.0.12.2
  PING 10.0.12.2: 56  data bytes, press CTRL_C to break
    Reply from 10.0.12.2: bytes=56 Sequence=1 ttl=255 time=270 ms
    Reply from 10.0.12.2: bytes=56 Sequence=2 ttl=255 time=40 ms
    Reply from 10.0.12.2: bytes=56 Sequence=3 ttl=255 time=20 ms
    Reply from 10.0.12.2: bytes=56 Sequence=4 ttl=255 time=30 ms
    Reply from 10.0.12.2: bytes=56 Sequence=5 ttl=255 time=20 ms

  --- 10.0.12.2 ping statistics ---
    5 packet(s) transmitted
    5 packet(s) received
    0.00% packet loss
    round-trip min/avg/max = 20/76/270 ms
```

Все пять запросов получили ответ. Потери составили 0 %, минимальная, средняя и максимальная задержки — 20, 76 и 270 мс соответственно. Связность между устройствами подтверждена.

== Проверка удалённой аутентификации

Для удалённого входа с R1 на R2 используется команда `telnet 10.0.12.2` и учётная запись `hcia@datacom`. Успешность входа проверена со стороны сервера по активному сеансу VTY, приведённому далее.

== Проверка активного сеанса

На локальной консоли R2 команда `display users` позволяет проверить наличие активного сеанса Telnet, адрес клиента и статус аутентификации.

```text
<R2>display users
  User-Intf    Delay    Type   Network Address     AuthenStatus    AuthorcmdFlag
+ 0   CON 0   00:00:00                                   pass
  Username : Unspecified

  129 VTY 0   00:00:12  TEL    10.0.12.1                 pass
  Username : hcia@datacom
```

В списке отображается активный сеанс `VTY 0` типа `TEL` с IP-адресом источника `10.0.12.1`. Имя пользователя — `hcia@datacom`, статус аутентификации — `pass`. Это подтверждает успешный удалённый вход через локальный механизм AAA. Запись `CON 0` относится к локальной консоли.

#pagebreak()
== Проверка итоговой конфигурации R2

Ниже приведён фрагмент фактического вывода `display current-configuration`, содержащий настройки AAA, интерфейса и VTY. Служебные разделы опущены, шифротексты паролей скрыты.

```text
<R2>display current-configuration
[V200R003C00]
#
 sysname R2
#
aaa
 authentication-scheme default
 authentication-scheme datacom
 authorization-scheme default
 authorization-scheme datacom
 accounting-scheme default
 domain default
 domain default_admin
 domain datacom
  authentication-scheme datacom
  authorization-scheme datacom
 local-user admin password cipher [hidden]
 local-user admin service-type http
 local-user hcia@datacom password cipher [hidden]
 local-user hcia@datacom privilege level 3
 local-user hcia@datacom service-type telnet
#
interface GigabitEthernet0/0/0
 ip address 10.0.12.2 255.255.255.0
#
user-interface con 0
 authentication-mode password
user-interface vty 0 4
 authentication-mode aaa
user-interface vty 16 20
#
return
```

В конфигурации VRP V200R003C00 присутствуют схемы `datacom`, их привязка к домену, локальный пользователь с уровнем 3 и типом доступа Telnet, а также режим AAA на VTY 0–4. Явные параметры, совпадающие с настройками по умолчанию, могут отсутствовать в отображаемой конфигурации. Доступность Telnet подтверждается активным сеансом.

= Вывод

В ходе лабораторной работы настроен локальный механизм AAA для управления удалённым доступом к маршрутизатору Huawei. Созданы схемы аутентификации и авторизации и выполнена их привязка к домену `datacom`. Настроен пользователь `hcia@datacom` с уровнем полномочий 3 и доступом по Telnet. Проверка IP-связности показала отсутствие потерь пакетов. Активный сеанс VTY 0 с адреса 10.0.12.1 и статусом `pass` подтвердил успешную аутентификацию. Цель работы достигнута.

Локальный AAA позволяет управлять доступом к устройству без отдельного сервера аутентификации. Telnet используется в изолированном лабораторном стенде согласно заданию; в реальных сетях предпочтительно использовать SSH, поскольку Telnet передаёт данные без шифрования.

= Источник

Huawei. Руководство по выполнению лабораторных работ для подготовки к сертификации HCIA-Datacom. Раздел 4.2 «Лабораторная работа 2. Настройка локального механизма AAA», с. 87–91 (файл `lab3_task.pdf`).
