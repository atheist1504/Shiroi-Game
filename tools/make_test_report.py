"""Sinh bảng kết quả kiểm thử cho báo cáo đồ án (docs/KET_QUA_KIEM_THU.md).

Đọc thư mục log mà tests/run_tests.ps1 in ở dòng cuối ("Logs: ..."), đếm PASS/FAIL của từng
file test như run_tests.ps1, lấy dòng chú thích đầu file test làm mô tả.

    python tools/make_test_report.py <thư mục log> [ngày chạy]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PASS_RE = re.compile(r"^\s*(->\s*)?\[?PASS\b")
FAIL_RE = re.compile(r"^\s*(->\s*)?\[?FAIL\b")
ERROR_RE = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script")


def read_lines(path: Path) -> list[str]:
    if not path.exists():
        return []
    return path.read_text(encoding="utf-8", errors="replace").splitlines()


def describe(test_file: Path) -> str:
    parts = []
    for line in read_lines(test_file)[:8]:
        line = line.strip()
        if line.startswith("#"):
            parts.append(line.lstrip("# ").strip())
        elif parts:
            break
    text = " ".join(parts) or "—"
    text = text.replace("|", "/")
    return text if len(text) <= 160 else text[:157].rstrip() + "..."


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    log_dir = Path(sys.argv[1])
    run_date = sys.argv[2] if len(sys.argv) > 2 else ""
    rows = []
    total_pass = total_fail = ok_files = 0
    for test_file in sorted((ROOT / "tests").glob("test_*.gd")):
        lines = read_lines(log_dir / f"{test_file.stem}.out") + read_lines(log_dir / f"{test_file.stem}.err")
        if not lines:
            continue
        passes = sum(1 for line in lines if PASS_RE.match(line))
        fails = [line.strip() for line in lines if FAIL_RE.match(line)]
        errors = sum(1 for line in lines if ERROR_RE.search(line))
        ok = not fails and errors == 0 and passes > 0
        total_pass += passes
        total_fail += len(fails)
        ok_files += ok
        result = "Đạt" if ok else "Trượt: " + "; ".join(f.replace("|", "/") for f in fails[:2]) if fails else ("Lỗi script" if errors else "Không có kết quả")
        rows.append(f"| `{test_file.name}` | {describe(test_file)} | {passes}/{passes + len(fails)} | {result} |")
    out = [
        "# Kết quả kiểm thử tự động",
        "",
        "Sinh bằng `python tools/make_test_report.py <thư mục log>` từ một lần chạy `tests/run_tests.ps1` (Godot 4.7.2 headless). Không sửa tay; chạy lại công cụ khi có kết quả mới.",
        "",
        f"- Ngày chạy: {run_date or 'không ghi'}",
        f"- Số file test: {len(rows)}; đạt trọn: {ok_files}",
        f"- Tổng số mục kiểm: {total_pass + total_fail}; đạt: {total_pass}; trượt: {total_fail}",
        "- Kiểm thử tự động chỉ chứng minh logic theo từng mục; phần chưa thử tay ghi trong `PROJECT_STATUS.md`.",
        "",
        "| File | Nội dung (chú thích đầu file) | Mục đạt | Kết quả |",
        "|---|---|---|---|",
        *rows,
        "",
    ]
    (ROOT / "docs" / "KET_QUA_KIEM_THU.md").write_text("\n".join(out), encoding="utf-8")
    print(f"{len(rows)} files, {total_pass}/{total_pass + total_fail} checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
