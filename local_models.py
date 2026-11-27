"""Local Ollama catalog, single-file GGUF import and memory preflight."""
import ctypes
import hashlib
import http.client
import os
import platform
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

GIB = 1024**3


def hardware():
    total = available = 0
    cpu = platform.processor() or platform.machine()
    if os.name == "nt":
        import winreg
        try:
            with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"HARDWARE\DESCRIPTION\System\CentralProcessor\0") as key:
                cpu = winreg.QueryValueEx(key, "ProcessorNameString")[0].strip()
        except OSError:
            pass

        class Memory(ctypes.Structure):
            _fields_ = [("length", ctypes.c_uint32), ("load", ctypes.c_uint32)] + [
                (name, ctypes.c_uint64) for name in
                ("total", "free", "page", "free_page", "virtual", "free_virtual", "extended")]
        mem = Memory()
        mem.length = ctypes.sizeof(mem)
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(mem)):
            total, available = mem.total, mem.free
    elif Path("/proc/meminfo").exists():
        fields = {line.split(":")[0]: int(line.split()[1])*1024
                  for line in Path("/proc/meminfo").read_text().splitlines()
                  if line.startswith(("MemTotal:", "MemAvailable:"))}
        total, available = fields.get("MemTotal", 0), fields.get("MemAvailable", 0)
    gpus = []
    smi = shutil.which("nvidia-smi")
    if smi:
        try:
            result = subprocess.run([smi, "--query-gpu=name,memory.total,memory.free",
                                     "--format=csv,noheader,nounits"], capture_output=True,
                                    timeout=3, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            for line in result.stdout.decode(errors="replace").splitlines():
                name, capacity, free = line.rsplit(",", 2)
                gpus.append(dict(name=name.strip(), total=int(capacity)*1024**2, free=int(free)*1024**2))
        except (OSError, ValueError, subprocess.TimeoutExpired):
            pass
    return dict(cpu=cpu,
                threads=os.cpu_count(), ram=total, available=available, gpus=gpus)


def required(size):
    return int(size * 1.2) + GIB


def compatible(size, pc):
    return size > 0 and required(size) <= max([pc["available"]] + [gpu["free"] for gpu in pc["gpus"]])


def check_model(name, base, request):
    aliases = {name, name+":latest"} if ":" not in name.split("/")[-1] else {name}
    loaded = request(base+"/api/ps", timeout=5).get("models", [])
    if any(item.get("name") in aliases for item in loaded):
        return
    models = request(base+"/api/tags", timeout=5)["models"]
    model = next((item for item in models if item["name"] in aliases), None)
    if model is None:
        raise ValueError("Модель отсутствует в Ollama. Откройте «Локальные модели» и обновите список.")
    size = model.get("size", 0)
    if not compatible(size, hardware()):
        raise ValueError(f"Проверка памяти остановила запуск. Оценка для модели — {required(size)/GIB:.1f} ГиБ. "
                         "Освободите память или выключите проверку в разделе «Локальные модели».")


def register(stream, size, label, base, request):
    if size < 24:
        raise ValueError("Выберите полный файл GGUF.")
    request(base+"/api/version", timeout=5)
    if shutil.disk_usage(tempfile.gettempdir()).free < size:
        raise ValueError("Недостаточно дискового пространства для временной копии GGUF.")
    digest = hashlib.sha256()
    with tempfile.TemporaryFile() as tmp:
        left = size
        while left:
            chunk = stream.read(min(left, 1024*1024))
            if not chunk or (left == size and chunk[:4] != b"GGUF"):
                raise ValueError("Повреждённый или неполный файл GGUF.")
            digest.update(chunk)
            tmp.write(chunk)
            left -= len(chunk)
        sha = "sha256:" + digest.hexdigest()
        slug = re.sub(r"[^a-z0-9_-]+", "-", label.lower()).strip("-_")[:64] or "model"
        # Content identity prevents different files with the same filename overwriting each other.
        name = f"context-{slug}-{digest.hexdigest()[:16]}"
        tmp.seek(0)
        conn = http.client.HTTPConnection("127.0.0.1", 11434, timeout=3600)
        try:
            conn.request("POST", "/api/blobs/"+sha, body=tmp,
                         headers={"Content-Length":str(size),"Content-Type":"application/octet-stream"})
            reply = conn.getresponse()
            if reply.status not in (200,201):
                raise ValueError(f"Ollama отклонила файл GGUF (HTTP {reply.status}).")
            reply.read()
        finally:
            conn.close()
        result = request(base+"/api/create", {"model":name,"files":{"model.gguf":sha},"stream":False}, timeout=3600)
        if result.get("status") != "success":
            raise ValueError("Ollama не подтвердила импорт модели.")
    return name + ":latest"
