import importlib.machinery
import importlib.util
import os
from pathlib import Path

import pytest

_p = Path(__file__).resolve().parent.parent / ".local/bin/agent-heavy"
_loader = importlib.machinery.SourceFileLoader("agent_heavy", str(_p))
_spec = importlib.util.spec_from_loader("agent_heavy", _loader)
ah = importlib.util.module_from_spec(_spec)
_loader.exec_module(ah)

UID = 1000
MGR = f"/user.slice/user-{UID}.slice/user@{UID}.service"
PANE = f"{MGR}/app.slice/hc-hold-abc.service"


@pytest.mark.parametrize("argv", [
    ["uv", "run", "pytest", "-n", "4", "tests/"],
    ["/repo/backend/.venv/bin/python", "/repo/backend/.venv/bin/pytest", "-q"],
    ["python3", "-m", "pytest"],
    ["node (vitest)"],
    ["node (vitest 3)"],
    ["node", "/repo/node_modules/vitest/vitest.mjs", "run"],
    ["npx", "vitest", "run"],
    ["node", "/repo/node_modules/.bin/next", "build"],
    ["npx", "playwright", "test"],
    ["node", "/repo/node_modules/typescript/bin/tsc", "--noEmit"],
])
def test_heavy(argv):
    assert ah.is_heavy(argv)


@pytest.mark.parametrize("argv", [
    ["claude", "--model", "opus", "corre pytest -n 8 y vitest"],  # el prompt es dato
    ["/usr/bin/zsh", "-c", "cd x && uv run pytest"],               # la shell no; su hijo sí
    ["node", "/repo/node_modules/.bin/next", "dev"],
    ["next-server (v15.1.0)"],
    ["python", "-u", "-c", "import sys;exec(eval(sys.stdin.readline()))"],  # worker xdist: va con su raíz
    ["uv", "sync"],
    [],
])
def test_not_heavy(argv):
    assert not ah.is_heavy(argv)


def P(argv, ppid, cg=PANE, uid=UID):
    return {"argv": argv, "ppid": ppid, "cg": cg, "uid": uid}


def test_plan_moves_whole_tree_once_and_skips_what_is_inside():
    procs = {
        10: P(["claude"], 1),
        11: P(["/usr/bin/zsh", "-c", "uv run pytest -n 4"], 10),
        12: P(["uv", "run", "pytest", "-n", "4"], 11),
        13: P([".venv/bin/python", ".venv/bin/pytest", "-n", "4"], 12),
        14: P(["python", "-u", "-c", "import sys;exec(eval(sys.stdin.readline()))"], 13),
        15: P(["python", "-u", "-c", "import sys;exec(eval(sys.stdin.readline()))"], 13),
        20: P(["node (vitest)"], 1, cg=f"{MGR}/agent-heavy.slice/agent-heavy-run-1.scope"),
        30: P(["pytest"], 1, cg="/system.slice/actions.runner.x.service"),  # CI: no es nuestro
        40: P(["pytest"], 1, uid=0, cg=PANE),
    }
    assert ah.plan(procs, UID) == [(12, [12, 13, 14, 15])]


def test_slots_queue_and_report_holders(tmp_path, monkeypatch):
    monkeypatch.setenv("AGENT_HEAVY_LOCKDIR", str(tmp_path))
    d = ah.lockdir()
    a = ah.try_slot(d, 2, "A vitest")
    b = ah.try_slot(d, 2, "B pytest")
    assert a is not None and b is not None
    assert ah.try_slot(d, 2, "C") is None
    assert sorted(ah.holders(d, 2)) == ["A vitest", "B pytest"]
    os.close(a)
    c = ah.try_slot(d, 2, "C")
    assert c is not None and sorted(ah.holders(d, 2)) == ["B pytest", "C"]
    os.close(b), os.close(c)


def test_scope_cmd_lands_in_slice_with_ceilings():
    argv, env = ah.scope_cmd(["zsh", "-c", "pytest"])
    assert "--slice=agent-heavy.slice" in argv and "MemoryMax=8G" in argv
    assert argv[-3:] == ["zsh", "-c", "pytest"] and env["XDG_RUNTIME_DIR"]


# ── E. dev servers ociosos ──

@pytest.mark.parametrize("argv,dev", [
    (["node", "/r/node_modules/.bin/next", "dev"], True),
    (["node", "/r/node_modules/.bin/next", "dev", "-p", "3020"], True),
    (["next-server (v14.2.35)"], True),
    (["node", "/r/node_modules/.bin/vite"], True),
    (["node", "/r/node_modules/.bin/vite", "--port", "5173"], True),
    (["npx", "astro", "dev"], True),
    (["node", "/r/node_modules/.bin/next", "build"], False),
    (["node", "/r/node_modules/.bin/vite", "build"], False),
    (["pnpm", "dev"], False),  # el lanzador no; su hijo `next dev` sí
    (["claude", "--model", "opus", "corre next dev"], False),
])
def test_is_dev(argv, dev):
    assert ah.is_dev(argv) is dev


def D(argv, ppid, cg=PANE, start=100):
    return {"argv": argv, "ppid": ppid, "cg": cg, "uid": UID, "start": start}


def test_dev_trees_only_panes_and_never_claude():
    procs = {
        10: D(["claude"], 1),
        11: D(["pnpm", "dev"], 10),
        12: D(["node", "x/next", "dev"], 11),
        13: D(["next-server (v14)"], 12),
        20: D(["next-server (v16)"], 1, cg=f"{MGR}/app.slice/fovente-staging-frontend.service"),
        30: D(["node", "x/vite"], 1, cg=f"{MGR}/app.slice/herdr-orphan-30.scope"),
    }
    assert ah.dev_trees(procs, UID) == [(12, [12, 13]), (30, [30])]


def test_decide_first_sight_active_idle_and_pid_reuse():
    procs = {12: D(["node", "x/next", "dev"], 1, start=100), 13: D(["next-server"], 12)}
    trees = [(12, [12, 13])]
    listen, H = {13: {"3020"}}, 3600
    st = {}
    assert ah.decide(trees, procs, listen, set(), st, 0, 24 * H) == []          # 1ra vez = vida
    assert ah.decide(trees, procs, listen, set(), st, 23 * H, 24 * H) == []     # aún no
    assert ah.decide(trees, procs, listen, {"3020"}, st, 23 * H, 24 * H) == []  # navegador abierto
    assert ah.decide(trees, procs, listen, set(), st, 46 * H, 24 * H) == []     # 23 h desde la conexión
    assert ah.decide(trees, procs, listen, set(), st, 47 * H, 24 * H) == [(12, [12, 13], ["3020"])]
    procs[12]["start"] = 999  # mismo pid, otro proceso: empieza de cero
    assert ah.decide(trees, procs, listen, set(), {"12:100": 0}, 47 * H, 24 * H) == []


def test_decide_never_kills_what_does_not_listen():
    procs = {12: D(["node", "x/next", "dev"], 1)}
    assert ah.decide([(12, [12])], procs, {}, set(), {"12:100": 0}, 10 ** 9, 1) == []


# ── turnos para lo barrido (1-dic: 3 pytest -n4 barridos a la vez) ──

def _scope(d, name, procs="123\n", frozen="0"):
    p = d / name
    p.mkdir()
    (p / "cgroup.procs").write_text(procs)
    (p / "cgroup.freeze").write_text(frozen)


def test_gate_freezes_newest_sweeps_beyond_slots(tmp_path, monkeypatch):
    _scope(tmp_path, "agent-heavy-sweep-1-100.scope")
    _scope(tmp_path, "agent-heavy-sweep-2-300.scope")
    _scope(tmp_path, "agent-heavy-sweep-3-200.scope")
    _scope(tmp_path, "agent-heavy-sweep-4-50.scope", procs="")  # vacía: no cuenta
    monkeypatch.setenv("AGENT_HEAVY_CGROOT", str(tmp_path))
    monkeypatch.setenv("AGENT_HEAVY_SLOTS", "2")
    monkeypatch.setenv("AGENT_HEAVY_PROC", str(tmp_path / "noproc"))  # avail 0: no descongela
    ah.gate()
    assert (tmp_path / "agent-heavy-sweep-2-300.scope/cgroup.freeze").read_text() == "1"
    assert (tmp_path / "agent-heavy-sweep-1-100.scope/cgroup.freeze").read_text() == "0"
    assert (tmp_path / "agent-heavy-sweep-3-200.scope/cgroup.freeze").read_text() == "0"


def test_gate_never_freezes_run_scopes():
    sc = [("agent-heavy-run-1-1.scope", "run", False), ("agent-heavy-run-2-2.scope", "run", False),
          ("agent-heavy-sweep-3-3.scope", "sweep", False)]
    assert ah.decide_gate(sc, 2, 10 * ah.GIB, 4 * ah.GIB) == (["agent-heavy-sweep-3-3.scope"], [])


def test_gate_thaws_oldest_frozen_only_with_ram():
    sc = [("a-old", "sweep", True), ("b-new", "sweep", True), ("c", "sweep", False)]
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB) == ([], ["a-old"])
    assert ah.decide_gate(sc, 2, 2 * ah.GIB, 4 * ah.GIB) == ([], [])
    assert ah.decide_gate(sc, 1, 8 * ah.GIB, 4 * ah.GIB) == ([], [])


def test_gate_aged_sweep_gets_out_even_if_runs_keep_the_slots():
    sc = [("old", "sweep", True), ("old2", "sweep", True), ("r1", "run", False), ("r2", "run", False)]
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB) == ([], [])
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB, {"old", "old2"}) == ([], ["old"])
    assert ah.decide_gate(sc, 2, 2 * ah.GIB, 4 * ah.GIB, {"old", "old2"}) == ([], [])
    # ya suelta: ni se vuelve a congelar ni sale otra mientras ocupe el cupo extra; una nueva sí espera
    sc[0] = ("old", "sweep", False)
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB, {"old", "old2"}) == ([], [])
    sc.append(("new", "sweep", False))
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB, {"old", "old2"}) == (["new"], [])


def test_gate_aged_gives_only_one_extra_slot():
    sc = [("a", "sweep", False), ("b", "sweep", False), ("r1", "run", False), ("r2", "run", False)]
    assert ah.decide_gate(sc, 2, 8 * ah.GIB, 4 * ah.GIB, {"a", "b"}) == (["b"], [])
    assert ah.decide_gate(sc[:3], 2, 8 * ah.GIB, 4 * ah.GIB, {"a", "b"}) == (["b"], [])


# ── orden de llegada (24-dic: una corrida esperó 35 min y otra más nueva ya corría) ──

def test_free_slot_goes_to_the_oldest_waiter(tmp_path):
    d = str(tmp_path)
    held = ah.try_slot(d, 1, "corriendo")
    first, second = ah.take_ticket(d), ah.take_ticket(d)
    os.close(held)
    assert ah.try_in_order(d, 1, "segundo", second) is None
    fd = ah.try_in_order(d, 1, "primero", first)
    assert fd is not None
    ah.drop(first)
    assert ah.try_in_order(d, 1, "segundo", second) is None  # el turno sigue ocupado
    os.close(fd)
    fd = ah.try_in_order(d, 1, "segundo", second)
    assert fd is not None
    os.close(fd)


def test_two_free_slots_serve_two_waiters(tmp_path):
    d = str(tmp_path)
    a, b = ah.take_ticket(d), ah.take_ticket(d)
    fd = ah.try_in_order(d, 2, "b", b)
    assert fd is not None and ah.ahead(d, b) == 1
    os.close(fd)
    ah.drop(a)


def test_dead_waiter_never_blocks_the_queue(tmp_path):
    d = str(tmp_path)
    dead, alive = ah.take_ticket(d), ah.take_ticket(d)
    os.utime(dead, (0, 0))
    fd = ah.try_in_order(d, 1, "vivo", alive)
    assert fd is not None
    os.close(fd)
    assert not os.path.exists(dead)


def test_acquire_leaves_no_ticket(tmp_path, monkeypatch):
    monkeypatch.setenv("AGENT_HEAVY_LOCKDIR", str(tmp_path))
    os.close(ah.acquire("x"))
    assert not [x for x in os.listdir(tmp_path) if x.startswith("ticket-")]
