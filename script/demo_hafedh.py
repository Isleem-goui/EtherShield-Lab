"""Démonstration locale du départage de deux offres égales."""
import http.client
import json
import secrets
import shutil
import socket
import subprocess
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def tool(name):
    binary = shutil.which(name)
    if binary:
        return binary
    raise SystemExit(f'Installez Foundry et ajoutez {name} au PATH.')


def rpc(method, *args):
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=5)
    try:
        body = json.dumps(dict(jsonrpc="2.0", id=1, method=method, params=args))
        conn.request("POST", "/", body, {"Content-Type": "application/json"})
        reply = json.load(conn.getresponse())
        if "error" in reply:
            raise RuntimeError(reply["error"])
        return reply["result"]
    finally:
        conn.close()


def encode(*values):
    return "".join(f"{v:064x}" for v in values)


def send(sender, data, to=None, value=0, expected="0x1"):
    tx = {"from": sender, "data": data, "value": hex(value), "gas": hex(4000000)}
    if to:
        tx["to"] = to
    txid = rpc("eth_sendTransaction", tx)
    for _ in range(100):
        receipt = rpc("eth_getTransactionReceipt", txid)
        if receipt:
            if receipt["status"] != expected:
                raise RuntimeError(txid)
            return receipt["contractAddress"]
        time.sleep(0.05)
    raise TimeoutError(txid)


def demo():
    seller, alice, bob = rpc("eth_accounts")[:3]
    amount = 5 * 10**18
    for name in ("VulnerableAuction", "SecureAuction"):
        artifact = json.loads((ROOT / f"out/{name}.sol/{name}.json").read_bytes())
        args = encode(3600, 3600) if name == "SecureAuction" else ""
        address = send(seller, artifact["bytecode"]["object"] + args)
        print(name, address)

        def data(signature, *params):
            return "0x" + artifact["methodIdentifiers"][signature] + encode(*params)

        def read(signature, *params):
            return int(rpc("eth_call", {"to": address, "data": data(signature, *params)}, "latest"), 16)

        if name == "VulnerableAuction":
            for first, second, label in [(alice, bob, "Alice"), (bob, alice, "Bob")]:
                initial = rpc("evm_snapshot")
                for who in (first, second):
                    send(who, data("bid(uint256)", 5), address)
                if read("highestBidder()") != int(first, 16) or read("highestBid()") != 5:
                    raise RuntimeError("Résultat inattendu")
                print(f"Avant : {label} en premier, {label} gagne.")
                if not rpc("evm_revert", initial):
                    raise RuntimeError("Échec de restauration")
            continue

        salts = {who: secrets.randbits(256) for who in (alice, bob)}
        for who in (alice, bob):
            digest = read("computeCommitment(address,uint256,bytes32)", int(who, 16), amount, salts[who])
            send(who, data("commitBid(bytes32)", digest), address)
        initial = rpc("evm_snapshot")
        rpc("evm_setNextBlockTimestamp", read("commitDeadline()"))
        send(alice, data("revealBid(uint256,bytes32)", amount, salts[alice]), address, amount)
        send(bob, data("revealBid(uint256,bytes32)", amount, salts[bob]), address, amount, expected="0x0")
        if read("highestBidder()") != int(alice, 16) or read("highestBid()") != amount:
            raise RuntimeError("Résultat incorrect dans l'ordre initial")
        print("Après : Alice révèle avant Bob. Alice gagne, la seconde offre égale est refusée.")
        if not rpc("evm_revert", initial):
            raise RuntimeError("Échec de restauration")
        rpc("evm_setNextBlockTimestamp", read("commitDeadline()"))
        for who in (bob, alice):
            send(who, data("revealBid(uint256,bytes32)", amount, salts[who]), address, amount)
        rpc("evm_setNextBlockTimestamp", read("revealDeadline()"))
        send(seller, data("closeAuction()"), address)
        if read("highestBidder()") != int(alice, 16):
            raise RuntimeError("Gagnant inattendu")
        for who in (bob, seller):
            if read("pendingReturns(address)", int(who, 16)) != amount:
                raise RuntimeError("Crédit incorrect")
            send(who, data("withdrawRefund()"), address)
        print("Après : Alice s'engage avant Bob. Bob révèle en premier. Alice gagne.")
        print("Bob récupère 5 ETH fictifs et le vendeur reçoit 5 ETH fictifs.")


if __name__ == "__main__":
    subprocess.run([tool("forge"), "test", "--match-contract", "^FrontRunningTest$"], cwd=ROOT, check=True)
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    node = subprocess.Popen([tool("anvil"), "--host", "127.0.0.1", "--port", str(port), "--silent"],
                            stdout=subprocess.DEVNULL)
    try:
        for _ in range(100):
            if node.poll() is not None:
                raise RuntimeError("Anvil arrêté")
            try:
                rpc("eth_chainId")
                break
            except ConnectionRefusedError:
                time.sleep(0.05)
        demo()
    finally:
        node.terminate()
        node.wait()
