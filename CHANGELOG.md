# Changelog

Формат — [Keep a Changelog](https://keepachangelog.com/ru/1.1.0/),
версии — [SemVer](https://semver.org/lang/ru/).

## [Unreleased]

### Fixed

- `install.ps1` больше не падает при установке прямо в распакованный каталог
  репозитория (`-InstallDir` равен папке скрипта): `Copy-Item` не копирует файл
  самого в себя.
- README внутри бандла переименован в `BUNDLE-README.md`, чтобы распаковка не
  перезаписывала README репозитория.

## [1.0.0] - 2026-12-05

Первый релиз локальной сборки pdf2md для Windows x64.

### Added

- `pdf2md.exe` (Windows x64) и модель `yolo26n-doclaynet_ncnn_model` в ассетах релиза.
- `install.ps1` — установка под ключ: скачивание бандла из релиза, проверка SHA256,
  создание venv и установка Streamlit.
- `convert.ps1` — обёртка над CLI, которая всегда передаёт абсолютный ASCII-путь к
  модели и умеет считать путь результата по умолчанию.
- `pdf2md-convert.cmd` — конвертация перетаскиванием PDF на файл.
- `start-ui.cmd` и `app.py` — локальный веб-интерфейс: предпросмотр Markdown,
  просмотр исходника, скачивание `.md` и `.zip` с картинками.
- `docs/ui-converted.png` — скриншот интерфейса.
- README с описанием параметров, ограничений и известной проблемы с кириллицей
  в путях к модели.

### Known issues

- NCNN не открывает `model.ncnn.param` по путям с не-ASCII символами: каталог
  установки должен быть без кириллицы (`%LOCALAPPDATA%\pdf2md` подходит).
- Таблицы экспортируются как PNG-фрагменты, а не как Markdown-таблицы — это
  поведение upstream.

[Unreleased]: https://github.com/Danya300/pdf2md/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/Danya300/pdf2md/releases/tag/v1.0.0
