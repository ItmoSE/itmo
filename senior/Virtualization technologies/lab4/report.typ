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
  по дисциплине Технологии виртуализации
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
  Белозубов А.В.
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

= Цель и среда

Цель работы — освоить управление системными контейнерами LXD: их создание, запуск, настройку ресурсов, сети и хранилища, а также размещение веб-приложений.

Работа выполнена на Arch Linux с ядром `7.2.9-arch1-1`. LXD установлен нативным пакетом Arch (`lxd 6.9-1`), а не Snap. Демон запускался по сокету systemd.

```text
$ pacman -Q lxd
lxd 6.9-1
$ lxc version
Client version: 6.9
Server version: 6.9
```

После добавления пользователя в группу `lxd` доступ к сокету заработал без `sudo`. Для запуска непривилегированных контейнеров настроены диапазоны subordinate UID/GID для служебного пользователя LXD:

```text
/etc/subuid:root:1000000:1000000000
/etc/subgid:root:1000000:1000000000
```

= Часть 1. Основы LXC/LXD

Выполнена инициализация LXD без кластеризации. Создан Btrfs-пул `My_Molchanov_Fyodor_fs` размером 5 GiB на loop-устройстве и мост `lxdbr0` с IPv4 NAT; IPv6 и удалённый доступ отключены. Профиль `default` подключает контейнеры к мосту и использует созданный пул для корневой файловой системы.

```text
driver: btrfs
size: 5GiB
source: /var/lib/lxd/disks/My_Molchanov_Fyodor_fs.img

name: lxdbr0
ipv4.address: 10.204.144.1/24
ipv4.nat: "true"
ipv6.address: none
```

```text
$ sudo lxc storage list
| My_Molchanov_Fyodor_fs | btrfs | /var/lib/lxd/disks/My_Molchanov_Fyodor_fs.img | | 1 | CREATED |
$ sudo lxc network show lxdbr0
name: lxdbr0
managed: true
status: Created
$ sudo lxc profile show default
name: default
description: Default LXD profile
```

#illustration("screens/01_initial_setup.png", [Пул хранения и параметры сети после инициализации LXD.])

Созданы контейнеры `Apache`, `Chrome` и `MC`. Запущены `Apache` и `MC`; затем `MC` остановлен и удалён. `Chrome` оставлен остановленным. Выводы команд показывают проверку IP-адресов, фильтрацию остановленных экземпляров и их типа.

```text
$ lxc init ubuntu:24.04 Apache
Creating Apache
$ lxc init ubuntu:24.04 Chrome
Creating Chrome
$ lxc init ubuntu:24.04 MC
Creating MC
$ lxc start Apache
$ lxc start MC

$ lxc list
| Apache | RUNNING | 10.204.144.119 (eth0) |      | CONTAINER | 0 |
| Chrome | STOPPED |                       |      | CONTAINER | 0 |

$ lxc list status=STOPPED
| Chrome | STOPPED |      |      | CONTAINER | 0 |

$ lxc list -c 4
| 10.204.144.119 (eth0) |
| 10.204.144.235 (eth0) |

$ lxc list -c t
| CONTAINER |

$ lxc stop MC
$ lxc delete MC
```

#illustration("screens/02_part1_containers.png", [Списки контейнеров и IP-адресов; `MC` удалён, `Chrome` остановлен.])

= Часть 2. Конфигурация и ограничения ресурсов

Созданы и запущены `Big`, `Medium` и `Small`. Для `Big` установлены два CPU и лимит памяти 300 MiB. Ограничение подтверждено из контейнера через `free`.

```text
$ lxc launch ubuntu:24.04 Big
Launching Big
$ lxc launch ubuntu:24.04 Medium
Launching Medium
$ lxc launch ubuntu:24.04 Small
Launching Small

$ lxc info Big
Name: Big
Status: RUNNING
Architecture: x86_64
$ lxc info Medium
Name: Medium
Status: RUNNING
Architecture: x86_64
$ lxc info Small
Name: Small
Status: RUNNING
Architecture: x86_64

$ lxc config show Big --expanded
limits.cpu: "2"
limits.memory: 300MiB

$ lxc stop Big
$ lxc config set Big limits.cpu=2 limits.memory=300MiB
$ lxc start Big
$ lxc exec Big -- free -h
               total        used        free      shared  buff/cache   available
Mem:           300Mi        12Mi       287Mi        16Ki       420Ki       287Mi
Swap:             0B          0B          0B
```

Для `Medium` установлен лимит 200 MiB. Для проверки использованы `top` и значение `memory.max` в cgroup v2: `209715200` байт соответствует 200 MiB. Для `Small` последовательно задавались 150 и 800 MiB.

```text
$ lxc config get Medium limits.memory
200MiB
$ lxc exec Medium -- cat /sys/fs/cgroup/memory.max
209715200

$ lxc config set Small limits.memory=150MiB
$ lxc exec Small -- cat /sys/fs/cgroup/memory.max
157286400
$ lxc config set Small limits.memory=800MiB
$ lxc exec Small -- cat /sys/fs/cgroup/memory.max
838860800
```

#illustration("screens/03_medium_memory_limit.png", [Для `Medium` лимит 200 MiB отображается в `top` и подтверждается cgroup.])

#illustration("screens/04_small_memory_limit.png", [Для `Small` проверено изменение лимита до 800 MiB.])

Контейнеру `Small` задано описание, после чего он остановлен и переименован в `BigBig`.

```text
$ lxc config set Small description="Контейнер для проверки ограничений памяти" --property
$ lxc list -c nd
| Small | Контейнер для проверки ограничений памяти |

$ lxc stop Small
$ lxc move Small BigBig
$ lxc list
| Big    | RUNNING | 10.204.144.207 (eth0) |      | CONTAINER | 0 |
| BigBig | STOPPED |                       |      | CONTAINER | 0 |
```

= Часть 3. Практическое применение

В формулировке задания указано создать четыре контейнера, но перечислены только три имени: `Apache`, `NextCloud`, `MC`. Контейнер `Apache` уже создан в части 1; он использован повторно, дополнительно запущены `NextCloud` и `MC`. Для трёх сервисных контейнеров установлен лимит 500 MiB.

```text
$ lxc launch ubuntu:24.04 NextCloud
Launching NextCloud
$ lxc launch ubuntu:24.04 MC
Launching MC

$ lxc config set Apache limits.memory=500MiB
$ lxc config set NextCloud limits.memory=500MiB
$ lxc config set MC limits.memory=500MiB

$ lxc config get Apache limits.memory
500MiB
$ lxc config get NextCloud limits.memory
500MiB
$ lxc config get MC limits.memory
500MiB
```

В контейнере `Apache` установлен Apache2, создана HTML-страница с ФИО. Служба активна, синтаксис конфигурации корректен. Страница открывается по IP контейнера `10.204.144.119`.

```text
$ lxc exec Apache -- systemctl status apache2 --no-pager
Active: active (running)
$ lxc exec Apache -- apache2ctl -t
Syntax OK
```

#illustration("screens/05_apache_page.png", [Страница Apache2 с ФИО и адрес контейнера в браузере.])
#illustration("screens/06_apache_page_and_instances.png", [Страница Apache и список контейнеров с IP-адресами.])

В контейнере `NextCloud` установлены Apache2, MariaDB и PHP. Созданы база `nextcloud` и пользователь базы с необходимыми правами. Проброс выполнен proxy-устройством: порт хоста `127.0.0.1:8080` направляется на порт 80 контейнера. Через веб-мастер завершена установка; после авторизации открылась панель Nextcloud.

```text
$ lxc config device add NextCloud web8080 proxy listen=tcp:127.0.0.1:8080 connect=tcp:0.0.0.0:80 bind=host
Device web8080 added to NextCloud

$ lxc exec NextCloud -- systemctl is-active apache2 mariadb
active
active
$ lxc exec NextCloud -- php -v
PHP 8.3.6 (cli) (built: Oct 19 2026 15:16:58) (NTS)
```

Панель доступна на хосте по `http://127.0.0.1:8080`. Пароль базы данных в отчёт не включён.

#illustration("screens/07_nextcloud_installation.png", [Мастер установки Nextcloud и проверка конфигурации Apache (`Syntax OK`).])
#illustration("screens/08_nextcloud_dashboard.png", [Панель Nextcloud после завершения установки и входа.])

В `MC` установлен Midnight Commander и запущен интерактивный двухпанельный текстовый интерфейс. Терминальный файловый менеджер не является графическим приложением, но предоставляет полноэкранный интерфейс в терминале.

#illustration("screens/09_midnight_commander.png", [Midnight Commander запущен в контейнере `MC`.])

В установленном нативном пакете Arch веб-интерфейс LXD отсутствует: при открытии `https://127.0.0.1:8443/ui/` сервер сообщил `The UI is not available in this installation of LXD`. Поэтому требование создания экземпляра через UI заменено созданием через CLI; HTTPS API после проверки отключён.

```text
$ lxc config unset core.https_address
$ lxc launch ubuntu:24.04 UI-Test
Launching UI-Test
```

#illustration("screens/10_lxd_ui_unavailable.png", [Сообщение об отсутствии LXD UI в данной установке.])

Веб-интерфейс обычно предоставляет визуальное управление экземплярами и настройками, однако не покрывает весь функционал CLI. В данной работе сравнить конкретные функции UI на Arch не удалось, поскольку фронтенд не входит в установленную сборку.

= Контрольные вопросы

1. *Контейнер и виртуальная машина.* Контейнер изолирует процессы средствами ядра хоста и использует общее ядро; виртуальная машина запускает гостевую ОС на виртуальном оборудовании. Контейнеры обычно требуют меньше ресурсов и позволяют разместить больше изолированных сред на одном узле.

2. *`chroot`, namespaces и cgroups.* `chroot` меняет видимый процессу корень файловой системы, но сам по себе не обеспечивает полноценную изоляцию. Namespaces разделяют представление PID, сети, монтирований, пользователей и других ресурсов; cgroups учитывают и ограничивают потребление CPU, памяти и I/O.

3. *LXC и LXD.* LXC предоставляет низкоуровневые средства запуска и управления Linux-контейнерами. LXD — управляющий демон и API поверх системных контейнеров и виртуальных машин; клиент `lxc` обращается к нему по Unix-сокету или REST API. Образы загружаются с удалённых серверов и используются как основа экземпляров.

4. *Архитектура LXD.* Клиент `lxc` передаёт запросы демону LXD через REST API; локально используется Unix-сокет. Демон хранит конфигурацию и состояние в базе данных и управляет хранилищем, сетью и жизненным циклом экземпляров. В кластере конфигурация охватывает несколько узлов; UI является дополнительным клиентом API.

5. *Системные и прикладные контейнеры; LXD и Docker.* Системный контейнер может запускать полноценную пользовательскую ОС с init-системой и несколькими службами. Прикладной контейнер обычно предназначен для одного приложения и его зависимостей; Docker ориентирован на такой сценарий, а LXD — на долговременные системные среды и VM.

6. *Хранилище LXD.* Пул объединяет физический или файловый ресурс, управляемый драйвером (например, Btrfs, ZFS, LVM или `dir`). На пулах размещаются корневые диски экземпляров, образы и отдельные тома; снимки фиксируют состояние, копирование создаёт отдельный экземпляр или том.

7. *Сеть LXD.* Управляемый bridge соединяет контейнеры с виртуальной сетью; DHCP выдаёт адреса, DNS разрешает имена, NAT обеспечивает исходящий доступ. Proxy-устройство перенаправляет соединение между адресом и портом хоста и портом экземпляра.

8. *Профили и конфигурация.* Профиль `default` задаёт общие настройки и устройства, наследуемые экземплярами. Настройки конкретного экземпляра могут дополнять или переопределять профиль; ресурсы задаются параметрами вроде `limits.cpu` и `limits.memory`. Часть параметров можно изменить без остановки, для других требуется остановка.

9. *Безопасность контейнеров.* Непривилегированный контейнер сопоставляет идентификаторы пользователей с отдельным диапазоном UID/GID хоста через user namespaces. Namespaces, cgroups и дополнительные механизмы ядра ограничивают видимость и действия процессов, но контейнеры используют ядро хоста и поэтому имеют иную границу изоляции, чем VM.

= Вывод

Созданы и настроены LXD-контейнеры, проверены Btrfs-хранилище и bridge-сеть, установлены ограничения CPU и памяти, запущены Apache2, Nextcloud и Midnight Commander. Проброс порта Nextcloud и доступ к веб-панели проверены. Единственное отступление от задания — отсутствие LXD UI в нативной Arch-сборке; вместо управления через UI контейнер `UI-Test` создан через CLI.
