"""Self-hosted Streamlit UI for pdf2md.

Expects pdf2md.exe and yolo26n-doclaynet_ncnn_model/ in the same directory.
"""
from __future__ import annotations

import io
import os
import re
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

import streamlit as st

ROOT = Path(__file__).resolve().parent
IMG_RE = re.compile(r"(!\[([^\]]*)\]\(([^)]+)\))")


def convert(bin_path: Path, model_dir: Path, pdf: Path, md: Path, assets: Path) -> None:
    cmd = [
        str(bin_path),
        str(pdf),
        str(md),
        "--asset-dir",
        str(assets),
        "--model-dir",
        str(model_dir),
    ]
    proc = subprocess.Popen(
        cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
    )
    assert proc.stdout is not None
    lines: list[str] = []
    output = st.empty()
    for line in iter(proc.stdout.readline, ""):
        line = line.rstrip("\n")
        if line:
            lines.append(line)
            output.code("\n".join(lines[-5:]), language="")
    proc.wait()
    if proc.returncode != 0:
        err = proc.stderr.read() if proc.stderr else ""
        raise subprocess.CalledProcessError(proc.returncode, proc.args, stderr=err)


def render(md: str, md_dir: Path) -> None:
    for text, alt, rel in IMG_RE.findall(md):
        before, _, md = md.partition(text)
        if before.strip():
            st.markdown(before)
        img = (md_dir / rel).resolve()
        if img.exists():
            st.image(str(img), caption=alt or None)
    if md.strip():
        st.markdown(md)


def main() -> None:
    bin_path = Path(os.environ.get("PDF2MD_BIN", ROOT / "pdf2md.exe")).resolve()
    model_dir = Path(
        os.environ.get("PDF2MD_MODEL_DIR", ROOT / "yolo26n-doclaynet_ncnn_model")
    ).resolve()

    st.set_page_config(page_title="PDF → Markdown", page_icon="📄", layout="centered")
    st.title("📄 PDF → Markdown")

    if not bin_path.exists():
        st.error(f"pdf2md binary not found: {bin_path}")
        return

    uploaded = st.file_uploader("Выберите PDF", type=["pdf"])
    if not uploaded:
        st.info("Загрузите PDF-файл для конвертации")
        return

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        pdf = tmp / uploaded.name
        pdf.write_bytes(uploaded.read())
        md = tmp / "output.md"

        with st.status("⏳ Конвертация...", expanded=True) as status:
            try:
                convert(bin_path, model_dir, pdf, md, tmp / "assets")
                status.update(label="✅ Готово", state="complete")
            except subprocess.CalledProcessError as e:
                st.error(f"Ошибка конвертации:\n```\n{e.stderr}\n```")
                return

        if not md.exists():
            st.error("Markdown не был создан")
            return

        content = md.read_text("utf-8")
        imgs = sorted({m.group(3) for m in IMG_RE.finditer(content)})
        name = f"{uploaded.name.rsplit('.', 1)[0]}.md"

        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
            zf.writestr(name, content.encode("utf-8"))
            for rel in imgs:
                p = (tmp / rel).resolve()
                if p.exists():
                    zf.write(p, rel)

        st.divider()
        tab1, tab2 = st.tabs(["📝 Предпросмотр", "📄 Markdown"])
        with tab1:
            render(content, tmp)
        with tab2:
            st.code(content, language="markdown")

        col1, col2 = st.columns(2)
        with col1:
            st.download_button(
                "⬇️ Скачать .md", content, name, "text/markdown", use_container_width=True
            )
        with col2:
            st.download_button(
                "📦 Скачать .zip (с картинками)",
                buf.getvalue(),
                f"{name}.zip",
                "application/zip",
                use_container_width=True,
            )


if __name__ == "__main__":
    main()
