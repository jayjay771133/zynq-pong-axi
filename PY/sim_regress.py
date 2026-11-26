"""sim_regress.py : TB 회귀 테스트 (xsim, 병렬 실행)

하는 일
  1. TB마다 build/sim/<tb>/ 폴더를 만들고 xvlog -> xelab -> xsim 실행
  2. 여러 TB를 동시에 실행 (--jobs)
  3. 로그에서 [PASS] / [FAIL] 판정, 실패 이유와 걸린 시간 수집
  4. 결과 표 출력 + build/sim/summary.json 저장
  5. 하나라도 FAIL이면 종료 코드 1 (다음 단계 빌드를 막는 용도)

사용법 (Windows PowerShell / cmd, 프로젝트 폴더에서)
  python PY/sim_regress.py --vivado-bin C:/Users/User/Desktop/2025.1/Vivado/bin
  python PY/sim_regress.py --tb tb_fsm tb_axi_lite          # 일부만
  python PY/sim_regress.py --jobs 2                         # 동시 실행 개수
  * Vivado bin 폴더가 PATH에 있으면 --vivado-bin 생략 가능
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_TBS = ["tb_fsm", "tb_collision", "tb_axi_lite", "tb_video", "tb_game"]
TIMEOUT_SEC = 1800


def rtl_files():
    files = []
    for sub in ["video", "game", "axi", "top"]:
        files += sorted((ROOT / "RTL" / sub).glob("*.v"))
    return [str(f) for f in files]


def tool(vivado_bin, name):
    """Windows는 xvlog.bat, Linux는 xvlog"""
    exe = name + (".bat" if os.name == "nt" else "")
    return str(Path(vivado_bin) / exe) if vivado_bin else exe


def run_step(cmd, cwd, log_name):
    """명령 하나 실행. 출력은 log_name 파일에 저장. 성공하면 True"""
    with open(cwd / log_name, "w", encoding="utf-8", errors="replace") as log:
        try:
            p = subprocess.run(cmd, cwd=cwd, stdout=log, stderr=subprocess.STDOUT,
                               shell=(os.name == "nt"), timeout=TIMEOUT_SEC)
            return p.returncode == 0
        except subprocess.TimeoutExpired:
            log.write("\n[FAIL] timeout (sim_regress)\n")
            return False


def run_tb(tb, vivado_bin):
    work = ROOT / "build" / "sim" / tb
    work.mkdir(parents=True, exist_ok=True)
    start = time.time()
    result = {"tb": tb, "status": "FAIL", "reason": "", "seconds": 0.0}

    steps = [
        ("xvlog",    [tool(vivado_bin, "xvlog"), "--nolog"] + rtl_files(), "xvlog.out"),
        ("xvlog tb", [tool(vivado_bin, "xvlog"), "--sv", "--nolog", str(ROOT / "TB" / f"{tb}.sv")], "xvlog_tb.out"),
        ("xelab",    [tool(vivado_bin, "xelab"), tb, "-s", f"{tb}_snap", "--nolog"], "xelab.out"),
        ("xsim",     [tool(vivado_bin, "xsim"), f"{tb}_snap", "-R", "--nolog"], "xsim.out"),
    ]
    for name, cmd, log_name in steps:
        ok = run_step(cmd, work, log_name)
        if not ok and name != "xsim":
            text = (work / log_name).read_text(errors="replace")
            err = re.search(r"ERROR:[^\n]*", text)
            result["reason"] = f"{name}: " + (err.group(0) if err else "failed")
            result["seconds"] = round(time.time() - start, 1)
            return result

    text = (work / "xsim.out").read_text(errors="replace")
    fails = re.findall(r"\[FAIL\][^\n]*", text)
    if re.search(r"\[PASS\]", text) and not fails:
        result["status"] = "PASS"
    else:
        result["reason"] = fails[0] if fails else "no [PASS] in log"
    result["seconds"] = round(time.time() - start, 1)
    return result


def main():
    ap = argparse.ArgumentParser(description="xsim regression runner")
    ap.add_argument("--tb", nargs="*", default=DEFAULT_TBS, help="실행할 TB 이름")
    ap.add_argument("--jobs", type=int, default=3, help="동시에 실행할 TB 개수")
    ap.add_argument("--vivado-bin", default="", help="Vivado bin 폴더 (PATH에 있으면 생략)")
    args = ap.parse_args()

    print(f"[sim_regress] {len(args.tb)} TBs, jobs={args.jobs}")
    t0 = time.time()
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(lambda tb: run_tb(tb, args.vivado_bin), args.tb))

    # ---- 결과 표 ----
    print()
    print(f"{'TB':<14} {'RESULT':<6} {'TIME(s)':>8}  REASON")
    print("-" * 60)
    for r in results:
        print(f"{r['tb']:<14} {r['status']:<6} {r['seconds']:>8}  {r['reason']}")
    n_pass = sum(r["status"] == "PASS" for r in results)
    print("-" * 60)
    print(f"PASS {n_pass} / {len(results)}   total {time.time() - t0:.1f}s")

    # ---- 기록 ----
    out = ROOT / "build" / "sim" / "summary.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    git = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT,
                         capture_output=True, text=True, shell=(os.name == "nt"))
    summary = {"time": time.strftime("%Y-%m-%d %H:%M:%S"),
               "git": git.stdout.strip() or "unknown",
               "pass": n_pass, "total": len(results), "results": results}
    out.write_text(json.dumps(summary, indent=2, ensure_ascii=False))
    print(f"saved {out.relative_to(ROOT)}")

    sys.exit(0 if n_pass == len(results) else 1)


if __name__ == "__main__":
    main()
