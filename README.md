# pdf2md · локальная сборка для Windows

[![Release](https://img.shields.io/github/v/release/Danya300/pdf2md?label=release)](https://github.com/Danya300/pdf2md/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Windows%20x64-0078d7.svg)](#требования)

Готовая к запуску сборка [deepdiy/pdf2md](https://github.com/deepdiy/pdf2md) для Windows:
**PDF → Markdown с сохранением структуры документа** (заголовки, таблицы, формулы,
списки, подписи, колонтитулы) на базе DocLayoutNet (YOLO) + NCNN + MuPDF.

Ничего компилировать не нужно: бинарник и модель лежат в
[релизе](https://github.com/Danya300/pdf2md/releases/latest), установка — один скрипт.
Есть CLI и локальный веб-интерфейс.

![Веб-интерфейс pdf2md после конвертации](docs/ui-converted.png)

## Содержание

- [Что внутри](#что-внутри)
- [Требования](#требования)
- [Установка](#установка)
- [CLI](#cli)
- [Веб-интерфейс](#веб-интерфейс)
- [Важно: кириллица в путях](#важно-кириллица-в-путях)
- [Скорость](#скорость)
- [Структура репозитория](#структура-репозитория)
- [Благодарности и лицензия](#благодарности-и-лицензия)

## Что внутри

| Компонент | Описание |
|---|---|
| `pdf2md.exe` | Бинарник pdf2md (Windows x64), из `dist/pdf2md-win10-x64.exe` upstream |
| `yolo26n-doclaynet_ncnn_model/` | Модель DocLayoutNet в формате NCNN |
| `convert.ps1` | Обёртка над CLI: сама подставляет абсолютный `--model-dir` |
| `pdf2md-convert.cmd` | Перетащите PDF на файл — получите `.md` рядом с исходником |
| `app.py` + `start-ui.cmd` | Локальный веб-интерфейс на Streamlit |
| `install.ps1` | Установка «под ключ»: скачивает релиз, ставит окружение |

Что умеет конвертер:

- **layout-aware Markdown** — понимает структуру страницы, а не просто текст;
- **картинки и таблицы** — вырезаются в отдельные PNG рядом с `.md`;
- **чистый вывод** — без переносов строк внутри абзацев, в правильном порядке чтения;
- **быстро** — доли секунды на многостраничный документ на обычном ПК.

## Требования

| Что | Версия |
|---|---|
| ОС | Windows 10/11, x64 |
| PowerShell | 5.1+ |
| Python (только для веб-интерфейса) | 3.10+ |
| Интернет | нужен при установке, дальше — нет |

## Установка

```powershell
git clone https://github.com/Danya300/pdf2md.git
cd pdf2md
.\install.ps1
```

Скрипт по умолчанию ставит всё в `%LOCALAPPDATA%\pdf2md` — путь без кириллицы, это
важно (см. [ниже](#важно-кириллица-в-путях)). Другой каталог:

```powershell
.\install.ps1 -InstallDir "C:\tools\pdf2md"
```

Если PowerShell блокирует скрипты:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Обновление — тот же `install.ps1` с `-Force`:

```powershell
.\install.ps1 -Force
```

Можно поставить **прямо в скачанный каталог**, чтобы `convert.ps1` и
`start-ui.cmd` лежали рядом с исходниками (каталог должен быть без кириллицы):

```powershell
.\install.ps1 -InstallDir $PWD -Force
```

## CLI

```powershell
cd $env:LOCALAPPDATA\pdf2md

# результат рядом с исходным PDF: input.md + assets\
.\convert.ps1 "C:\docs\input.pdf"

# явный путь к результату
.\convert.ps1 "C:\docs\input.pdf" "C:\docs\out\input.md"

# параметры распознавания
.\convert.ps1 "C:\docs\input.pdf" "C:\docs\out\input.md" -DetectDpi 96 -AssetDpi 300 -Page 2
```

Или напрямую бинарником — тогда `--model-dir` обязателен и должен быть абсолютным:

```powershell
.\pdf2md.exe input.pdf out.md --asset-dir assets `
  --model-dir "$env:LOCALAPPDATA\pdf2md\yolo26n-doclaynet_ncnn_model"
```

### Параметры

| Параметр | По умолчанию | Описание |
|---|---|---|
| `input.pdf` | — | входной PDF |
| `output.md` | `<input>.md` | файл результата |
| `--asset-dir DIR` | `assets` рядом с `.md` | куда складывать картинки |
| `--model-dir PATH` | `./yolo26n-doclaynet_ncnn_model/` | каталог модели |
| `--detect-dpi N` | `72` | DPI для детекции layout |
| `--asset-dpi N` | `150` | DPI для вырезаемых картинок |
| `--page N` | все | обработать только одну страницу |
| `--export-page-image` | выкл. | сохранить страницу, поданную в детектор |

Excel- и Word-подобные таблицы выносятся как PNG-фрагменты рядом с `.md`; ссылки в
Markdown относительные, так что `.md` и `assets\` нужно переносить вместе.

## Веб-интерфейс

```powershell
cd $env:LOCALAPPDATA\pdf2md
.\start-ui.cmd
```

Откройте <http://127.0.0.1:8501>, загрузите PDF — получите:

- предпросмотр вёрстки с картинками;
- вкладку с исходным Markdown;
- скачивание `.md` и `.zip` (Markdown + все картинки).

Порт можно переопределить:

```powershell
.\.venv\Scripts\python.exe -m streamlit run app.py --server.port 8600
```

## Важно: кириллица в путях

NCNN открывает файл модели обычным `fopen`, а он на Windows не понимает UTF-8.
Если путь к модели содержит не-ASCII символы (например `C:\Users\Иван\...\1с\`),
получите:

```
fopen ...\yolo26n-doclaynet_ncnn_model\model.ncnn.param failed
Error: failed to load param: ...\model.ncnn.param
```

Правила:

1. **модель** должна лежать в пути без кириллицы (`%LOCALAPPDATA%\pdf2md` подходит);
2. **входной PDF** и **выходной `.md`** могут быть где угодно, включая кириллицу —
   проверено;
3. `convert.ps1` всегда передаёт абсолютный ASCII-путь к модели, поэтому запускать
   его можно из любого каталога;
4. прямой вызов `pdf2md.exe` без `--model-dir` берёт путь относительно текущего
   каталога — из папки с кириллицей это упадёт.

## Скорость

Замер на этом ПК (Windows, обычный десктоп): 4-страничный PDF, 0.2 МБ — **≈0.5 с**
вместе с загрузкой модели. Upstream заявляет работу на 1 vCPU / 1 ГБ RAM.

## Структура репозитория

```
.
├── README.md
├── LICENSE
├── .gitignore
├── CHANGELOG.md
├── install.ps1            установка: релиз + venv + streamlit
├── convert.ps1            CLI-обёртка
├── pdf2md-convert.cmd     drag & drop на PDF
├── start-ui.cmd           запуск веб-интерфейса
├── app.py                 Streamlit-приложение
└── docs/
    └── ui-converted.png   скриншот веб-интерфейса
```

Бинарники (`pdf2md.exe`, модель) намеренно **не** хранятся в git — они прикреплены
к [релизу](https://github.com/Danya300/pdf2md/releases):

| Asset | Что это |
|---|---|
| `pdf2md-win-x64.zip` | всё сразу: exe, модель, скрипты |
| `pdf2md-win-x64.exe` | только бинарник |
| `yolo26n-doclaynet_ncnn_model.zip` | только модель (NCNN) |
| `SHA256SUMS.txt` | контрольные суммы |

## Благодарности и лицензия

Вся заслуга в конвертере — [deepdiy/pdf2md](https://github.com/deepdiy/pdf2md)
(MIT, © 2026 deepdiy). Здесь только упаковка для Windows: скрипты запуска,
веб-интерфейс и релиз с бинарниками.

Код этого репозитория распространяется по MIT — см. [LICENSE](LICENSE);
уведомление об авторских правах upstream сохранено.
