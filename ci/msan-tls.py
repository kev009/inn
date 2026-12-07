#!/usr/bin/env python3

"""Exercise an implicit TLS connection to an instrumented nnrpd."""

import os
from pathlib import Path
import shutil
import socket
import ssl
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory() as temporary:
        directory = Path(temporary)
        for name in ("db", "ov-tmp", "spool", "tmp"):
            (directory / name).mkdir()
        (directory / "etc").symlink_to(
            ROOT / "tests/data/etc", target_is_directory=True
        )
        shutil.copyfile(directory / "etc/inn-tdx.conf", directory / "inn.conf")
        with (directory / "inn.conf").open("a") as config:
            config.write(
                f'\nnnrpdloadlimit: 0\ntlscertfile: "{directory}/cert.pem"\n'
                f'tlskeyfile: "{directory}/key.pem"\n'
                "fromhost: localhost.example\npathhost: localhost.example\n"
            )
        (directory / "readers.conf").write_text(
            "auth local {\n hosts: 127.0.0.1\n default: reader\n}\n"
            'access local {\n users: reader\n read: "*"\n}\n'
        )

        environment = os.environ.copy()
        environment.update(INNCONF="inn.conf", INN_TESTSUITE="1")
        subprocess.run(
            [
                ROOT / "storage/tradindexed/tdx-util",
                "-c",
                "-n",
                "example.test",
            ],
            cwd=directory,
            env=environment,
            check=True,
            timeout=10,
        )
        subprocess.run(
            [
                "openssl",
                "req",
                "-x509",
                "-newkey",
                "ec",
                "-pkeyopt",
                "ec_paramgen_curve:P-256",
                "-nodes",
                "-days",
                "1",
                "-subj",
                "/CN=localhost",
                "-addext",
                "subjectAltName=DNS:localhost",
                "-keyout",
                "key.pem",
                "-out",
                "cert.pem",
            ],
            cwd=directory,
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=15,
        )

        context = ssl.create_default_context(cafile=directory / "cert.pem")
        with socket.create_server(("127.0.0.1", 0)) as listener:
            with socket.create_connection(
                listener.getsockname(), timeout=10
            ) as client:
                server, _ = listener.accept()
                with server:
                    reader = subprocess.Popen(
                        [
                            ROOT / "nnrpd/nnrpd",
                            "-n",
                            "-S",
                            "-c",
                            "./readers.conf",
                        ],
                        cwd=directory,
                        env=environment,
                        stdin=server,
                        stdout=server,
                    )
                try:
                    with context.wrap_socket(
                        client, server_hostname="localhost"
                    ) as tls:
                        with tls.makefile("rb") as replies:
                            greeting = replies.readline()
                            if not greeting.startswith((b"200 ", b"201 ")):
                                raise RuntimeError(
                                    f"unexpected nnrpd greeting: {greeting!r}"
                                )
                            tls.sendall(b"QUIT\r\n")
                            reply = replies.readline()
                            if not reply.startswith(b"205 "):
                                raise RuntimeError(
                                    f"unexpected QUIT reply: {reply!r}"
                                )
                        print(f"{tls.version()} handshake and QUIT passed")
                    status = reader.wait(timeout=10)
                    if status != 0:
                        raise RuntimeError(
                            f"nnrpd exited with status {status}"
                        )
                finally:
                    if reader.poll() is None:
                        reader.kill()
                        reader.wait()


if __name__ == "__main__":
    main()
