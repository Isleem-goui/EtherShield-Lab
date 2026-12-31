"""Démonstration M6 sur une instance Anvil locale et temporaire."""

import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import time
import tempfile

PROJECT = Path(__file__).resolve().parents[1]
ENV = {**os.environ, "NO_COLOR": "1", "NO_PROXY": "127.0.0.1", "FOUNDRY_PROFILE": "default"}


def run(*args, timeout=90):
    result = subprocess.run(args, cwd=ROOT, env=ENV, capture_output=True,
                            text=True, encoding="utf-8", errors="replace", timeout=timeout)
    if result.returncode:
        raise RuntimeError(f"{args[0]} {args[1]} : {result.stderr or result.stdout}")
    return result.stdout.strip()


def check(actual, expected, label):
    if actual.lower() != expected.lower():
        raise RuntimeError(f"{label} : attendu {expected}, obtenu {actual}")
    print(f"  OK  {label} : {actual}", flush=True)


def demonstrate(rpc):
    def cast(*args):
        return run("cast", *args, "--rpc-url", rpc, timeout=20)

    check(cast("chain-id"), "31337", "Réseau local")
    accounts = json.loads(cast("rpc", "eth_accounts"))
    owner, alice, bob = accounts[:3]

    def deploy(name):
        target = f"script/{name}.s.sol:{name}"
        run("forge", "script", target, "--offline", "--broadcast", "--unlocked",
            "--sender", owner, "--rpc-url", rpc)
        path = ROOT / "broadcast" / f"{name}.s.sol" / "31337" / "run-latest.json"
        log = json.loads(path.read_text(encoding="utf-8"))
        addresses = {tx["contractName"]: tx["contractAddress"] for tx in log["transactions"]}
        if len(set(addresses.values())) != 2:
            raise RuntimeError("Deux adresses distinctes attendues")
        for contract, address in addresses.items():
            print(f"  {contract}  {address}")
            check(cast("call", address, "responsable()(address)"), owner, "Responsable")
        return addresses

    def send(address, sender, *args):
        receipt = json.loads(cast("send", address, *args, "--from", sender, "--unlocked", "--json"))
        if int(str(receipt["status"]), 0) != 1:
            raise RuntimeError("Transaction refusée")
        print(f"  Bloc {int(str(receipt['blockNumber']), 0)} | {args[0]} | gas {int(str(receipt['gasUsed']), 0)}")

    print("\n1. Identité de l'appelant | Anvil")
    boards = deploy("DeployTxOrigin")
    for board in boards.values():
        send(board, owner, "changerSeance(uint256)", "1")
        check(cast("call", board, "seance()(uint256)"), "1", "Séance après appel direct")

    print("\n2. Remboursement | Anvil")
    workshops = deploy("DeployRemboursement")
    for name, workshop in workshops.items():
        send(workshop, owner, "attribuer(address)", alice)
        send(workshop, owner, "attribuer(address)", bob)
        check(cast("call", workshop, "titulaire()(address)"), bob, "Titulaire Bob")
        ledger = cast("call", workshop, "carnet()(address)")
        if name == "SecureRemboursement":
            check(cast("call", ledger, "points(address)(uint256)", alice), "0", "Avant retrait")
            check(cast("call", workshop, "enAttente(address)(uint256)", alice), "1", "Point dû")
            send(workshop, alice, "recuperer()")
            check(cast("call", workshop, "enAttente(address)(uint256)", alice), "0", "Reste dû")
        check(cast("call", ledger, "points(address)(uint256)", alice), "1", "Point inscrit pour Alice")

    print("\n3. Appel indirect, panne et reprise | Simulations Forge sur des instances séparées")
    for name in ("test_ComparaisonAppelIndirect", "test_PanneAvantEtApres",
                 "test_RepriseSansPerteNiDoubleCredit"):
        output = run("forge", "test", "--offline", "--match-test", name, "-vv")
        if f"[PASS] {name}()" not in output:
            raise RuntimeError(f"Test absent ou en échec : {name}")
        print(f"  OK  {name}")


def main():
    for tool in ("anvil", "forge", "cast"):
        if not shutil.which(tool):
            raise RuntimeError(f"{tool} introuvable dans le PATH")
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    rpc = f"http://127.0.0.1:{port}"
    with subprocess.Popen(["anvil", "--host", "127.0.0.1", "--port", str(port),
                           "--chain-id", "31337", "--quiet", "--no-cors"],
                          cwd=ROOT, env=ENV, stdout=subprocess.DEVNULL) as node:
        try:
            for _ in range(100):
                if node.poll() is not None:
                    raise RuntimeError("Anvil ne démarre pas")
                try:
                    with socket.create_connection(("127.0.0.1", port), timeout=0.2):
                        break
                except OSError:
                    time.sleep(0.1)
            else:
                raise RuntimeError("Anvil ne répond pas")
            demonstrate(rpc)
        finally:
            if node.poll() is None:
                node.terminate()
                try:
                    node.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    node.kill()
    print("\nVérifications terminées. Instance Anvil temporaire arrêtée.")


if __name__ == "__main__":
    try:
        with tempfile.TemporaryDirectory(prefix="ethershield-") as temp:
            ROOT = Path(temp)
            for folder in ("src", "script", "test"):
                shutil.copytree(PROJECT / folder, ROOT / folder)
            shutil.copyfile(PROJECT / "foundry.toml", ROOT / "foundry.toml")
            mappings = (PROJECT / "remappings.txt").read_text(encoding="utf-8")
            (ROOT / "remappings.txt").write_text(
                mappings.replace("=lib/", f"={(PROJECT / 'lib').as_posix()}/"), encoding="utf-8")
            main()
    except (RuntimeError, OSError, ValueError, KeyError, subprocess.TimeoutExpired) as exc:
        sys.exit(f"Échec de la démonstration : {exc}")
